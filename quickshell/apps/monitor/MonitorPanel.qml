pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelFrame {
    surfaceKey:"monitor"
    id: panel
    readonly property var prefs: Monitor.prefs
    readonly property int topEdge: barWindow.height + barWindow.margins.top + 6
    readonly property int availableW: Math.max(1, (screen?.width || 1) - 20)
    readonly property int availableH: Math.max(1, (screen?.height || 1) - topEdge - 10)
    readonly property bool large: Monitor.expanded
    property bool dragging: false
    property int dx: 0
    property int dy: 0
    property int dw: 0
    property int dh: 0
    function clampW(w) {
        return Math.min(availableW, Math.max(536, Math.min(w, 1660)));
    }
    function clampH(h) {
        return Math.min(availableH, Math.max(408, Math.min(h, 1280)));
    }
    panelWidth: large ? availableW : clampW(dragging ? dw : prefs.width)
    panelHeight: large ? availableH : clampH(dragging ? dh : prefs.height)
    homeX: large ? 10 : Math.round(Math.min((screen?.width || 1) - panelWidth - 10, Math.max(10, dragging ? dx : prefs.x < 0 ? ((screen?.width || 1) - panelWidth) / 2 : prefs.x)))
    homeY: large ? topEdge : Math.round(Math.min((screen?.height || 1) - panelHeight - 10, Math.max(topEdge, dragging ? dy : prefs.y < 0 ? topEdge + Math.max(0, (availableH - panelHeight) * .32) : prefs.y)))
    // Retain a single compositor grab through a reversal of the exit fade.
    holdGrab: mounted
    pinned: Monitor.pinned
    // After unpinning, let the compositor apply exclusive focus before grabbing.
    grabReady: !regrab.running
    onPinnedChanged: if (!pinned && requestedVisible)
        regrab.restart()
    Timer {
        id: regrab
        interval: 65
    }
    panelColor: Qt.alpha(Theme.mix(Theme.low, Theme.primaryContainer, .23), prefs.opacity / 100)
    layerName: "aura-monitor"
    Component.onCompleted: requestedVisible = Monitor.opened
    Connections {
        target: Monitor
        function onOpenedChanged() {
            panel.requestedVisible = Monitor.opened;
        }
    }
    onRequestedVisibleChanged: if (!requestedVisible && Monitor.opened && Monitor.output === screen?.name)
        Monitor.close()
    onMountedChanged: if (!mounted)
        Qt.callLater(release)
    function release() {
        if (!mounted && !Monitor.opened && Monitor.output === screen?.name)
            Monitor.output = "";
    }
    content: MonitorDesk {
        frame: panel
    }
}
