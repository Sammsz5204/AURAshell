import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.shell.bar

PanelWindow {
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aura-startup"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}
    // Use the window clear color instead of repainting a screen-sized quad.
    surfaceFormat.opaque: false
    color: Qt.alpha(indicator.backdrop, 1 - Startup.progress)
    StartupSplash {
        id: indicator
        color: "transparent"
        anchors.fill: parent
        settings: Startup.settings
        progress: Startup.progress
    }
}
