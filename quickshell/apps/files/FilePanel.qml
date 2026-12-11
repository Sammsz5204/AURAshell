pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelFrame {
    id: panel
    readonly property var prefs: Files.prefs
    readonly property int topEdge: barWindow.height + barWindow.margins.top + 6
    readonly property int availableW: Math.max(1, screen.width - 20)
    readonly property int availableH: Math.max(1, screen.height - topEdge - 10)
    readonly property bool large: Files.expanded
    property bool dragging: false
    property int dx: 0
    property int dy: 0
    property int dw: 0
    property int dh: 0
    function clampW(w) {
        return Math.min(availableW, Math.max(prefs.minW, Math.min(w, prefs.maxW)));
    }
    function clampH(h) {
        return Math.min(availableH, Math.max(prefs.minH, Math.min(h, prefs.maxH)));
    }
    panelWidth: large ? availableW : clampW(dragging ? dw : prefs.panelW)
    panelHeight: large ? availableH : clampH(dragging ? dh : prefs.panelH)
    margins.left: large ? 10 : Math.round(Math.min(screen.width - panelWidth - 10, Math.max(10, dragging ? dx : prefs.panelX < 0 ? (screen.width - panelWidth) / 2 : prefs.panelX)))
    margins.right: 0
    margins.top: large ? topEdge : Math.round(Math.min(screen.height - panelHeight - 10, Math.max(topEdge, dragging ? dy : prefs.panelY < 0 ? topEdge + Math.max(0, (availableH - panelHeight) * .32) : prefs.panelY)))
    implicitWidth: panelWidth
    implicitHeight: panelHeight
    // Retain a single compositor grab through a reversal of the exit fade.
    holdGrab: mounted
    pinned: Files.pinned
    // After unpinning, let the compositor apply exclusive focus before grabbing.
    grabReady: !regrab.running
    onPinnedChanged: if (!pinned && requestedVisible) regrab.restart()
    Timer {
        id: regrab
        interval: 65
    }
    motionScale: prefs.animation / 100
    panelColor: Qt.alpha(prefs.dynamic ? Theme.mix(Theme.low, Theme.primaryContainer, .25) : Theme.low, 1 - prefs.transparency / 100)
    WlrLayershell.namespace: "aura-files"
    Connections {
        target: Files
        function onDisplay(name) {
            const show = name === panel.screen.name;
            panel.requestedVisible = show;
        }
    }
    Connections {
        target: Utilities
        function onClosePanels() {
            if (panel.requestedVisible && !Files.pinned)
                Files.close();
        }
    }
    onRequestedVisibleChanged: if (!requestedVisible && Files.opened && Files.output === screen.name)
        Files.close()
    content: FileDesk {
        frame: panel
    }
}
