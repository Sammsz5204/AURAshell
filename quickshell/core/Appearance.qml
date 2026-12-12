pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: prefs
    property var data: ({})
    readonly property string path: Quickshell.stateDir + "/appearance.json"
    readonly property string base: Colors.accent.toString() + "/" + Colors.bg.toString()
    readonly property color seed: data.seed && data.base === base ? data.seed : Colors.accent
    readonly property int contrast: data.contrast ?? 0
    readonly property int clockStyle: data.clockStyle ?? 0
    readonly property int clockSize: data.clockSize ?? 1
    readonly property int duration: data.duration ?? 260
    // Only palette triples are retained. Wallpaper pixels belong to the visible preview.
    readonly property var palettes: new Map()
    function remember(key, colors) {
        if (palettes.size >= 12 && !palettes.has(key))
            palettes.delete(palettes.keys().next().value);
        palettes.set(key, colors);
    }
    property var nextRequest:null
    property bool waitingForCover: false
    readonly property bool saving: writer.running || waitingForCover
    property string savingMonitor: ""
    signal finished(string monitor, bool success, string message)
    signal transition(string monitor, string oldImage, int duration)
    signal transitionFinished
    function url(path) {
        return path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : "";
    }
    function save(draft, monitor, previous) {
        if (saving) {
            nextRequest={draft:Object.assign({},draft),monitor,previous}
            return
        }
        savingMonitor = monitor;
        writer.command = ["python3", Quickshell.shellPath("appearance.py"), "save", path, monitor, JSON.stringify(draft)];
        if (draft.changeWall && previous && draft.duration) {
            waitingForCover = true;
            deadline.restart();
            transition(monitor, previous, draft.duration);
        } else
            writer.running = true;
    }
    function coverReady() {
        if (!waitingForCover)
            return;
        deadline.stop();
        writer.running = true;
        waitingForCover = false;
    }
    Timer {
        id: deadline
        interval: 250
        onTriggered: prefs.coverReady()
    }
    FileView {
        // Resolve the cached palette before Theme binds its first animated seed.
        blockLoading: true
        Component.onCompleted: text()
        id: file
        path: prefs.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                prefs.data = JSON.parse(text());
            } catch (error) {
                console.warn("AURA appearance:", error.message);
            }
        }
    }
    Process {
        id: writer
        onExited: if(prefs.nextRequest) Qt.callLater(()=>{
            const latest=prefs.nextRequest
            if(!latest)return
            prefs.nextRequest=null
            const previous=prefs.data.walls?.[latest.monitor] || latest.previous
            latest.draft.changeWall=latest.draft.wall!==previous
            prefs.save(latest.draft,latest.monitor,previous)
        })
        stdout: StdioCollector {
            onStreamFinished: {
                const result = JSON.parse(text || "{}");
                if (result.state)
                    prefs.data = result.state;
                prefs.transitionFinished();
                prefs.finished(prefs.savingMonitor, !!result.ok, result.error || (result.ok ? "Aparência aplicada" : "Falha ao aplicar"));
            }
        }
    }
}
