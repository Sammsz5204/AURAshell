pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.design
import "../../core/Geometry.js" as G

Scope {
    id: edge
    required property var host
    required property int index
    readonly property bool vertical: index % 2 === 1
    readonly property var spec: host.profile.frame[index]
    readonly property int thickness: host.layout.frames[index]
    readonly property int zone: host.layout.reserved[index]
    // The horizontal bands own all four inset corners. Advance both axes
    // only over flush, square, painted lanes touching the actual band.
    function extensionAt(side) {
        if (host.profile.frame[side].mode !== "integrated") return 0
        const boundary = host.layout.frames[side]
        const lane = host.layout.lanes.find(l => l.e === side && l.inset === boundary)
        if (!lane || lane.b.kind !== "integrated" || lane.b.margin || lane.b.length || lane.b.max) return 0
        const look = Object.assign({},host.profile.look,lane.b)
        if (look.radius || look.tl || look.tr || look.bl || look.br || !Composition.color(look.tone,look.alpha).a) return 0
        return lane.b.size
    }
    function paintedSide(side) {
        const spec = host.profile.frame[side]
        return host.layout.frames[side] && Composition.color(spec.tone,spec.alpha).a > 0
    }
    readonly property int extension: vertical ? 0 : extensionAt(index)
    function automatic(c) {
        return G.matches(c, host.output, host.ws) && (c.visibility === "auto" || c.groups?.some(automatic) || c.modules?.some(automatic));
    }
    readonly property bool handle: !host.full && ((spec.mode !== "off" && automatic(spec)) || host.profile.bars.some(b => b.edge === index && automatic(b)))
    // Reservation has no input or pixels. A single fixed zone per edge, independent of animation.
    Loader {
        active: edge.zone > 0 && !edge.host.directZone
        sourceComponent: PanelWindow {
            screen: edge.host.screen
            anchors.top: edge.index === 0
            anchors.bottom: edge.index === 2
            anchors.left: edge.index === 3
            anchors.right: edge.index === 1
            implicitWidth: 1
            implicitHeight: 1
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: edge.zone
            mask: Region {}
            color: "transparent"
            WlrLayershell.namespace: "aura-reserve"
        }
    }
    Loader {
        active: edge.handle && !Notices.locked
        sourceComponent: PanelWindow {
            screen: edge.host.screen
            anchors.top: edge.index === 0
            anchors.bottom: edge.index === 2
            anchors.left: edge.index === 3
            anchors.right: edge.index === 1
            implicitWidth: edge.vertical ? 3 : 68
            implicitHeight: edge.vertical ? 68 : 3
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "aura-handle"
            color: Theme.primary
            HoverHandler {
                onHoveredChanged: if (hovered)
                    edge.host.wake()
            }
        }
    }
    Loader {
        active: edge.thickness > 0 && !Notices.locked
        sourceComponent: PanelWindow {
            id: band
            contentItem.opacity: Startup.barOpacity
            screen: edge.host.screen
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "aura-frame"
            mask: Region {}
            anchors.top: edge.index === 0 || edge.vertical
            anchors.bottom: edge.index === 2 || edge.vertical
            anchors.left: edge.index === 3 || !edge.vertical
            anchors.right: edge.index === 1 || !edge.vertical
            readonly property bool bottom: edge.index === 2
            readonly property var sides: edge.host.layout.frames
            readonly property int leftSize: !edge.vertical && edge.paintedSide(3) ? (bottom ? edge.spec.bl : edge.spec.tl) ?? edge.spec.radius : 0
            readonly property int rightSize: !edge.vertical && edge.paintedSide(1) ? (bottom ? edge.spec.br : edge.spec.tr) ?? edge.spec.radius : 0
            implicitWidth: edge.vertical ? Math.max(1, edge.thickness) : 1
            implicitHeight: Math.max(1, edge.thickness + edge.extension + Math.max(leftSize, rightSize))
            margins.top: edge.vertical ? sides[0] : 0
            margins.bottom: edge.vertical ? sides[2] : 0
            Plate {
                id: painted
                width: parent.width
                height: edge.vertical ? parent.height : edge.thickness
                y: band.bottom ? parent.height - height : 0
                look: ({
                        tone: edge.spec.tone,
                        alpha: edge.spec.alpha,
                        line: edge.spec.line,
                        stroke: edge.spec.stroke
                    })
                rounding: 0
            }
            Fillet {
                width: band.leftSize
                height: width
                x: band.sides[3] + edge.extensionAt(3)
                y: band.bottom ? painted.y - height - edge.extension : edge.thickness + edge.extension
                ink: painted.color
                flipX: true
                flipY: band.bottom
            }
            Fillet {
                width: band.rightSize
                height: width
                x: parent.width - band.sides[1] - edge.extensionAt(1) - width
                y: band.bottom ? painted.y - height - edge.extension : edge.thickness + edge.extension
                ink: painted.color
                flipY: band.bottom
            }
        }
    }
}
