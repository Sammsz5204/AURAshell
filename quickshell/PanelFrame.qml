import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: panel
    required property var barWindow
    required property Component content
    property bool alignRight: false
    property bool requestedVisible: false
    property int panelWidth: 440
    property int panelHeight: 520
    readonly property bool mounted: requestedVisible || fade.running || body.opacity > 0

    // Reuse delegates during a rapid reversal. The window unmaps as soon as the fade finishes.
    property bool retainContent: false
    onRequestedVisibleChanged: {
        if (requestedVisible) {
            releaseContent.stop()
            retainContent = true
        } else releaseContent.restart()
    }
    Timer {
        id: releaseContent
        interval: Motion.contentReleaseMs
        onTriggered: panel.retainContent = false
    }

    screen: barWindow.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    anchors.left: !alignRight
    anchors.right: alignRight
    margins.top: barWindow.height + barWindow.margins.top + 6
    margins.left: barWindow.margins.left
    margins.right: barWindow.margins.right
    implicitWidth: Math.min(panelWidth, screen.width - margins.left - margins.right)
    implicitHeight: Math.min(panelHeight, screen.height - margins.top - 12)
    visible: mounted
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: requestedVisible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        windows: [panel, panel.barWindow]
        active: panel.requestedVisible
        onCleared: panel.requestedVisible = false
    }

    Rectangle {
        id: body
        anchors.fill: parent
        radius: Theme.desktopCorner
        color: Theme.low
        enabled: panel.requestedVisible
        opacity: panel.requestedVisible ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                id: fade
                duration: Motion.allowed("panels") ? Motion.effectsFast : 0
                easing.type: Motion.effectsEasing
            }
        }
        // Scale and translation share one interruptible spatial progress value.
        property real reveal: panel.requestedVisible ? 1 : 0
        Behavior on reveal {
            enabled: Motion.allowed("panels") && panel.mounted
            PanelSpring { profile: Motion.spatialDefault; epsilon:.002 }
        }
        transformOrigin: panel.alignRight ? Item.TopRight : Item.TopLeft
        scale: Motion.panelRestScale + (1-Motion.panelRestScale)*reveal
        transform: Translate { y: (body.reveal-1)*Motion.panelTravel }
        Loader {
            id: loader
            anchors.fill: parent
            active: panel.mounted || panel.retainContent
            sourceComponent: panel.content
            focus: true
            Keys.onEscapePressed: panel.requestedVisible = false
        }
    }
}
