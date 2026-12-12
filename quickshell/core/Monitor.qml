pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    readonly property var stored: DesktopPrefs.values.monitor
    readonly property var prefs: Object.assign({
        width: 935,
        height: 618,
        x: -1,
        y: -1,
        rate: 1000,
        window: 60,
        rail: false,
        tree: 0,
        sort: "cpu",
        reverse: true,
        columns: ["pid", "cpu", "memory", "threads"],
        widths: {},
        labels: {},
        hidden: [],
        opacity: 100,
        alert: "",
        threshold: 85,
        duration: 30,
        recordRate: 1000,
        keys: ["cpu", "memory", "gpu", "auraCpu", "auraRam"]
    }, parse(stored.config, {}))
    readonly property var pages: ["overview", "cpu", "memory", "gpu", "storage", "network", "processes", "sensors", "system", "bench", "studio", "settings"]
    property bool opened: false
    property bool pinned: false
    property bool expanded: false
    property string output: ""
    property string page: "overview"
    property string target: ""
    property string filter: ""
    property string launchSort: ""
    property bool recording: false
    property var sessions: []
    property double highSince: 0
    property double lastNotice: 0
    function parse(text, fallback) {
        try {
            return JSON.parse(text);
        } catch (e) {
            return fallback;
        }
    }
    function save(fields) {
        DesktopPrefs.set("monitor", "config", JSON.stringify(Object.assign({}, prefs, fields)));
    }
    function set(key, value) {
        save({
            [key]: value
        });
    }
    function go(name, key = "") {
        if (!pages.includes(name))
            return;
        target = key;
        filter = "";
        launchSort = "";
        page = name;
    }
    function open(name = "overview", key = "", sort = "", screen = "") {
        if (Notices.locked || !pages.includes(name))
            return;
        const destination = Composition.route("monitor",screen || Utilities.currentScreen());
        if (!pinned) Composition.navigate(destination,"monitor")
        if (!pinned) Composition.dismissOn(destination,"monitor")
        go(name, key);
        launchSort = sort;
        output = destination;
        opened = true;
    }
    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (root.output && !Quickshell.screens.some(s => s.name === root.output)) {
                root.close();
                root.output = "";
            }
        }
    }
    function close() {
        if (recording)
            Metrics.send({
                op: "stop"
            });
        opened = false;
        filter = "";
        target = "";
        pinned = false;
    }
    function alertLease() {
        const source = ({
                temp: "basic",
                gtemp: "gpu",
                pressure: "ram",
                diskFree: "basic",
                cpu: "basic"
            })[prefs.alert];
        Metrics.lease(root, source && !Notices.locked ? {
            [source]: 2000
        } : null);
    }
    readonly property string rule: JSON.stringify([prefs.alert, prefs.threshold, prefs.duration, Notices.locked])
    onRuleChanged: {
        highSince = 0;
        Qt.callLater(alertLease);
    }
    Component.onCompleted: alertLease()
    Connections {
        target: Notices
        function onLockedChanged() {
            if (Notices.locked)
                root.close();
        }
    }
    Connections {
        target: Utilities
        function onClosePanels() {
            if (root.opened && !root.pinned)
                root.close();
        }
    }
    Connections {
        target: Metrics
        function onPacket(v) {
            if ("recording" in v) {
                root.recording = v.recording;
                root.sessions = v.sessions;
                if (root.recording && !root.opened)
                    Metrics.send({
                        op: "stop"
                    });
            }
        }
        function onUpdated(s, cost) {
            const k = root.prefs.alert;
            if (!k || Notices.locked || !(k in s))
                return;
            const value = s[k], now = Date.now();
            if (value == null || !(k === "diskFree" ? value < root.prefs.threshold : value > root.prefs.threshold)) {
                root.highSince = 0;
                return;
            }
            if (!root.highSince)
                root.highSince = now;
            if (now - root.highSince >= root.prefs.duration * 1000 && now - root.lastNotice >= 300000) {
                root.lastNotice = now;
                const names = {
                    temp: "Temperatura da CPU",
                    gtemp: "Temperatura da GPU",
                    diskFree: "Espaço livre em /",
                    pressure: "Pressão de memória",
                    cpu: "CPU"
                };
                Quickshell.execDetached(["notify-send", "-a", "Aura Monitor", "--", "Aura Monitor", names[k] + " · " + value.toFixed(1) + (k === "diskFree" ? " MiB" : k.endsWith("temp") ? " °C" : "%")]);
            }
        }
    }
    IpcHandler {
        target: "monitor"
        function toggle(): void {
            if (root.opened)
                root.close();
            else
                root.open();
        }
        function open(page: string): void {
            root.open(page);
        }
        function close(): void {
            root.close();
        }
    }
}
