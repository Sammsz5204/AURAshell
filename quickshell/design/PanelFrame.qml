import qs.core
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

FluidWindow {
    id: panel
    required property var barWindow
    required property Component content
    interactive: true
    onAllowedChanged: if (config.style === "off" && requestedVisible)
        requestedVisible = false
    // Reuse delegates during a rapid reversal. The window unmaps as soon as the fade finishes.
    property bool retainContent: false
    onRequestedVisibleChanged: {
        if (requestedVisible) {
            releaseContent.stop();
            retainContent = true;
        } else
            releaseContent.restart();
    }
    Timer {
        id: releaseContent
        interval: Motion.contentReleaseMs
        onTriggered: panel.retainContent = false
    }

    screen: barWindow.screen
    Loader {
        parent: panel.viewport
        enabled: panel.showingSurface
        anchors.fill: parent
        active: panel.mounted || panel.retainContent
        sourceComponent: panel.content
        focus: panel.showingSurface
        Keys.onEscapePressed: panel.requestedVisible = false
    }
}
