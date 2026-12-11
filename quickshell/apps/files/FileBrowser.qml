pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import M3Shapes

Item {
    id: view
    required property var pane
    required property var desk
    readonly property int mode: pane.tab.view
    readonly property bool grid: mode === 0
    readonly property bool compact: mode === 2
    readonly property bool owners: Files.prefs.owners && width - sizeW - typeW - timeW > 379
    readonly property int sizeW: width > 380 ? Math.min(width * .27, Files.prefs.sizeCol) : 0
    readonly property int typeW: width > 620 ? Math.min(width * .22, Files.prefs.typeCol) : 0
    readonly property int timeW: width > 510 ? Math.min(width * .28, Files.prefs.dateCol) : 0
    readonly property int ownW: owners ? 180 : 0
    readonly property int nameW: Math.max(80, width - 12 - sizeW - typeW - timeW - ownW)
    readonly property int columns: grid ? Math.max(1, Math.floor(width / (Files.prefs.iconSize + 72 + 18 * (1 - Files.prefs.density)))) : 1
    readonly property int extent: grid ? Files.prefs.iconSize + 83 - 10 * Files.prefs.density : compact ? 32 : 48 + 8 * (1 - Files.prefs.density)
    Binding {
        target: view.pane
        property: "columns"
        value: view.columns
    }
    property point origin
    property var prior: []
    function menu(item, m, bg = false) {
        Files.active = pane.slot;
        desk.focusDesk();
        desk.menuAt(item, m.x, m.y, bg);
    }
    function selectBox() {
        const a = Math.floor((box.y + list.contentY) / list.cellHeight), b = Math.floor((box.y + box.height + list.contentY) / list.cellHeight);
        const x = Math.max(0, Math.floor(box.x / list.cellWidth)), y = Math.min(columns - 1, Math.floor((box.x + box.width) / list.cellWidth));
        let range = prior.slice();
        for (let i = Math.max(0, a); i <= b; i++)
            for (let j = x; j <= y; j++)
                if (i * columns + j < list.count)
                    range.push(i * columns + j);
        pane.selected = Array.from(new Set(range));
        pane.cursor = pane.selected[0] ?? -1;
    }
    Row {
        id: heads
        visible: !view.grid
        height: visible ? 31 : 0
        Repeater {
            model: [["name", "Nome", view.nameW, ""], ["size", "Tamanho", view.sizeW, "sizeCol"], ["kind", "Tipo", view.typeW, "typeCol"], ["time", view.pane.trash ? "Exclusão" : "Modificação", view.timeW, "dateCol"], ["owner", "Dono · modo", view.ownW, ""]]
            Item {
                id: head
                required property var modelData
                width: modelData[2]
                height: 31
                visible: width > 0
                FileLabel {
                    anchors.fill: parent
                    anchors.leftMargin: 7
                    text: head.modelData[1] + (view.pane.tab.sort === head.modelData[0] ? (view.pane.tab.desc ? "  ↓" : "  ↑") : "")
                    font.pixelSize: 12
                    color: sortMouse.containsMouse ? Theme.primary : Theme.variant
                    font.weight: Font.Bold
                }
                MouseArea {
                    id: sortMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    Accessible.name: "Ordenar por " + head.modelData[1]
                    onClicked: {
                        Files.active = view.pane.slot;
                        view.pane.order(head.modelData[0]);
                    }
                }
                MouseArea {
                    visible: !!head.modelData[3]
                    anchors.left: parent.left
                    width: 8
                    height: parent.height
                    cursorShape: Qt.SplitHCursor
                    property real start
                    property real base
                    onPressed: m => {
                        start = mapToGlobal(m.x, m.y).x;
                        base = head.width;
                    }
                    onReleased: m => Files.set(head.modelData[3], base + start - mapToGlobal(m.x, m.y).x)
                    Rectangle {
                        anchors.centerIn: parent
                        width: 1
                        height: 16
                        color: Theme.outlineVariant
                    }
                }
            }
        }
    }
    Connections {
        target: view.pane
        function onPosition(i) {
            list.positionViewAtIndex(i, GridView.Contain);
        }
        function onPathChanged() {
            list.positionViewAtBeginning();
        }
    }
    Rectangle {
        id: dragChip
        z: 10
        width: 121
        height: 36
        radius: 18
        color: Theme.primary
        visible: Drag.active
        Drag.hotSpot.x: 5
        Drag.hotSpot.y: 5
        Drag.keys: ["aura-files"]
        FileLabel {
            anchors.centerIn: parent
            text: Files.dragPaths.length + (Files.dragPaths.length === 1 ? " item" : " itens")
            color: Theme.primaryInk
        }
    }
    Item {
        anchors.fill: parent
        anchors.topMargin: heads.height
        clip: true
        MouseArea {
            id: back
            parent: list.contentItem
            z: -1
            x: list.contentX
            y: list.contentY
            width: list.width
            height: list.height
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            preventStealing: true
            onPressed: m => {
                Files.active = view.pane.slot;
                view.desk.focusDesk();
                view.origin = Qt.point(m.x, m.y);
                view.prior = m.modifiers & Qt.ControlModifier ? view.pane.selected : [];
                if (!view.prior.length)
                    view.pane.select(-1);
                if (m.button === Qt.RightButton)
                    view.menu(back, m, true);
            }
            onPositionChanged: if (pressed && pressedButtons === Qt.LeftButton)
                view.selectBox()
        }
        Rectangle {
            id: box
            z: 6
            visible: back.pressed && back.pressedButtons === Qt.LeftButton
            x: Math.min(view.origin.x, back.mouseX)
            y: Math.min(view.origin.y, back.mouseY)
            width: Math.abs(back.mouseX - view.origin.x)
            height: Math.abs(back.mouseY - view.origin.y)
            radius: 6
            color: Qt.alpha(Theme.primary, .18)
            border.width: 1
            border.color: Theme.primary
        }
        FileDrop {
            id: backgroundDrop
            destination: view.pane.local ? view.pane.path : ""
        }
        GridView {
            id: list
            anchors.fill: parent
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            cellWidth: Math.max(1, Math.floor(width / view.columns))
            cellHeight: view.extent
            model: view.pane.rows
            cacheBuffer: 80
            ScrollBar.vertical: ScrollBar {}
            delegate: Item {
                id: tile
                required property var modelData
                required property int index
                readonly property bool selected: view.pane.selected.includes(index)
                readonly property var file: modelData
                width: list.cellWidth
                height: list.cellHeight
                Rectangle {
                    id: card
                    anchors.fill: parent
                    anchors.margins: view.grid ? 4 : 1
                    anchors.rightMargin: view.grid ? 5 : 9
                    color: tile.selected || drop.containsDrag ? Theme.primaryContainer : hit.containsMouse ? Theme.high : "transparent"
                    radius: view.grid ? (tile.selected ? 24 : 15) : tile.selected ? 16 : 8
                    Behavior on radius {
                        enabled: Motion.allowed("selections")
                        PanelSpring {}
                    }
                    Behavior on color {
                        ColorAnimation {
                            duration: Motion.selectionMs
                        }
                    }
                    FileIcon {
                        id: icon
                        item: tile.file
                        small: view.compact
                        x: view.grid ? (parent.width - width) / 2 : 7
                        y: view.grid ? 7 : (parent.height - height) / 2
                        width: view.grid ? Math.max(1, parent.width - 18) : height
                        height: view.grid ? Math.max(1, parent.height - 48) : view.compact ? 22 : 32
                    }
                    FileLabel {
                        x: view.grid ? 6 : icon.width + 16
                        y: view.grid ? icon.y + icon.height + 3 : 0
                        width: Math.max(1, view.grid ? parent.width - 12 : view.nameW - x - 5)
                        height: view.grid ? 34 : view.pane.trash && !view.compact ? parent.height * .54 : parent.height
                        text: tile.file.name.replace(/[\r\n]/g, "↵")
                        font.pixelSize: view.compact ? 13 : 14
                        horizontalAlignment: view.grid ? Text.AlignHCenter : Text.AlignLeft
                        color: tile.selected ? Theme.primaryText : Theme.textColor
                        maximumLineCount: view.grid ? 2 : 1
                        wrapMode: view.grid ? Text.Wrap : Text.NoWrap
                    }
                    FileLabel {
                        visible: view.pane.trash && !view.grid && !view.compact
                        x: icon.width + 16
                        y: parent.height * .49
                        width: Math.max(1, view.nameW - x - 5)
                        height: parent.height * .44
                        text: tile.file.origin
                        elide: Text.ElideMiddle
                        color: Theme.variant
                        font.pixelSize: 11
                    }
                    Row {
                        visible: !view.grid
                        x: view.nameW
                        height: parent.height
                        FileLabel {
                            width: view.sizeW
                            height: parent.height
                            text: tile.file.dir ? "—" : Files.bytes(tile.file.size)
                            font.pixelSize: 12
                            color: Theme.variant
                        }
                        FileLabel {
                            width: view.typeW
                            height: parent.height
                            text: tile.file.kind
                            font.pixelSize: 12
                            color: Theme.variant
                        }
                        FileLabel {
                            width: view.timeW
                            height: parent.height
                            text: tile.file.deleted?.slice(0, 16) || tile.file.date
                            font.pixelSize: 12
                            color: Theme.variant
                        }
                        FileLabel {
                            width: view.ownW
                            height: parent.height
                            text: tile.file.owner + "  " + tile.file.mode
                            font.pixelSize: 11
                            color: Theme.variant
                        }
                    }
                    Rectangle {
                        visible: tile.selected && view.grid
                        width: 22
                        height: 22
                        radius: 11
                        color: Theme.primary
                        x: 6
                        y: 6
                        FileLabel {
                            anchors.centerIn: parent
                            text: "✓"
                            font.weight: Font.Bold
                            color: Theme.primaryInk
                        }
                    }
                    MouseArea {
                        id: hit
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        preventStealing: true
                        Accessible.name: tile.file.name
                        Accessible.role: Accessible.ListItem
                        Accessible.selected: tile.selected
                        property point start
                        property bool moved: false
                        onPressed: m => {
                            view.desk.focusDesk();
                            Files.active = view.pane.slot;
                            start = Qt.point(m.x, m.y);
                            moved = false;
                            if (m.button === Qt.MiddleButton) {
                                if (tile.file.dir)
                                    view.pane.add(tile.file.path);
                                return;
                            }
                            if (!tile.selected || (m.modifiers & (Qt.ShiftModifier | Qt.ControlModifier)))
                                view.pane.select(tile.index, m.modifiers);
                            if (m.button === Qt.RightButton)
                                view.menu(hit, m);
                        }
                        onPositionChanged: m => {
                            if (!(pressedButtons & Qt.LeftButton) || view.pane.trash || !tile.selected)
                                return;
                            if (!moved && Math.hypot(m.x - start.x, m.y - start.y) < 9)
                                return;
                            moved = true;
                            const pt = mapToItem(view, m.x, m.y);
                            dragChip.x = pt.x - 5;
                            dragChip.y = pt.y - 5;
                            if (!dragChip.Drag.active) {
                                Files.dragPaths = view.pane.paths;
                                dragChip.Drag.active = true;
                            }
                        }
                        onReleased: m => {
                            if (moved) {
                                dragChip.Drag.drop();
                                Files.dragPaths = [];
                                return;
                            }
                            if (m.button === Qt.LeftButton && !(m.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))) {
                                view.pane.select(tile.index);
                                if (Files.prefs.single && tile.file.dir && !view.pane.trash)
                                    view.pane.openItem(tile.file);
                            }
                        }
                        onCanceled: {
                            dragChip.Drag.cancel();
                            Files.dragPaths = [];
                        }
                        onDoubleClicked: m => {
                            if (m.button === Qt.LeftButton && !view.pane.trash)
                                view.pane.openItem(tile.file);
                        }
                        ToolTip.visible: containsMouse && !pressed && !Files.menu
                        ToolTip.delay: 850
                        ToolTip.text: (tile.file.origin ? tile.file.origin + " · " + tile.file.deleted : tile.file.path).replace(/</g, "‹")
                    }
                    FileDrop {
                        id: drop
                        destination: tile.file.dir && !view.pane.trash ? tile.file.path : ""
                    }
                }
            }
        }
        Column {
            visible: !list.count && !view.pane.busy
            anchors.centerIn: parent
            spacing: 12
            width: parent.width - 20
            MaterialShape {
                width: 64
                height: 64
                anchors.horizontalCenter: parent.horizontalCenter
                shape: MaterialShape.Cookie9Sided
                color: Theme.secondaryContainer
                FileLabel {
                    anchors.centerIn: parent
                    font.family: Theme.mono
                    text: view.pane.searching ? "󰍉" : "󰉋"
                    font.pixelSize: 29
                    color: Theme.secondaryText
                }
            }
            FileLabel {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: view.pane.problem || (view.pane.searching ? "Nada encontrado" : view.pane.trash ? "Lixeira vazia" : "Esta pasta está vazia")
                wrapMode: Text.Wrap
                maximumLineCount: 3
                color: Theme.variant
            }
        }
    }
}
