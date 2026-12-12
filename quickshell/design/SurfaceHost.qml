pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.core

// One native layer per navigation chain. Its namespace never changes while
// mapped. A pinned window and incidental overlays can have independent hosts.
PanelWindow {
    id: layer
    required property var provider
    required property string origin
    required property bool compact
    property alias slot: clipper.contentItem
    property alias plate: island
    property alias hits: hits
    readonly property var p: provider
    readonly property var pose: p?.pose
    readonly property var plan: p?.envelope || ({x:0,y:0,w:1,h:1})
    anchors.top: true
    anchors.left: true
    margins.left: Math.round(plan.x)
    margins.top: Math.round(plan.y)
    implicitWidth: Math.max(1,Math.ceil(plan.w))
    implicitHeight: Math.max(1,Math.ceil(plan.h))
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: !!p && !Notices.locked
    WlrLayershell.namespace: origin
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: !reoffer.running && p?.interactive && (p.showingSurface || p.holdGrab)
        ? (p.pinned ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive) : WlrKeyboardFocus.None
    mask: Region { id: hits }
    // A passive banner starts without keyboard focus. Wait for the first
    // compositor frame with exclusive focus before requesting its grab.
    property bool armed: false
    // A layer mapped without keyboard interactivity needs a compositor
    // round trip after switching to Exclusive (also true after unpinning).
    property bool passive: false
    Component.onCompleted: passive = !p?.interactive
    Timer {
        id: settleFocus
        interval: 75
        onTriggered: {
            layer.passive = false
            layer.armed = layer.wantsGrab
        }
    }
    readonly property bool wantsGrab: !!p?.interactive && !p.pinned && p.grabReady && (p.showingSurface || p.holdGrab || Composition.offered(p))
    // During a rapid remap the first swap can precede Wayland keyboard
    // enter. Grabbing in that gap can strand an enabled but inactive field.
    // Only retry an initial, exclusive launcher request, never a lost focus.
    property bool mappedFrame: false
    property bool triedFocus: false
    property bool receivedInputFocus: false
    readonly property bool awaitingEnter: origin === "qs-launcher" && p?.surfaceKey === "launcher"
        && wantsGrab && !receivedInputFocus && !passive && mappedFrame
    readonly property bool entered: !!surface.Window.window?.active
    onEnteredChanged: if (awaitingEnter && entered) armed = true
    Timer {
        interval: 140
        running: layer.awaitingEnter && !layer.entered && !layer.triedFocus
        onTriggered: {
            if (!layer.awaitingEnter || layer.entered || !layer.p?.showingSurface) return
            layer.triedFocus = true
            layer.armed = false
            reoffer.start()
        }
    }
    Timer {
        id: reoffer
        interval: 36
        // Even if the compositor refuses focus, restore click-out dismissal.
        onTriggered: if (layer.awaitingEnter) settleFocus.restart()
    }
    onWantsGrabChanged: {
        if (!wantsGrab) {
            reoffer.stop()
            mappedFrame = false
            receivedInputFocus = false
            triedFocus = false
            settleFocus.stop()
            armed = false
        } else if (passive) settleFocus.restart()
    }
    Connections {
        target: surface.Window.window
        enabled: layer.wantsGrab && !layer.passive && !layer.armed
        function onFrameSwapped() {
            if (!layer.wantsGrab || reoffer.running) return
            layer.mappedFrame = true
            if (!layer.awaitingEnter || layer.entered) layer.armed = true
        }
    }
    HyprlandFocusGrab {
        windows: [layer,...(layer.p?.host?.windows || [])]
        active: layer.armed && layer.wantsGrab
        onCleared: if (layer.wantsGrab && layer.p?.showingSurface && layer.armed)
            layer.p?.dismiss()
    }
    RoundHit {
        host: hits
        target: surface
        cap: layer.pose?.cap || 0
    }
    Item {
        id: surface
        x: layer.pose?.x || 0
        y: layer.pose?.y || 0
        width: layer.pose?.width || 0
        height: layer.pose?.height || 0
        opacity: layer.pose?.opacity ?? 0
        enabled: !!layer.pose?.enabled
        Item {
            id: island
            anchors.fill: parent
        }
        // Use the installed Qt shader only over the painted content bounds.
        // A rectangular Item.clip alone leaks at the four animated corners.
        ClippingRectangle {
            id: clipper
            anchors.fill: parent
            color: layer.p?.location.island ? "transparent" : layer.p?.ink ?? "transparent"
            topLeftRadius: layer.p?.caps[0] ?? 0
            topRightRadius: layer.p?.caps[1] ?? 0
            bottomRightRadius: layer.p?.caps[2] ?? 0
            bottomLeftRadius: layer.p?.caps[3] ?? 0
        }
        Loader {
            active: !!layer.p?.connected
            anchors.fill: parent
            sourceComponent: Item {
                Item {
                    width: layer.p?.sideways ? surface.height : surface.width
                    height: layer.p?.sideways ? surface.width : surface.height
                    anchors.centerIn: parent
                    rotation: (layer.p?.edge || 0) * 90
                    Fillet {
                        ink: clipper.color
                        width: Math.min(layer.p?.wing || 0,parent.height)
                        height: width
                        x: -width
                    }
                    Fillet {
                        ink: clipper.color
                        width: Math.min(layer.p?.wing || 0,parent.height)
                        height: width
                        x: parent.width
                        flipX: true
                    }
                }
            }
        }
    }
}
