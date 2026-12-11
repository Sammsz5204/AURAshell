pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// One kernel route subscription while at least one surface needs connectivity.
Scope {
    id: root
    property int consumers: 0
    readonly property bool watching: consumers > 0
    property string gateway: ""
    property string device: ""
    property bool routeKnown: false
    onWatchingChanged: {
        if (watching) refreshRoute();
        else { mergeEvents.stop(); routePending = false; routeKnown = false; }
    }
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
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.watching) return;
                let routes;
                try { routes = JSON.parse(text || "[]"); }
                catch (error) { root.routeKnown = false; return; }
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
}
