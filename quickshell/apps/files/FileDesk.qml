pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import M3Shapes

FocusScope {
    id: desk
    required property var frame
    AppNavigation {
        id: navigation
        available: desk.width
        breakpoint: Files.split ? 1110 : 900
        expandedWidth: Files.prefs.sidebarWidth
        compact: Files.prefs.rail
    }
    readonly property bool rail: navigation.rail
    readonly property bool narrow: width < 720
    readonly property var pane: Files.current
    property bool filters: false
    property bool editAddress: false
    property bool jobsOpen: false
    property bool denseSplit: Files.split && body.width < 690
    property var overlay: Files.conflict || Files.pending
    property bool blocking: !!overlay || Files.quick
    focus: true
    function focusDesk() {
        editAddress = false;
        if (!blocking)
            keyboard.forceActiveFocus();
    }
    function menuAt(item, x, y, background = false) {
        const pt = item.mapToItem(desk, x, y);
        Files.menu = {
            x: pt.x,
            y: pt.y,
            background
        };
    }
    function address() {
        editAddress = true;
        Qt.callLater(() => {
            addressField.text = pane.local ? pane.path : Files.home;
            addressField.forceActiveFocus();
            addressField.selectAll();
        });
    }
    function search() {
        searchField.forceActiveFocus();
        searchField.selectAll();
    }
    function previewStep(delta) {
        if (!pane.rows.length)
            return;
        const selected = pane.selected;
        if (selected.length > 1) {
            const i = selected.indexOf(pane.cursor);
            pane.cursor = selected[(i + selected.length + delta) % selected.length];
        } else
            pane.step(pane.cursor + delta);
        if (pane.rows[pane.cursor])
            Files.inspect(pane.rows[pane.cursor].path);
    }
    function key(e) {
        const k = e.key, ctrl = !!(e.modifiers & Qt.ControlModifier), shift = !!(e.modifiers & Qt.ShiftModifier), alt = !!(e.modifiers & Qt.AltModifier);
        if (k === Qt.Key_Escape) {
            if (Files.menu)
                Files.menu = null;
            else if (Files.conflict)
                Files.answer("cancel");
            else if (Files.pending || Files.quick) {
                Files.dismiss();
                focusDesk();
            } else if (jobsOpen)
                jobsOpen = false;
            else if (editAddress)
                focusDesk();
            else if (filters)
                filters = false;
            else if (pane.searching) {
                pane.query = "";
                pane.filter = {
                    recursive: true
                };
                pane.roots = [];
                pane.load();
                focusDesk();
            } else if (pane.selected.length)
                pane.select(-1);
            else
                Files.close();
            return true;
        }
        if (Files.quick) {
            if (k === Qt.Key_Space)
                Files.dismiss();
            if (k === Qt.Key_Left || k === Qt.Key_Right)
                previewStep(k === Qt.Key_Left ? -1 : 1);
            return true;
        }
        if (blocking || Files.menu)
            return true;
        if (ctrl) {
            switch (k) {
            case Qt.Key_L:
                address();
                break;
            case Qt.Key_F:
                search();
                break;
            case Qt.Key_H:
                Files.set("showHidden", !Files.prefs.showHidden);
                break;
            case Qt.Key_A:
                pane.selected = Array.from({
                    length: pane.rows.length
                }, (_, i) => i);
                break;
            case Qt.Key_C:
                Files.action("copy");
                break;
            case Qt.Key_X:
                if (!pane.trash)
                    Files.action("cut");
                break;
            case Qt.Key_V:
                Files.action("paste");
                break;
            case Qt.Key_Z:
                if (Files.undoCount)
                    Files.action("undo");
                break;
            case Qt.Key_D:
                if (pane.selected.length)
                    Files.action("duplicate");
                else if (pane.local)
                    Files.star(pane.path);
                break;
            case Qt.Key_T:
                if (shift)
                    pane.reopen();
                else
                    pane.add();
                break;
            case Qt.Key_W:
                pane.closeTab();
                break;
            case Qt.Key_N:
                Files.action(shift ? "mkdir" : "touch");
                break;
            case Qt.Key_Tab:
            case Qt.Key_Backtab:
                pane.switchTo((pane.current + pane.tabs.length + (shift ? -1 : 1)) % pane.tabs.length);
                break;
            case Qt.Key_1:
            case Qt.Key_2:
            case Qt.Key_3:
                pane.view(k - Qt.Key_1);
                break;
            default:
                return false;
            }
        } else if (alt) {
            if (k === Qt.Key_Left)
                pane.history(true);
            else if (k === Qt.Key_Right)
                pane.history(false);
            else if (k === Qt.Key_Up)
                pane.parent();
            else if (k === Qt.Key_Return)
                Files.action("info");
            else
                return false;
        } else {
            switch (k) {
            case Qt.Key_F2:
                if (!pane.trash && pane.selected.length === 1)
                    Files.action("rename");
                break;
            case Qt.Key_F3:
                Files.split = !Files.split;
                break;
            case Qt.Key_F5:
                pane.load();
                break;
            case Qt.Key_F11:
                Files.expanded = !Files.expanded;
                break;
            case Qt.Key_Backspace:
                pane.parent();
                break;
            case Qt.Key_Delete:
                if (pane.chosen)
                    Files.action(shift ? "delete" : "trash");
                break;
            case Qt.Key_Left:
            case Qt.Key_Right:
            case Qt.Key_Down:
            case Qt.Key_Up:
                pane.step(pane.cursor < 0 ? 0 : pane.cursor + (k === Qt.Key_Down ? pane.columns : k === Qt.Key_Up ? -pane.columns : k === Qt.Key_Left ? -1 : 1), e.modifiers);
                break;
            case Qt.Key_Home:
            case Qt.Key_End:
                pane.step(k === Qt.Key_Home ? 0 : pane.rows.length - 1, e.modifiers);
                break;
            case Qt.Key_Enter:
            case Qt.Key_Return:
                pane.openItem();
                break;
            case Qt.Key_Space:
                Files.action("info");
                break;
            default:
                if (e.text?.length === 1 && e.text >= " ")
                    pane.type(e.text);
                else
                    return false;
            }
        }
        return true;
    }
    Item {
        id: keyboard
        focus: true
    }
    Keys.onPressed: e => {
        e.accepted = key(e);
    }
    Connections {
        target: Files
        function onFocusView() {
            desk.focusDesk();
        }
        function onActiveChanged() {
            desk.editAddress = false;
            desk.filters = false;
        }
    }
    Connections {
        target: desk.frame
        function onRequestedVisibleChanged() {
            if (desk.frame.requestedVisible) {
                desk.focusDesk();
                desk.jobsOpen = false;
                desk.filters = false;
            }
        }
    }
    readonly property bool hiddenFiles: Files.prefs.showHidden
    onHiddenFilesChanged: if (Files.opened) {
        Files.leftPane.load();
        if (Files.split)
            Files.rightPane.load();
    }
    Component.onCompleted: focusDesk()
    component Grip: MouseArea {
        id: movement
        property bool resize: false
        property point start
        property rect original
        cursorShape: resize ? Qt.SizeFDiagCursor : Qt.SizeAllCursor
        preventStealing: true
        onPressed: m => {
            if (desk.frame.large)
                return;
            start = mapToGlobal(m.x, m.y);
            original = Qt.rect(desk.frame.margins.left, desk.frame.margins.top, desk.width, desk.height);
            const w = desk.frame;
            w.dx = original.x;
            w.dy = original.y;
            w.dw = original.width;
            w.dh = original.height;
            w.dragging = true;
        }
        onPositionChanged: m => {
            const w = desk.frame;
            if (!pressed || !w.dragging)
                return;
            const pt = mapToGlobal(m.x, m.y), dx = pt.x - start.x, dy = pt.y - start.y;
            if (resize) {
                w.dw = w.clampW(Math.min(w.screen.width - original.x - 10, original.width + dx));
                w.dh = w.clampH(Math.min(w.screen.height - original.y - 10, original.height + dy));
            } else {
                w.dx = original.x + dx;
                w.dy = original.y + dy;
            }
        }
        onReleased: {
            const w = desk.frame;
            if (!w.dragging)
                return;
            Files.set("panelX", w.margins.left);
            Files.set("panelY", w.margins.top);
            if (resize) {
                Files.set("panelW", w.panelWidth);
                Files.set("panelH", w.panelHeight);
            }
            w.dragging = false;
        }
        onCanceled: desk.frame.dragging = false
        onDoubleClicked: Files.expanded = !Files.expanded
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: desk.narrow ? 8 : 13
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 46
            Layout.maximumHeight: 46
            spacing: 5
            Item {
                Layout.preferredWidth: desk.rail ? 48 : Files.prefs.sidebarWidth + 5
                Layout.fillHeight: true
                MaterialShape {
                    anchors.left: parent.left
                    anchors.leftMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    height: 40
                    shape: Files.split ? MaterialShape.Cookie9Sided : MaterialShape.SoftBurst
                    color: Theme.primary
                    animationDuration: Motion.effectsDefault
                    FileLabel {
                        anchors.centerIn: parent
                        text: "󰉋"
                        color: Theme.primaryInk
                        font.family: Theme.mono
                        font.pixelSize: 20
                    }
                }
                RoleLabel {
                    visible: !desk.rail
                    anchors.left: parent.left
                    anchors.leftMargin: 53
                    anchors.verticalCenter: parent.verticalCenter
                    scope: "settings"
                    role: "title"
                    text: "Aura Files"
                    font.pixelSize: 23
                    font.weight: Font.Bold
                }
                Grip {
                    anchors.fill: parent
                    Accessible.name: "Mover painel"
                }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                radius: 22
                color: Theme.high
                border.width: searchField.activeFocus ? 2 : 0
                border.color: Theme.primary
                FileLabel {
                    x: 15
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰍉"
                    font.family: Theme.mono
                    font.pixelSize: 19
                    color: Theme.variant
                }
                AuraSearchField {
                    id: searchField
                    anchors.fill: parent
                    anchors.leftMargin: 42
                    anchors.rightMargin: clearSearch.visible ? 73 : 38
                    Accessible.name: "Pesquisar arquivos"
                    font.pixelSize: 15
                    color: Theme.textColor
                    placeholderTextColor: Theme.variant
                    placeholderText: desk.narrow ? "Pesquisar" : desk.pane.local ? "Pesquisar em " + Files.name(desk.pane.path) : "Pesquisar arquivos e pastas"
                    text: desk.pane.query
                    onTextEdited: {
                        const value = text;
                        if (!desk.pane.local)
                            desk.pane.go(Files.home);
                        desk.pane.query = value;
                        forceActiveFocus();
                        delay.restart();
                    }
                    onAccepted: {
                        delay.stop();
                        desk.pane.load();
                        desk.focusDesk();
                    }
                    Keys.onEscapePressed: e => {
                        e.accepted = desk.key(e);
                    }
                    Timer {
                        id: delay
                        interval: 240
                        onTriggered: desk.pane.load()
                    }
                }
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    FileButton {
                        id: clearSearch
                        visible: desk.pane.searching
                        glyph: "×"
                        hint: "Limpar busca"
                        onClicked: {
                            desk.pane.query = "";
                            desk.pane.roots = [];
                            desk.pane.filter = {
                                recursive: true
                            };
                            desk.pane.load();
                        }
                    }
                    FileButton {
                        glyph: "󰈲"
                        hint: "Filtros de busca"
                        selected: desk.filters
                        onClicked: desk.filters = !desk.filters
                    }
                }
            }
            Grip {
                Layout.preferredWidth: desk.narrow ? 5 : 18
                Layout.fillHeight: true
            }
            FileButton {
                visible: Files.busy || Files.undoCount > 0 || !!Files.lastJob
                glyph: "󰪞"
                hint: "Operações"
                selected: desk.jobsOpen
                onClicked: desk.jobsOpen = !desk.jobsOpen
            }
            FileButton {
                visible: !desk.narrow
                glyph: "󰒓"
                hint: "Configurar Aura Files"
                onClicked: {
                    Files.close();
                    Utilities.settings(11);
                }
            }
            FileButton {
                glyph: "󰐃"
                hint: "Fixar painel"
                selected: Files.pinned
                onClicked: Files.pinned = !Files.pinned
            }
            FileButton {
                glyph: Files.expanded ? "󰊔" : "󰊓"
                hint: "Expandir"
                onClicked: Files.expanded = !Files.expanded
            }
            FileButton {
                glyph: "×"
                hint: "Fechar"
                onClicked: Files.close()
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            spacing: 10
            ColumnLayout {
                Layout.preferredWidth: navigation.extent
                Layout.maximumWidth: Layout.preferredWidth
                Layout.minimumWidth: Layout.preferredWidth
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                spacing: 6
                FileSidebar {
                    compact: desk.rail
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                }
                FileButton {
                    Layout.fillWidth: true
                    glyph: Files.prefs.rail ? "󰕰" : "󰍜"
                    text: desk.rail ? "" : "Recolher"
                    hint: "Barra lateral"
                    onClicked: Files.set("rail", !Files.prefs.rail)
                }
            }
            Rectangle {
                id: body
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                radius: desk.narrow ? 24 : 34
                bottomLeftRadius: desk.narrow ? 18 : 25
                color: Theme.mix(Theme.surface, Theme.high, .25)
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: desk.narrow ? 10 : 16
                    spacing: 6
                    Loader {
                        Layout.fillWidth: true
                        visible: active
                        active: desk.filters
                        sourceComponent: FileFilters {
                            pane: desk.pane
                            onDone: {
                                desk.filters = false;
                                desk.focusDesk();
                            }
                        }
                    }
                    Rectangle {
                        visible: desk.editAddress
                        Layout.fillWidth: true
                        implicitHeight: 40
                        radius: 18
                        color: Theme.high
                        AuraSearchField {
                            id: addressField
                            anchors.fill: parent
                            anchors.margins: 8
                            Accessible.name: "Endereço"
                            color: Theme.textColor
                            font.pixelSize: 15
                            onAccepted: {
                                Files.resolve(text);
                                desk.focusDesk();
                            }
                            Keys.onEscapePressed: desk.focusDesk()
                        }
                    }
                    GridLayout {
                        columns: desk.denseSplit ? 1 : 2
                        columnSpacing: 0
                        rowSpacing: 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumWidth: 0
                        Layout.minimumHeight: 0
                        FilePane {
                            desk: desk
                            pane: Files.leftPane
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.minimumWidth: 0
                            Layout.fillHeight: true
                            Layout.preferredHeight: 1
                            Layout.minimumHeight: 0
                        }
                        Loader {
                            active: Files.split
                            visible: active
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.minimumWidth: 0
                            Layout.fillHeight: true
                            Layout.preferredHeight: 1
                            Layout.minimumHeight: 0
                            sourceComponent: FilePane {
                                desk: desk
                                pane: Files.rightPane
                            }
                        }
                    }
                }
            }
            Loader {
                Layout.preferredWidth: Math.min(desk.width * .23, 265)
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                active: Files.prefs.details && !Files.split && desk.width > 915
                visible: active
                sourceComponent: FileDetails {
                    pane: desk.pane
                }
            }
        }
    }
    Grip {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: 31
        height: 31
        resize: true
        visible: !Files.expanded
        FileLabel {
            anchors.centerIn: parent
            text: "◢"
            color: Theme.outline
            font.pixelSize: 12
        }
    }
    FileButton {
        visible: Files.busy && !desk.jobsOpen
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 22
        anchors.horizontalCenter: parent.horizontalCenter
        text: Files.progressText
        selected: true
        onClicked: desk.jobsOpen = true
    }
    Loader {
        anchors.fill: parent
        active: desk.jobsOpen
        sourceComponent: FileJobs {
            onDismiss: desk.jobsOpen = false
        }
    }
    Loader {
        anchors.fill: parent
        active: !!Files.menu
        sourceComponent: FileMenu {
            desk: desk
        }
    }
    Loader {
        anchors.fill: parent
        active: Files.quick
        sourceComponent: FileLook {
            desk: desk
        }
    }
    Loader {
        anchors.fill: parent
        active: !!desk.overlay
        sourceComponent: FilePrompt {
            request: desk.overlay
        }
    }
    Rectangle {
        visible: !!Files.message && !Files.conflict && !Files.menu && !desk.jobsOpen
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 25
        anchors.horizontalCenter: parent.horizontalCenter
        height: 42
        width: Math.min(desk.width - 30, snack.implicitWidth + 38)
        radius: 21
        color: Theme.inverse
        FileLabel {
            id: snack
            anchors.centerIn: parent
            width: parent.width - 26
            text: Files.message
            color: Theme.inverseInk
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
