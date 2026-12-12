pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import M3Shapes

PanelFrame {
    surfaceKey:"launcher"
    id: panel
    readonly property var opts: LauncherConfig.options
    readonly property bool animate: opts.motion && Motion.allowed("panels")
    panelWidth: opts.width
    panelHeight: Math.min(opts.height, 184 + opts.visibleRows * (Math.max([46, 57, 66][opts.density], opts.thumb + 10) + 2) + (opts.playing && MediaSession.available ? 80 : 0))
    panelRadius: opts.radius
    panelColor: Qt.alpha(Theme.low, opts.opacity / 100)
    motionScale: animate ? 1 : 0
    homeX:opts.position===0?10:opts.position===2?sw-panelWidth-10:(sw-panelWidth)/2
    homeY:opts.position===3?(sh-panelHeight)/2:plan.depth[0]+6
    layerName: "qs-launcher"
    Connections {
        target: Notices
        function onLockedChanged() {
            if (Notices.locked)
                panel.requestedVisible = false;
        }
    }
    content: FocusScope {
        id: page
        focus: true
        onEnabledChanged: if (enabled && panel.showingSurface && visible)
            query.forceActiveFocus()
        readonly property var results: engine.results
        readonly property bool narrow: width < 650
        readonly property bool small: height < 465
        readonly property int rowHeight: Math.max([46, 57, 66][panel.opts.density], panel.opts.thumb + 10)
        readonly property var sources: LauncherConfig.providers.filter(p => p.enabled)
        readonly property var source: LauncherConfig.get(engine.sourceId)
        readonly property var categories: [["", "Todos"], ["favorite", "Favoritos"], ["Network", "Internet"], ["AudioVideo", "Multimídia"], ["Development", "Desenvolvimento"], ["Office", "Escritório"], ["Game", "Jogos"], ["Utility", "Utilitários"], ["System", "Sistema"], ["Graphics", "Gráficos"]]
        property string category: ""
        property string message: ""
        property var contextual: null
        property bool menu: false
        property int actionIndex: 0
        property bool palette: false
        Timer {
            id: typing
            interval: 90
        }
        readonly property bool side: !!contextual || (!Gaming.minimal && !narrow && panel.opts.preview && !!engine.current)
        readonly property var previewRow: contextual || engine.current
        readonly property color accent: panel.opts.color ? Theme.primary : Theme.variant
        readonly property string suggestion: {
            const word = query.text.trim().toLowerCase();
            if (!word || word.includes(":"))
                return "";
            return sources.find(p => p.prefix === word)?.prefix || sources.find(p => p.prefix.startsWith(word))?.prefix || "";
        }
        function openSource(id, text = "") {
            contextual = null;
            palette = false;
            category = "";
            query.text = (id ? LauncherConfig.get(id).prefix + ": " : "") + text;
            query.cursorPosition = query.text.length;
            query.forceActiveFocus();
        }
        onPaletteChanged: if (palette) {
            Qt.callLater(() => {
                if (palette) grid.currentIndex = Math.max(0, sources.findIndex(p => p.id === engine.sourceId));
            });
            query.forceActiveFocus();
        }
        function reset() {
            const start = panel.opts.start;
            openSource(LauncherConfig.get(start)?.enabled ? start : "");
            list.positionViewAtBeginning();
        }
        function cycle(direction) {
            const ids = ["", ...sources.map(p => p.id)];
            const i = ids.indexOf(engine.sourceId);
            openSource(ids[(i + direction + ids.length) % ids.length], engine.parsed.q);
        }
        function context(row, actions = true) {
            if (!row)
                return;
            contextual = row;
            menu = actions;
            actionIndex = 0;
            query.forceActiveFocus();
        }
        function run(index = 0) {
            const r = contextual || engine.current;
            contextual = null;
            menu = false;
            if (r)
                router.run(r, index);
        }
        function select(i) {
            if (!results.length)
                return;
            engine.choose(i);
            list.positionViewAtIndex(engine.index, ListView.Contain);
        }
        function handle(event) {
            const ctrl = event.modifiers & Qt.ControlModifier;
            const shift = event.modifiers & Qt.ShiftModifier;
            const key = event.key;
            if (key === Qt.Key_Escape) {
                if (contextual)
                    contextual = null;
                else if (palette)
                    palette = false;
                else if (category)
                    category = "";
                else if (engine.parsed.q && engine.sourceId && source)
                    openSource(source.id);
                else if (query.text)
                    openSource("");
                else
                    panel.requestedVisible = false;
            } else if (palette && !ctrl) {
                if (key === Qt.Key_Left || key === Qt.Key_Backtab)
                    grid.moveCurrentIndexLeft();
                else if (key === Qt.Key_Right || key === Qt.Key_Tab)
                    grid.moveCurrentIndexRight();
                else if (key === Qt.Key_Up)
                    grid.moveCurrentIndexUp();
                else if (key === Qt.Key_Down)
                    grid.moveCurrentIndexDown();
                else if ((key === Qt.Key_Return || key === Qt.Key_Enter) && grid.currentIndex >= 0)
                    openSource(sources[grid.currentIndex].id, engine.parsed.q);
                else
                    return false;
            } else if (ctrl && key === Qt.Key_Space)
                palette = !palette;
            else if (ctrl && key === Qt.Key_K) {
                query.forceActiveFocus();
                query.selectAll();
            } else if (ctrl && key === Qt.Key_U)
                openSource("");
            else if (contextual) {
                if (!menu) {
                    contextual = null;
                    return true;
                }
                const n = contextual.actions.length;
                if (key === Qt.Key_Up || key === Qt.Key_Backtab)
                    actionIndex = (actionIndex + n - 1) % n;
                else if (key === Qt.Key_Down || key === Qt.Key_Tab)
                    actionIndex = (actionIndex + 1) % n;
                else if (key === Qt.Key_Enter || key === Qt.Key_Return)
                    run(actionIndex);
                else if (key === Qt.Key_Left || key === Qt.Key_Menu)
                    contextual = null;
                else
                    return false;
            } else if (key === Qt.Key_Tab || key === Qt.Key_Backtab) {
                if (!ctrl && suggestion && !shift)
                    openSource(sources.find(p => p.prefix === suggestion).id);
                else
                    cycle(shift || key === Qt.Key_Backtab ? -1 : 1);
            } else if (key === Qt.Key_Menu || (key === Qt.Key_F10 && shift) || (ctrl && key === Qt.Key_J))
                context(engine.current);
            else if (key === Qt.Key_Up || key === Qt.Key_Down)
                select(engine.index + (key === Qt.Key_Up ? -1 : 1));
            else if (key === Qt.Key_PageUp || key === Qt.Key_PageDown)
                select(engine.index + (key === Qt.Key_PageUp ? -1 : 1) * Math.max(1, Math.floor(list.height / rowHeight)));
            else if ((key === Qt.Key_Home || key === Qt.Key_End) && (ctrl || !query.text))
                select(key === Qt.Key_Home ? 0 : results.length - 1);
            else if (key === Qt.Key_Enter || key === Qt.Key_Return) {
                if (event.modifiers & [Qt.ControlModifier, Qt.AltModifier, Qt.ShiftModifier][panel.opts.modifier]) {
                    if (engine.current?.actions.length > 1)
                        run(1);
                } else
                    run();
            } else
                return false;
            return true;
        }
        Component.onCompleted: if (panel.requestedVisible)
            reset()
        Connections {
            target: panel
            function onRequestedVisibleChanged() {
                if (panel.requestedVisible)
                    page.reset();
                else {
                    page.contextual = null;
                    page.palette = false;
                    query.clear();
                }
            }
        }
        LauncherEngine {
            id: engine
            active: (panel.requestedVisible || panel.forwarding || Composition.offered(panel)) && !Notices.locked
            input: query.text
            category: page.category
            onReveal: path => {
                Composition.depart(panel,["files"],true)
                panel.requestedVisible = false;
                Files.open(path, true);
            }
            // Provider completions must not pull a user back to the selection
            // while they scroll. Keyboard selection already calls page.select.
            onInputChanged: if (engine.active && list) list.positionViewAtBeginning()
        }
        LauncherActions {
            id: router
            engine: engine
            onClose: {
                // Only a synchronous, interactive destination on this output
                // can claim a launcher activation, even across a wide desktop.
                Composition.depart(panel, [], true)
                panel.requestedVisible = false
            }
            onPreview: row => page.context(row, false)
            onFailure: text => page.message = text
        }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: page.small ? 12 : 16
            spacing: page.small ? 6 : 10
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: page.small ? 52 : 66
                color: Theme.surface
                radius: Math.min(height / 2, panel.opts.radius)
                border.color: query.activeFocus ? page.accent : Theme.outlineVariant
                border.width: query.activeFocus ? 2 : 1
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8
                    Item {
                        Layout.preferredWidth: page.small ? 36 : 44
                        Layout.preferredHeight: Layout.preferredWidth
                        MaterialShape {
                            anchors.fill: parent
                            shape: page.source ? MaterialShape.Cookie9Sided : MaterialShape.Clover4Leaf
                            color: page.accent
                            animationDuration: panel.animate ? Motion.effectsDefault : 0
                        }
                        Text {
                            anchors.centerIn: parent
                            text: page.source?.icon || "󰍉"
                            font.family: Theme.mono
                            font.pixelSize: 21
                            color: Theme.primaryInk
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: page.palette = !page.palette
                        }
                    }
                    AuraSearchField {
                        id: query
                        // Window activation can be transient while this field is
                        // still disabled by the entrance transition.
                        onActiveFocusChanged: if (activeFocus && panel.showingSurface && panel.display)
                            panel.display.receivedInputFocus = true
                        Layout.fillWidth: true
                        Layout.minimumWidth: 28
                        focus: true
                        padding: 0
                        maximumLength: 256
                        placeholderText: page.narrow ? "Buscar na Aura" : "Pesquisar na Aura"
                        Accessible.name: "Busca universal"
                        color: Theme.textColor
                        placeholderTextColor: Theme.variant
                        font.pixelSize: page.small ? 17 : 21
                        onTextChanged: {
                            typing.restart();
                            page.message = "";
                            page.contextual = null;
                            page.palette = false;
                            if (!/^[\w-]+:/.test(text))
                                page.category = "";
                        }
                        Keys.onPressed: event => event.accepted = page.handle(event)
                    }
                    ChoiceButton {
                        visible: !!page.suggestion && !page.narrow
                        text: page.suggestion + ":  Tab"
                        chosen: true
                        onClicked: page.openSource(page.sources.find(p => p.prefix === page.suggestion).id)
                    }
                    IconButton {
                        visible: !!query.text
                        glyph: "󰅖"
                        hint: "Limpar"
                        onClicked: page.openSource("")
                    }
                    IconButton {
                        visible: !page.narrow
                        glyph: "󰞅"
                        hint: "Seletor de emoji"
                        onClicked: {
                            panel.requestedVisible = false;
                            EmojiPickerState.open();
                        }
                    }
                    IconButton {
                        glyph: "󰒓"
                        hint: "Personalizar busca"
                        onClicked: Utilities.settings(12)
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                visible: panel.opts.chips !== 0 || !!page.source || page.palette
                IconButton {
                    glyph: page.palette ? "󰅖" : "󰀻"
                    active: page.palette
                    hint: "Todas as fontes"
                    onClicked: page.palette = !page.palette
                }
                TypeSelector {
                    visible: page.narrow
                    Layout.fillWidth: true
                    Layout.minimumWidth: 95
                    model: ["Tudo", ...page.sources.map(p => p.name + "   " + p.prefix + ":")]
                    currentIndex: 1 + page.sources.findIndex(p => p.id === engine.sourceId)
                    onActivated: i => page.openSource(i ? page.sources[i - 1].id : "", engine.parsed.q)
                }
                ListView {
                    id: tabs
                    visible: !page.narrow
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    orientation: ListView.Horizontal
                    spacing: 4
                    clip: true
                    model: [
                        {
                            id: "",
                            name: "Tudo",
                            icon: "󰍉",
                            prefix: ""
                        },
                        ...page.sources]
                    currentIndex: Math.max(0, model.findIndex(p => p.id === engine.sourceId))
                    highlightMoveDuration: panel.animate ? Motion.effectsFast : 0
                    delegate: ChoiceButton {
                        required property var modelData
                        required property int index
                        text: panel.opts.chips === 2 && !chosen ? "" : modelData.name
                        glyph: modelData.icon
                        chosen: ListView.isCurrentItem
                        Accessible.name: modelData.name
                        onClicked: page.openSource(modelData.id, engine.parsed.q)
                        SurfaceHint {
                            owner: parent
                            showing: parent.hovered
                            label: parent.modelData.name + "   " + parent.modelData.prefix + (parent.index ? ":" : "")
                        }
                    }
                }
                TypeSelector {
                    visible: engine.sourceId === "apps"
                    Layout.preferredWidth: page.narrow ? 105 : 148
                    model: page.categories.map(a => a[1])
                    currentIndex: Math.max(0, page.categories.findIndex(a => a[0] === page.category))
                    onActivated: i => {
                        page.category = page.categories[i][0];
                        query.forceActiveFocus();
                    }
                }
            }
            Loader {
                Layout.fillWidth: true
                // A query can hide and restore the transport many times. Keep
                // one instance only while this open page has a media source.
                active: engine.active && panel.opts.playing && MediaSession.available && !page.small
                visible: active && (engine.home || engine.sourceId === "music")
                sourceComponent: LauncherPlayer {
                    presented: panel.showingSurface
                    spectrum: !Gaming.minimal && panel.opts.spectrum
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                spacing: 12
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumWidth: 0
                    visible: !page.narrow || !page.contextual
                    ListView {
                        id: list
                        anchors.fill: parent
                        clip: true
                        spacing: 2
                        reuseItems: !engine.reading
                        model: ScriptModel {
                            values: page.results
                        }
                        add: Transition {
                            enabled: panel.animate && engine.active && !typing.running
                            NumberAnimation {
                                property: "opacity"
                                from: .6
                                to: 1
                                duration: Motion.effectsFast
                            }
                        }
                        remove: Transition {
                            enabled: panel.animate && engine.active && !typing.running && !engine.reading
                            NumberAnimation {
                                property: "opacity"
                                to: 0
                                duration: 65
                            }
                        }
                        displaced: Transition {
                            enabled: panel.animate && engine.active && !typing.running
                            NumberAnimation {
                                property: "y"
                                duration: Motion.effectsFast
                                easing.type: Easing.OutCubic
                            }
                        }
                        currentIndex: engine.index
                        boundsBehavior: Flickable.StopAtBounds
                        highlightMoveDuration: 0
                        cacheBuffer: page.rowHeight * 2
                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                        }
                        delegate: ResultRow {
                            required property int index
                            required property var modelData
                            width: list.width - 7
                            result: modelData
                            selected: index >= 0 && index === engine.index
                            rowHeight: page.rowHeight
                            onSelect: menu => {
                                if (index < 0 || engine.results[index]?.id !== modelData.id)
                                    return;
                                page.select(index);
                                if (menu)
                                    page.context(modelData);
                                else
                                    page.run();
                            }
                        }
                    }
                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - 20
                        visible: !page.results.length
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: page.source?.icon || "󰍉"
                            font.family: Theme.mono
                            font.pixelSize: 36
                            color: page.accent
                        }
                        AppLabel {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: engine.parsed.error || engine.issue || (engine.busy ? "Pesquisando…" : "Nada encontrado")
                        }
                        ChoiceButton {
                            Layout.alignment: Qt.AlignHCenter
                            chosen: true
                            text: engine.sourceId === "bookmarks" ? "Criar marcador" : engine.sourceId === "clipboard" ? "Configurar histórico" : "Explorar fontes"
                            onClicked: {
                                if (engine.sourceId === "bookmarks") {
                                    LauncherConfig.settingsPage = 4;
                                    Utilities.settings(12);
                                } else if (engine.sourceId === "clipboard")
                                    Utilities.settings(10, "Histórico");
                                else
                                    page.palette = true;
                            }
                        }
                    }
                }
                Loader {
                    Layout.preferredWidth: page.narrow ? 1 : Math.min(278, page.width * .34)
                    Layout.fillWidth: page.narrow
                    Layout.fillHeight: true
                    active: page.side
                    visible: active
                    sourceComponent: ResultPane {
                        row: page.previewRow
                        thumb: engine.thumb
                        inspecting: !!page.contextual && !page.menu
                        actions: !!page.contextual && page.menu
                        cursor: page.actionIndex
                        onExecute: i => page.run(i)
                        onDismiss: {
                            page.contextual = null;
                            query.forceActiveFocus();
                        }
                        readonly property string file: row?.provider === "files" && !row.data.folder ? row.data.path : ""
                        onFileChanged: engine.previewFile(file)
                        Component.onCompleted: engine.previewFile(file)
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 6
                Layout.rightMargin: 5
                Layout.preferredHeight: 24
                Text {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    font.family: Theme.sans
                    font.pixelSize: 12
                    color: page.message ? Theme.error : Theme.variant
                    elide: Text.ElideRight
                    text: page.message || (engine.busy ? "Pesquisando…" : page.results.length + (page.results.length === 1 ? " resultado" : " resultados")) + (page.narrow ? "" : "     ↑ ↓   Navegar      Tab   Fontes")
                }
                ChoiceButton {
                    visible: !!engine.current
                    text: page.contextual ? "Voltar" : "Ações   ⌃J"
                    implicitHeight: 26
                    onClicked: {
                        if (page.contextual)
                            page.contextual = null;
                        else
                            page.context(engine.current);
                        query.forceActiveFocus();
                    }
                }
                Text {
                    text: "Esc   Fechar"
                    color: Theme.variant
                    font.family: Theme.sans
                    font.pixelSize: 12
                }
            }
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: 12
            anchors.topMargin: page.small ? 70 : 94
            color: Theme.surface
            radius: 22
            visible: page.palette
            z: 8
            MouseArea {
                anchors.fill: parent
            }
            GridView {
                id: grid
                anchors.fill: parent
                anchors.margins: 12
                clip: true
                cellWidth: width / Math.max(1, Math.floor(width / 182))
                cellHeight: 50
                model: page.palette ? page.sources : []
                delegate: ChoiceButton {
                    required property var modelData
                    width: grid.cellWidth - 5
                    height: 45
                    glyph: modelData.icon
                    chosen: GridView.isCurrentItem
                    text: modelData.name + "   " + modelData.prefix + ":"
                    restTone: Theme.high
                    onClicked: page.openSource(modelData.id, engine.parsed.q)
                }
            }
        }
    }
}
