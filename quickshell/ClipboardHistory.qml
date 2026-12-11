pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: history
    property var rows: []
    property string error: ""
    property bool dirty: false
    readonly property string directory: Quickshell.stateDir + "/clipboard"
    readonly property var prefs: DesktopPrefs.values.utilities
    readonly property bool watching: prefs.history && !Notices.locked
    function command(action, args) {
        return ["python3", "-B", Utilities.path("history"), action, directory, ...args];
    }
    function refresh() {
        if (Utilities.page !== "clipboard" || Notices.locked)
            return;
        if (read.running) {
            dirty = true;
            return;
        }
        read.command = command("list", [String(prefs.retention)]);
        read.running = true;
    }
    function act(action, key) {
        if (change.running || Notices.locked)
            return;
        change.command = command(action, [key]);
        change.running = true;
    }
    Process {
        id: watch
        stdout: SplitParser {
            onRead: line => history.refresh()
        }
        onExited: if (history.restartPending)
            Qt.callLater(history.sync)
    }
    property bool restartPending: false
    readonly property string watchKey: JSON.stringify([watching, prefs.retention, prefs.exclusions])
    function sync() {
        if (watch.running) {
            restartPending = true;
            watch.running = false;
            return;
        }
        restartPending = false;
        if (watching) {
            watch.command = command("watch", [String(prefs.retention), prefs.exclusions]);
            watch.running = true;
        } else
            rows = [];
    }
    onWatchKeyChanged: Qt.callLater(sync)
    Component.onCompleted: Qt.callLater(sync)
    Process {
        id: read
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text);
                    if (!Notices.locked && Utilities.page === "clipboard")
                        history.rows = Array.isArray(r) ? r : [];
                    if (r.error)
                        history.error = r.error;
                } catch (e) {
                    history.error = e.message;
                }
            }
        }
        onExited: if (history.dirty) {
            history.dirty = false;
            Qt.callLater(history.refresh);
        }
    }
    Process {
        id: change
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text);
                    if (r.error)
                        history.error = r.error;
                    else if (r.copied)
                        Utilities.feedback("Copiado");
                } catch (e) {
                    history.error = e.message;
                }
            }
        }
        onExited: Qt.callLater(history.refresh)
    }
    Connections {
        target: Utilities
        function onPageChanged() {
            if (Utilities.page === "clipboard")
                history.refresh();
            else
                history.rows = [];
        }
    }
}
