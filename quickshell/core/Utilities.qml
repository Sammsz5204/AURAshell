pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Scope {
    id: hub
    readonly property var prefs: DesktopPrefs.values.utilities
    property var shot: null
    property bool editing: false
    property string page: ""
    property string message: ""
    property string output: ""
    property string mode: "region"
    property int extraDelay: 0
    readonly property bool busy: worker.running || settle.running
    signal feedback(string caption)
    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (!hub.shot && !hub.page)
                return;
            if (Quickshell.screens.some(s => s.name === hub.output))
                return;
            if (Quickshell.screens.length)
                hub.output = Quickshell.screens[0].name;
            else {
                hub.page = "";
                hub.dismiss();
            }
        }
    }
    signal closePanels
    signal settingsRequested(int tab)
    property string section: "Capturas"
    property var colorSample: null
    property string lastRecording: ""
    property bool recording: false
    property double recordStart: 0
    readonly property bool recorderActive: rec.running || beginRecord.running
    property string recordMode: "monitor"
    function set(key, value) {
        DesktopPrefs.set("utilities", key, value);
    }
    function settings(tab = 10, sectionName = "Capturas") {
        if (Notices.locked)
            return;
        if (page!=="clipboard") page=""
        dismiss();
        output = currentScreen();
        section = sectionName;
        settingsRequested(tab);
    }
    function pickColor() {
        if (Notices.locked || busy)
            return;
        closePanels();
        page = "";
        dismiss();
        output = currentScreen();
        colorSettle.restart();
    }
    function copyText(s) {
        if (!Notices.locked && s)
            Quickshell.clipboardText = s;
    }
    function remember(list, hex) {
        const prior = prefs[list].filter(v => v !== hex);
        set(list, (list === "favoriteColors" && prior.length !== prefs[list].length ? prior : [hex, ...prior]).slice(0, 24));
    }
    function startRecord(kind, monitor) {
        if (Notices.locked || recorderActive)
            return;
        closePanels();
        dismiss();
        page = "";
        output = monitor || currentScreen();
        recordMode = kind;
        beginRecord.restart();
    }
    function stopRecord() {
        beginRecord.stop();
        if (rec.running)
            rec.signal(15);
    }
    function duration(ms) {
        const t = Math.max(0, Math.floor(ms / 1000));
        return Math.floor(t / 3600) ? Math.floor(t / 3600) + ":" + String(Math.floor(t / 60) % 60).padStart(2, "0") + ":" + String(t % 60).padStart(2, "0") : Math.floor(t / 60) + ":" + String(t % 60).padStart(2, "0");
    }
    Timer {
        id: colorSettle
        interval: Math.max(100, Motion.effectsFast + 50)
        onTriggered: hub.job("color", [])
    }
    Timer {
        id: beginRecord
        interval: Math.max(100, Motion.effectsFast + 50)
        onTriggered: {
            if (Notices.locked)
                return;
            rec.command = ["python3", "-B", hub.path("record"), hub.recordMode, hub.output, JSON.stringify(hub.prefs)];
            rec.running = true;
        }
    }
    Process {
        id: rec
        stdout: SplitParser {
            onRead: line => {
                try {
                    const r = JSON.parse(line);
                    if (r.recording) {
                        hub.recordStart = Date.now();
                        hub.recording = true;
                    }
                    if (r.error && !Notices.locked)
                        hub.message = r.error;
                    if (r.saved) {
                        hub.lastRecording = r.saved;
                        if (!Notices.locked || Notices.prefs.deferPrivate)
                            Notices.recordingSaved(r.saved);
                    }
                } catch (e) {
                    console.warn("AURA recording", e.message);
                }
            }
        }
        onExited: hub.recording = false
    }
    function path(script) {
        return Quickshell.shellPath("utilities/" + script + ".py");
    }
    function currentScreen() {
        return Hyprland.focusedMonitor?.name || Quickshell.screens[0]?.name || "";
    }
    function dismiss() {
        editing = false;
        if (shot?.path)
            Quickshell.execDetached(["python3", path("capture"), "clean", shot.path]);
        shot = null;
        message = "";
    }
    function capture(kind, monitor, delay = 0) {
        if (Notices.locked || busy || !["region", "window", "monitor", "desktop"].includes(kind))
            return;
        closePanels();
        page = "";
        dismiss();
        mode = kind;
        output = monitor || currentScreen();
        extraDelay = delay;
        settle.restart();
    }
    function job(script, args) {
        if (worker.running || Notices.locked)
            return;
        worker.command = ["python3", "-B", path(script), ...args];
        worker.running = true;
    }
    function again() {
        if (shot)
            job("capture", ["copy", shot.path]);
    }
    function save() {
        if (shot)
            job("capture", ["save", shot.path, JSON.stringify(prefs)]);
    }
    function open(name) {
        if (Notices.locked)
            return;
        if (name === "clipboard") {
            const target=Composition.route(name,currentScreen())
            if (Composition.profile(target).popups.clipboard.style==="off") return
            Composition.navigate(target,name)
            Composition.dismissOn(target,name)
        } else closePanels()
        dismiss();
        output = currentScreen();
        page = page === name ? "" : name;
    }
    function openFolder() {
        if (shot?.saved)
            Files.open(shot.saved,true);
    }
    Timer {
        id: settle
        interval: Math.max(80, Motion.effectsFast + 35)
        onTriggered: hub.job("capture", ["capture", hub.mode, hub.output, JSON.stringify(Object.assign({}, hub.prefs, {
                delay: hub.extraDelay
            }))])
    }
    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim() || Notices.locked)
                    return;
                try {
                    const r = JSON.parse(text);
                    if (r.cancelled)
                        return;
                    if (r.error) {
                        hub.message = r.error;
                        return;
                    }
                    if (r.hex) {
                        hub.colorSample = r;
                        hub.copyText(r.hex);
                        hub.remember("recentColors", r.hex);
                        hub.page = "color";
                        return;
                    }
                    if (r.path) {
                        hub.shot = r;
                        hub.message = r.warning || (r.copied ? "Copiado!" : "Captura pronta");
                    } else if (r.saved && hub.shot) {
                        hub.shot = Object.assign({}, hub.shot, r);
                        hub.message = "Captura salva";
                    } else if (r.copied && hub.shot) {
                        hub.shot = Object.assign({}, hub.shot, {
                            copied: true
                        });
                        hub.message = "Copiado!";
                    }
                } catch (e) {
                    hub.message = "Falha na captura";
                }
            }
        }
    }
    Connections {
        target: Notices
        function onLockedChanged() {
            if (Notices.locked) {
                colorSettle.stop();
                hub.stopRecord();
                settle.stop();
                worker.running = false;
                hub.page = "";
                hub.dismiss();
            }
        }
    }
    IpcHandler {
        target: "utilities"
        function region(): void {
            hub.capture("region", "");
        }
        function window(): void {
            hub.capture("window", "");
        }
        function desktop(): void {
            hub.capture("desktop", "");
        }
        function monitor(name: string): void {
            hub.capture("monitor", name);
        }
        function delayed(): void {
            hub.capture("region", "", hub.prefs.delay);
        }
        function clipboard(): void {
            hub.open("clipboard");
        }
        function color(): void {
            hub.pickColor();
        }
        function record(): void {
            hub.settings(10, "Gravação");
        }
        function stop(): void {
            hub.stopRecord();
        }
        function studio(): void {
            hub.settings(9);
        }
        function timers(): void {
            hub.settings(10, "Relógios");
        }
        function settings(): void {
            hub.settings();
        }
        function cancel(): void {
            hub.dismiss();
        }
        function statusRecording(): string {
            return JSON.stringify({
                active: hub.recorderActive,
                recording: hub.recording,
                file: hub.lastRecording
            });
        }
        function status(): string {
            return JSON.stringify({
                busy: hub.busy,
                preview: !!hub.shot,
                copied: hub.shot?.copied || false,
                message: hub.message
            });
        }
    }
}
