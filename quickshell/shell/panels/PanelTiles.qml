pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Controls

Item {
    id: grid
    required property var modules
    required property string device
    required property bool routeKnown
    required property bool dnd
    signal activated(var module)
    readonly property bool editing: SystemPanelState.editMode
    readonly property int columns: Math.max(2, Math.min(SystemPanelState.gridColumns, Math.floor((width + 4) / 54)))
    readonly property real pitch: (width + 4) / columns
    readonly property var positions: {
        let row = 0, col = 0;
        const bounds = {};
        for (const m of modules) {
            const span = Math.min(columns, SystemPanelState.widthUnitsFor(m.id));
            if (col + span > columns) { ++row; col = 0 }
            bounds[m.id] = {row, col, span};
            col += span;
        }
        return bounds;
    }
    implicitHeight: modules.length ? (positions[modules[modules.length - 1].id].row + 1) * 54 - 4 : 0
    property string dropTarget: ""
    onEditingChanged: dropTarget = ""
    function place(id, screenPoint, commit) {
        const p = mapFromGlobal(screenPoint.x, screenPoint.y);
        const target = modules.find(m => {
            const c = positions[m.id];
            return p.x >= c.col * pitch && p.x < (c.col + c.span) * pitch
                && p.y >= c.row * 54 && p.y < c.row * 54 + 50;
        });
        dropTarget = commit ? "" : target?.id || "";
        if (commit && target && target.id !== id)
            SystemPanelState.reorderTo(id, SystemPanelState.order.indexOf(target.id));
    }

    // Preserve delegate identity through a move, including keyboard focus and animations.
    ListModel { id: buttons }
    function syncButtons() {
        const ids = modules.map(m => m.id);
        for (let i = 0; i < ids.length; ++i) {
            if (i < buttons.count && buttons.get(i).moduleId === ids[i]) continue;
            let old = i + 1;
            while (old < buttons.count && buttons.get(old).moduleId !== ids[i]) ++old;
            if (old < buttons.count) buttons.move(old, i, 1);
            else buttons.insert(i, {moduleId: ids[i]});
        }
        if (buttons.count > ids.length) buttons.remove(ids.length, buttons.count - ids.length);
    }
    onModulesChanged: syncButtons()
    Repeater {
        model: buttons
        AbstractButton {
            id: tile
            required property string moduleId
            readonly property var module: SystemPanelModules.byId(moduleId)
            readonly property var pos: grid.positions[moduleId]
            readonly property bool wide: (pos?.span ?? 1) > 1
            readonly property bool network: moduleId === "network"
            readonly property bool notifications: moduleId === "notifications"
            readonly property bool active: network ? !!grid.device : notifications && grid.dnd
            readonly property color tone: active ? (network ? Theme.primary : Theme.tertiary) : Theme.surface
            readonly property color ink: active ? (network ? Theme.primaryInk : Theme.tertiaryInk) : Theme.textColor
            readonly property string detail: network ? grid.device || (grid.routeKnown ? "Sem conexão" : "Consultando…")
                    : notifications ? (grid.dnd ? "Ativo" : "Desativado") : ""
            x: (pos?.col ?? 0) * grid.pitch
            y: (pos?.row ?? 0) * 54
            width: Math.max(0, (pos?.span ?? 1) * grid.pitch - 4)
            height: 50
            property bool ready: false
            Component.onCompleted: Qt.callLater(() => ready = true)
            Behavior on x { enabled: tile.ready && Motion.allowed("panels"); NumberAnimation { duration: Motion.effectsFast; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: tile.ready && Motion.allowed("panels"); NumberAnimation { duration: Motion.effectsFast; easing.type: Easing.OutCubic } }
            Behavior on width { enabled: tile.ready && Motion.allowed("panels"); NumberAnimation { duration: Motion.effectsFast; easing.type: Easing.OutCubic } }
            hoverEnabled: true
            Accessible.name: module.label
            Accessible.description: detail
            Keys.onLeftPressed: event => {
                if (grid.editing) SystemPanelState.moveLeft(moduleId);
                event.accepted = grid.editing;
            }
            Keys.onRightPressed: event => {
                if (grid.editing) SystemPanelState.moveRight(moduleId);
                event.accepted = grid.editing;
            }
            SurfaceHint {
                owner: tile
                showing: tile.hovered && !grid.editing
                label: tile.module.label + (tile.detail ? " · " + tile.detail : "")
            }
            background: SegmentFace {
                id: face
                outer: tile.wide ? 18 : 21
                pressed: !grid.editing && tile.down
                color: Theme.stateLayer(tile.tone, tile.ink, tile.hovered || tile.visualFocus, pressed)
                border.width: tile.visualFocus || grid.dropTarget === tile.moduleId ? 2 : 0
                border.color: tile.active ? tile.ink : Theme.primary
            }
            contentItem: Item {
                clip: true
                Rectangle {
                    id: badge
                    x: tile.wide ? 5 : (parent.width - width) / 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: tile.wide ? 38 : 34
                    height: width
                    radius: tile.down ? 9 : 14
                    color: tile.active ? "transparent" : tile.module.confirm ? Theme.errorContainer : tile.wide ? Theme.secondaryContainer : "transparent"
                    Behavior on x { enabled: Motion.allowed("selections"); NumberAnimation { duration: Motion.effectsFast } }
                    Behavior on radius { enabled: Motion.allowed("selections"); PanelSpring {} }
                    Text {
                        anchors.centerIn: parent
                        text: tile.network ? (grid.device.startsWith("wl") ? "󰖩" : "󰈀")
                            : tile.notifications && grid.dnd ? "󰂛" : tile.module.icon
                        font.family: Theme.mono
                        font.pixelSize: 19
                        color: tile.active ? tile.ink : tile.module.confirm ? Theme.error : tile.wide ? Theme.secondaryText : Theme.primary
                    }
                }
                Column {
                    anchors.left: badge.right
                    anchors.leftMargin: 6
                    anchors.right: parent.right
                    anchors.rightMargin: grid.editing ? 23 : 7
                    anchors.verticalCenter: parent.verticalCenter
                    visible: tile.wide && width > 20
                    GlyphLabel {
                        width: parent.width; scope: "controls"; role: "label"
                        text: tile.module.label; font.pixelSize: 13; font.weight: 600
                        color: tile.ink; elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        visible: !!tile.detail
                        text: tile.detail; font.family: Theme.sans; font.pixelSize: 11
                        color: tile.active ? tile.ink : Theme.variant; elide: Text.ElideRight
                    }
                }
            }
            Loader {
                z: 2
                anchors.fill: parent
                active: grid.editing
                sourceComponent: ActionBtn {
                    moduleId: tile.moduleId
                    label: tile.module.label
                    corner: face.bottomRightRadius
                    ink: tile.active ? tile.ink : Theme.primary
                    onDropAt: (p, commit) => grid.place(tile.moduleId, p, commit)
                    onDragCanceled: grid.dropTarget = ""
                }
            }
            onClicked: if (!grid.editing) grid.activated(module)
        }
    }
}
