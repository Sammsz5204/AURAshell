import QtQuick
import QtQuick.Window
import Quickshell

Region {
    id: hit
    required property var host
    required property Item target
    // The Wayland input region lives in window coordinates. Ancestor movement
    // and scaling change it even when the control's local rectangle is stationary.
    readonly property rect bounds: {
        if (!host || !target.visible || !target.enabled || !target.Window.window)
            return Qt.rect(0,0,0,0)
        for (let node=target; node; node=node.parent) {
            if(!Number.isFinite(node.x+node.y+node.scale+node.rotation+node.width+node.height))
                return Qt.rect(0,0,0,0)
        }
        return target.mapToItem(target.Window.window.contentItem,Qt.rect(0,0,target.width,target.height))
    }
    x:Math.round(bounds.x)
    y:Math.round(bounds.y)
    width:Math.round(bounds.width)
    height:Math.round(bounds.height)
    Component.onCompleted:if(host)host.regions.push(hit)
}
