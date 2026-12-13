pragma ComponentBehavior: Bound
import QtQuick
import qs.core
import qs.design
import "../../core/Geometry.js" as G

Item {
    id: island
    required property var stripWindow
    required property var group
    required property var slot
    readonly property bool vertical: !!stripWindow?.vertical
    readonly property var look: Object.assign({}, stripWindow?.look, group)
    readonly property int pad: look.padding ?? 6
    readonly property int gap: look.spacing ?? 6
    readonly property int cross: Math.min(stripWindow?.config.size || 40, group.size || 100)
    readonly property int natural: info.length ? G.extent(group, info.length + 2 * pad, stripWindow?.span || 0) : 0
    readonly property real scrollOffset: vertical ? scroll.contentY : scroll.contentX
    readonly property int along: (stripWindow?.inset || 0) + slot.start
    readonly property int normal: Math.floor(((stripWindow?.config.size || 40) - cross) / 2)
    readonly property color ink: skin.color
    readonly property int cap: Math.max(look.tl || 0, look.tr || 0, look.bl || 0, look.br || 0, look.radius ?? cross / 2)
    readonly property int contentStart: Math.max(pad, (slot.length-info.length)/2)
    readonly property var info: {
        let length = 0, names = [], centers = {}, motions = {};
        for (let i = 0; i < parts.count; i++) {
            const m = parts.itemAt(i);
            if (!m?.extent)
                continue;
            if (length)
                length += gap;
            names.push(m.spec.type);
            centers[m.spec.type] = length + m.extent / 2;
            motions[m.spec.type] = m.spec.motion || look.motion;
            length += m.extent;
        }
        return {
            length,
            names,
            centers,
            motions
        };
    }
    width: vertical ? cross : slot.length
    height: vertical ? slot.length : cross
    x: vertical ? normal : along
    y: vertical ? along : normal
    readonly property var destination: Composition.panels.find(p => p && p.visible && p.location.source?.owner === island)
    enabled: !destination && slot.length > 0
    Plate {
        id: skin
        anchors.fill: parent
        look: island.stripWindow?.separate ? island.look : island.group
        fallback: island.stripWindow?.separate ? "low" : "transparent"
        rounding: island.stripWindow?.separate ? island.cross / 2 : 0
        // Move this same QQuickItem to the overlay during an expansion. Its
        // QObject owner, module delegates and the space in the bar stay put.
        parent: island.destination?.islandSlot || island
        topLeftRadius: island.destination?.liveCorner ?? look.tl ?? radius
        topRightRadius: island.destination?.liveCorner ?? look.tr ?? radius
        bottomLeftRadius: island.destination?.liveCorner ?? look.bl ?? radius
        bottomRightRadius: island.destination?.liveCorner ?? look.br ?? radius
    }
    Flickable {
        id: scroll
        anchors.fill: parent
        visible: island.enabled
        contentWidth: island.vertical ? width : island.info.length + 2 * island.pad
        contentHeight: island.vertical ? island.info.length + 2 * island.pad : height
        interactive: contentWidth > width || contentHeight > height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        WheelHandler {
            enabled: scroll.interactive && !island.vertical
            target: null
            onWheel: e => scroll.contentX = Math.max(0, Math.min(scroll.contentWidth - scroll.width, scroll.contentX - e.angleDelta.y / 3))
        }
        Grid {
            columns: island.vertical ? 1 : 24
            x: island.vertical ? 0 : Math.max(island.pad, (scroll.width - width) / 2)
            y: island.vertical ? Math.max(island.pad, (scroll.height - height) / 2) : 0
            spacing: island.gap
            Repeater {
                id: parts
                model: island.group.modules.length
                BarModule {
                    required property int index
                    spec: island.group.modules[index] || {}
                    groupRef: island
                }
            }
        }
    }
}
