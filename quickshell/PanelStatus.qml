import QtQuick
import Quickshell
import Quickshell.Io

// Owned by the panel's loader. Closing the panel stops both subscriptions.
Scope {
    id: root
    required property bool watching
    property string gateway: ""
    property string device: ""
    property bool routeKnown: false
    property var notices: null
    property string uptime: "—"
    property bool routePending: false
    function refreshRoute() {
        if (!watching) return
        if (route.running)
            routePending = true;
        else
            route.running = true;
    }
    Process {
        id: route
        command: ["ip", "-j", "route", "show", "table", "all"]
        running: root.watching
        stdout: StdioCollector {
            onStreamFinished: {
                const routes = JSON.parse(text || "[]");
                const current = routes.filter(r => r.dst === "default" && r.dev && !r.flags?.includes("linkdown")).sort((a, b) => (a.metric ?? 0) - (b.metric ?? 0))[0];
                root.device = current?.dev ?? "";
                root.gateway = current?.gateway ?? "";
                root.routeKnown = true;
            }
        }
        onExited: if (root.routePending) {
            root.routePending = false;
            Qt.callLater(root.refreshRoute);
        }
    }
    Process {
        running: root.watching
        command: ["ip", "monitor", "route", "link"]
        stdout: SplitParser {
            onRead: mergeEvents.restart()
        }
    }
    Timer {
        id: mergeEvents
        interval: 90
        onTriggered: root.refreshRoute()
    }
    Process {
        id: subscription
        running: root.watching
        command: ["swaync-client", "--subscribe", "--skip-wait"]
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("{"))
                    root.notices = JSON.parse(line);
            }
        }
        onExited: root.notices = null
    }
    function toggleDnd() {
        if (notices !== null)
            dnd.running = true;
    }
    Process {
        id: dnd
        command: ["swaync-client", "--toggle-dnd"]
    }
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        onDateChanged: boot.reload()
    }
    FileView {
        id: boot
        path: "/proc/uptime"
        onLoaded: {
            const minutes = Math.floor(parseFloat(text()) / 60);
            root.uptime = minutes < 60 ? minutes + " min" : Math.floor(minutes / 60) + " h " + (minutes % 60) + " min";
        }
    }
}
