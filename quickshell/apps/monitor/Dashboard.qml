pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.design
import "Catalog.js" as C

ColumnLayout {
    id: root
    required property var host
    readonly property bool edit: host.page === "studio"
    readonly property bool stacked: width < 570
    spacing: 10
    RowLayout {
        Layout.fillWidth: true
        spacing: 4
        AppLabel {
            text: root.edit ? "Studio" : "Visão geral"
            font.pixelSize: 21
            font.weight: Font.DemiBold
            Layout.fillWidth: true
        }
        IconButton {
            visible: !!DesktopPrefs.saveError
            glyph: "󰑐"
            hint: "Falha ao salvar · Tentar novamente"
            onClicked: DesktopPrefs.save()
        }
        TypeSelector {
            Layout.preferredWidth: Math.min(182, root.width * .39)
            model: root.host.names
            currentIndex: model.indexOf(root.host.layoutName)
            onActivated: i => root.host.select(model[i])
        }
        IconButton {
            glyph: root.edit ? "󰋜" : "󰙀"
            active: root.edit
            hint: root.edit ? "Ver painel" : "Editar layout"
            onClicked: Monitor.go(root.edit ? "overview" : "studio")
        }
        IconButton {
            visible: root.edit
            glyph: "󰐕"
            hint: "Adicionar módulo"
            onClicked: {
                root.host.add(C.item("cpu", 0, 2));
                Qt.callLater(() => field.contentY = Math.max(0, field.contentHeight - field.height));
            }
        }
        IconButton {
            visible: root.edit
            glyph: "󰆓"
            hint: "Salvar layout"
            active: root.host.dirty
            enabled: root.host.dirty && !!inspector.item
            onClicked: inspector.item.save()
        }
    }
    GridLayout {
        columns: root.stacked ? 1 : 2
        columnSpacing: 10
        Layout.fillWidth: true
        Layout.fillHeight: true
        Flickable {
            id: field
            Layout.fillHeight: true
            Layout.fillWidth: true
            Layout.minimumHeight: 110
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            readonly property int cols: width < 535 ? 2 : 4
            readonly property var pack: C.pack(root.host.modules, cols, root.edit)
            readonly property real cw: (width + 8) / cols
            readonly property real ch: Math.max(108, Math.min(200, (height + 8) / 4))
            contentHeight: Math.max(0, pack.rows * ch - 8)
            Repeater {
                model: root.host.modules.length
                delegate: Meter {
                    id: tile
                    required property int index
                    host: root.host
                    spec: host.modules[index] || C.item("cpu")
                    readonly property var box: field.pack.rects[index]
                    visible: !!box
                    inView: visible && y + height >= field.contentY && y <= field.contentY + field.height
                    x: (box?.x || 0) * field.cw + moveArea.dx
                    y: (box?.y || 0) * field.ch + moveArea.dy
                    width: Math.max(94, (box?.w || 1) * field.cw - 8 + resize.dx)
                    height: Math.max(68, (box?.h || 1) * field.ch - 8 + resize.dy)
                    editing: root.edit
                    selected: editing && host.chosen === index
                    opacity: spec.hidden ? .55 : 1
                    z: moveArea.pressed || resize.pressed ? 5 : 0
                    MouseArea {
                        id: moveArea
                        anchors.fill: parent
                        enabled: root.edit
                        preventStealing: true
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        property point start
                        property real dx: 0
                        property real dy: 0
                        onPressed: e => {
                            tile.host.chosen = tile.index;
                            start = mapToItem(field, e.x, e.y);
                        }
                        onPositionChanged: e => {
                            if (!pressed)
                                return;
                            const pos = mapToItem(field, e.x, e.y);
                            dx = pos.x - start.x;
                            dy = pos.y - start.y;
                        }
                        onCanceled: {
                            dx = 0;
                            dy = 0;
                        }
                        onReleased: {
                            const cx = (tile.x + tile.width / 2) / field.cw, cy = (tile.y + tile.height / 2) / field.ch;
                            const i = field.pack.rects.findIndex(b => b && cx >= b.x && cx < b.x + b.w && cy >= b.y && cy < b.y + b.h);
                            dx = 0;
                            dy = 0;
                            tile.host.move(i);
                        }
                    }
                    Rectangle {
                        visible: tile.selected
                        width: 28
                        height: 28
                        radius: 13
                        color: Theme.primary
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        AppLabel {
                            anchors.centerIn: parent
                            text: "◢"
                            color: Theme.primaryInk
                        }
                        MouseArea {
                            id: resize
                            anchors.fill: parent
                            preventStealing: true
                            cursorShape: Qt.SizeFDiagCursor
                            property point start
                            property real dx: 0
                            property real dy: 0
                            onPressed: e => start = mapToItem(field, e.x, e.y)
                            onPositionChanged: e => {
                                if (!pressed)
                                    return;
                                const pos = mapToItem(field, e.x, e.y);
                                dx = pos.x - start.x;
                                dy = pos.y - start.y;
                            }
                            onCanceled: {
                                dx = 0;
                                dy = 0;
                            }
                            onReleased: {
                                const w = Math.max(1, Math.min(4, Math.round((tile.width + 8) / field.cw)));
                                const h = Math.max(1, Math.min(3, Math.round((tile.height + 8) / field.ch)));
                                dx = 0;
                                dy = 0;
                                tile.host.change({
                                    w,
                                    h
                                });
                            }
                        }
                    }
                }
            }
            AppLabel {
                anchors.centerIn: parent
                visible: !field.pack.rows
                text: "Módulos ocultos · Abrir Studio"
            }
        }
        Loader {
            id: inspector
            active: root.edit
            visible: active
            Layout.fillHeight: true
            Layout.fillWidth: root.stacked
            Layout.preferredWidth: 222
            Layout.preferredHeight: root.stacked ? 145 : 260
            sourceComponent: Component {
                Studio {
                    host: root.host
                }
            }
        }
    }
}
