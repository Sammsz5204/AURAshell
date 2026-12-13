import QtQuick
import Quickshell

// Inset the caps. A QRegion is integer-valued and does not inherit QQuick clipping.
Region {
    id: hit
    required property var host
    required property Item target
    property int cap: 0
    readonly property int r: Math.ceil(Math.min(cap, target.width / 2, target.height / 2))
    property bool active: true
    readonly property bool live: active && target.visible && target.enabled && target.width > 1 && target.height > 1
    x: Math.ceil(target.x) + r
    y: Math.ceil(target.y)
    width: live ? Math.max(0, Math.floor(target.width) - 2 * r) : 0
    height: live ? Math.floor(target.height) : 0
    Region {
        x: Math.ceil(hit.target.x)
        y: hit.y + hit.r
        width: hit.live ? Math.floor(hit.target.width) : 0
        height: Math.max(0, hit.height - 2 * hit.r)
    }
    Region {
        x: Math.ceil(hit.target.x) + Math.ceil(hit.r * .3)
        y: hit.y + Math.ceil(hit.r * .3)
        width: hit.live ? Math.max(0, Math.floor(hit.target.width) - 2 * Math.ceil(hit.r * .3)) : 0
        height: Math.max(0, hit.height - 2 * Math.ceil(hit.r * .3))
    }
    Component.onCompleted: if (host)
        host.regions.push(hit)
}
