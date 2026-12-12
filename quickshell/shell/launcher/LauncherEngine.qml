import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core
import "../../core/LauncherRegistry.js" as Registry
import "Providers.js" as Providers

Scope {
    id: engine
    required property bool active
    required property string input
    required property string category
    readonly property var prefs: LauncherConfig.options
    readonly property bool fileSearch: Utilities.prefs.fileSearch
    readonly property var parsed: Registry.parse(input, LauncherConfig.providers, fileSearch)
    readonly property string searchOptions: JSON.stringify([prefs.hidden, prefs.home, prefs.grouped, prefs.recent,
        prefs.history, prefs.bonus, prefs.precision, prefs.queue, prefs.roots, prefs.exclude])
    onSearchOptionsChanged: if (ready && active) search()
    property string sourceId: ""
    property bool home: true
    property string needle: ""
    readonly property var apps: LauncherConfig.appIndex
    readonly property var pins: LauncherConfig.prefs.favorites
    readonly property var bookmarks: LauncherConfig.bookmarks
    readonly property var clips: reading ? ClipboardHistory.rows : []
    readonly property var recentEmoji: EmojiPickerState.recent
    readonly property var windows: active ? Hyprland.toplevels.values : []
    readonly property var workspaces: active ? Array.from(new Set([1, 2, 3, 4, 5, ...Hyprland.workspaces.values.map(w => w.id).filter(n => n > 0)])) : []
    readonly property var stats: {
        const m = new Map();
        if (prefs.history && prefs.recent)
            LauncherConfig.usage.forEach((v, i) => m.set(v.id, prefs.bonus * (.5 / (i + 1) + .5 * Math.min(1, Math.log2(v.count + 1) / 4))));
        return m;
    }
    property int generation: 0
    property var buckets: ({})
    property var pending: new Set()
    property var results: []
    property bool busy: false
    property bool reading: false
    property int musicToken: 0
    property string issue: ""
    property string thumb: ""
    property string thumbPath: ""
    property int thumbToken: 0
    property double startedAt: 0
    property int firstMs: -1
    property int doneMs: -1
    property string selectedId: ""
    property int index: -1
    readonly property var current: results[index] || null
    signal reveal(string path)
    function calculate() {
        return LauncherTools.calculate(needle, prefs.precision);
    }
    function application(name) {
        return name ? DesktopEntries.heuristicLookup(name) : null;
    }
    function choose(i) {
        index = results.length ? Math.max(0, Math.min(results.length - 1, i)) : -1;
        selectedId = results[index]?.id || "";
    }
    function enabled(p) {
        if (!p.enabled || parsed.error)
            return false;
        if (sourceId)
            return p.id === sourceId;
        if (home)
            return Registry.home.some(h => h[2] === p.id && !prefs.hidden.includes(h[0]));
        if (p.id === "files" && !fileSearch)
            return false;
        // A lone word cannot be arithmetic except for the named constants.
        if (p.id === "calc" && /^[a-z]+$/.test(needle) && needle !== "pi" && needle !== "e")
            return false;
        return p.universal && needle.length >= p.min;
    }
    property int processToken:0
    function cancelProcess(){
        if(processToken)Metrics.send({op:"cancel",token:processToken})
        processToken=0
    }
    Connections {
        target:Metrics
        function onFound(token,rows){
            if(token!==engine.processToken || !engine.active)return
            const p=LauncherConfig.get("process")
            const items=rows.map(x=>Providers.process(p,x,engine))
            if(["cpu","memory","memoria","ram"].includes(engine.needle)){
                const sort=engine.needle==="cpu"?"cpu":"memory"
                items.unshift(Providers.row(p,sort,sort==="cpu"?"Maior uso de CPU":"Maior uso de memória","Aura Monitor",[["inspect","Abrir processos"]],{sort},{score:120}))
            }
            engine.accept("process",items)
        }
    }
    function release() {
        cancelProcess()
        delay.stop();
        timeout.stop();
        thumbLater.stop();
        if (reading) {
            reading = false;
            ClipboardHistory.readers--;
        }
        if (musicToken)
            Music.releaseSearch(musicToken);
        musicToken = 0;
        if (worker.running)
            worker.running = false;
        pending.clear();
        outbox = [];
        busy = false;
    }
    Component.onDestruction: release()
    property bool ready: false
    Component.onCompleted: {
        ready = true;
        search();
    }
    onActiveChanged: if (ready)
        search()
    onParsedChanged: if (ready && active)
        search()
    onCategoryChanged: if (ready && active)
        search()
    onAppsChanged: if (ready && active && (!sourceId || sourceId === "apps"))
        Qt.callLater(search)
    onPinsChanged: if (ready && active)
        search()
    readonly property var games: GameLibrary
    Connections {
        target: GameLibrary
        enabled: engine.active && !!engine.buckets.games
        function onEntriesChanged() { Qt.callLater(engine.refreshGames) }
    }
    function refreshGames() {
        const p=LauncherConfig.get("games")
        if (!active || !buckets.games || !enabled(p)) return
        buckets.games=Providers.rank(p,Providers.local(p,engine),engine)
        publish()
    }
    function search() {
        cancelProcess()
        sourceId = parsed.id;
        needle = Registry.fold(parsed.q);
        home = !sourceId && !needle;
        ++generation;
        startedAt = Date.now();
        firstMs = -1;
        doneMs = -1;
        selectedId = "";
        buckets = {};
        issue = "";
        thumb = "";
        thumbPath = "";
        ++thumbToken;
        delay.stop();
        timeout.stop();
        thumbLater.stop();
        pending.clear();
        outbox = [];
        if (!active || Notices.locked) {
            release();
            results = [];
            index = -1;
            return;
        }
        if (workerReady && worker.running && workerPending.size) {
            worker.write('{"op":"cancel"}\n');
        }
        workerPending.clear();
        const sources = LauncherConfig.providers.filter(p => enabled(p));
        const wantClip = sources.some(p => p.id === "clipboard") && ClipboardHistory.watching;
        if (wantClip !== reading) {
            reading = wantClip;
            ClipboardHistory.readers += wantClip ? 1 : -1;
        }
        if (musicToken && !sources.some(p => p.id === "music")) {
            Music.releaseSearch(musicToken);
            musicToken = 0;
        }
        for (const p of sources) {
            if (p.id==="games") GameLibrary.ensure()
            if (p.id === "clipboard" && !reading) {
                if (sourceId)
                    issue = "Histórico desativado em Utilitários";
            } else if (p.async)
                pending.add(p.id);
            else
                buckets[p.id] = Providers.rank(p, Providers.local(p, engine), engine);
        }
        publish();
        if (pending.size) {
            delay.restart();
            timeout.restart();
        }
    }
    // Keep identities for ScriptModel when another provider publishes late.
    function sectionRow(row, section) {
        if ((row.section || "") === section)
            return row;
        return Object.assign({}, row, {
            section
        });
    }
    function publish() {
        let rows = [];
        if (home) {
            const taken = new Set();
            for (const id of LauncherConfig.sections) {
                if (prefs.hidden.includes(id))
                    continue;
                const h = Registry.home.find(v => v[0] === id);
                let batch = (buckets[h[2]] || []).filter(x => !taken.has(x.id));
                if (id === "pins")
                    batch = batch.filter(x => x.pin);
                if (id === "used")
                    batch = batch.filter(x => x.used > 0).sort((a, b) => b.used - a.used || a.ordinal - b.ordinal);
                if (id === "actions")
                    batch = batch.sort((a, b) => b.used - a.used || a.ordinal - b.ordinal);
                if (id === "files")
                    batch = batch.filter(x => x.data.source === "Recente");
                if (id === "music")
                    batch = batch.filter(x => x.data.recent && !x.data.kind);
                batch.slice(0, id === "all" ? 256 : id === "pins" ? 12 : 4).forEach((x, i) => {
                    rows.push(sectionRow(x, i === 0 ? h[1] : ""));
                    taken.add(x.id);
                });
            }
        } else {
            for (const p of LauncherConfig.providers) {
                const cap = sourceId && !needle && p.id === "apps" ? 256 : p.limit;
                const hits = (buckets[p.id] || []).slice(0, sourceId ? cap : Math.min(cap, 6));
                hits.forEach((x, i) => rows.push(sectionRow(x, prefs.grouped && !sourceId && i === 0 ? p.name : "")));
            }
            if (!prefs.grouped && !sourceId) {
                // Ties follow the configured provider order, even on Qt builds
                // whose Array.sort does not preserve a source's input order.
                rows.forEach((row, i) => row.position = i);
                rows.sort((a, b) => b.score - a.score || a.position - b.position);
            }
        }
        rows = rows.slice(0, 256);
        // Stable synchronous rows do not need to recreate their delegates as a
        // query narrows. Never retain private previews or a stale window target.
        const previous = selectedId;
        const reuse = new Map(results.map(r => [r.id, r]));
        const next = rows.map(r => {
            const old = reuse.get(r.id);
            if (old && ["apps", "commands", "settings", "bookmarks"].includes(r.provider) && old.section === r.section && old.pin === r.pin && old.title === r.title && old.subtitle === r.subtitle && old.data === r.data && old.actions[0][0] === r.actions[0][0]) {
                old.score = r.score;
                old.used = r.used;
                return old;
            }
            return r;
        });
        // Keep ScriptModel and the selected delegate untouched if an async
        // bucket added no visible matches. Never reuse file or process handles.
        if (next.length !== results.length || next.some((r,i) => r !== results[i]))
            results = next
        index = rows.length ? Math.max(0, rows.findIndex(x => x.id === previous)) : -1;
        if (rows.length && firstMs < 0)
            firstMs = Date.now() - startedAt;
        busy = pending.size > 0;
        if (!busy) {
            timeout.stop();
            if (doneMs < 0)
                doneMs = Date.now() - startedAt;
        }
    }
    function accept(id, rows, error = "") {
        if (!active || !pending.delete(id))
            return;
        if (error && sourceId === id)
            issue = error;
        buckets[id] = Providers.rank(LauncherConfig.get(id), rows, engine);
        publish();
    }
    Timer {
        id: delay
        // A deliberate prefix has a single target and no speculative fan-out.
        interval: Math.max(1, engine.sourceId && engine.prefs.debounce === LauncherConfig.defaults.debounce
                           ? 32 : engine.prefs.debounce)
        onTriggered: {
            for (const id of Array.from(engine.pending)) {
                const p = LauncherConfig.get(id);
                if(id==="process"){
                    engine.processToken=Metrics.find(engine.parsed.q,p.limit)
                    continue
                }
                if (id === "music") {
                    if (!Music.online)
                        engine.accept(id, [], "MPD indisponível");
                    else
                        engine.musicToken = Music.findTracks(engine.parsed.q, p.limit, engine.prefs.recent);
                } else if (id === "clipboard") {
                    if (!ClipboardHistory.loading)
                        engine.accept(id, Providers.local(p, engine));
                } else if (id === "emoji") {
                    engine.send({op: id, token: engine.generation, limit: p.limit,
                                 query: Providers.emojiQuery(engine), recent: engine.recentEmoji});
                } else {
                    const req = {
                        op: id,
                        token: engine.generation,
                        query: engine.parsed.q,
                        limit: p.limit
                    };
                    if (id === "files")
                        Object.assign(req, {
                            db: Quickshell.stateDir + "/files/activity.sqlite",
                            stars: Files.prefs.favorites,
                            hidden: Files.prefs.showHidden,
                            roots: engine.prefs.roots,
                            exclude: engine.prefs.exclude,
                            recent: engine.prefs.recent
                        });
                    engine.send(req);
                }
            }
        }
    }
    Timer {
        id: timeout
        interval: 8000
        onTriggered: {
            engine.pending.clear();
            if (engine.sourceId)
                engine.issue = "A fonte não respondeu";
            engine.publish();
        }
    }
    Connections {
        target: Music
        function onLauncherResults(data) {
            if (!engine.active || !engine.pending.has("music") || data.token !== engine.musicToken || delay.running)
                return;
            engine.accept("music", data.rows.map(v => Providers.music(LauncherConfig.get("music"), v, data.root, engine.prefs.queue)), data.error || "");
        }
        function onOnlineChanged() {
            if (!Music.online)
                engine.accept("music", [], "MPD indisponível");
        }
    }
    onClipsChanged: if (ready && reading && pending.has("clipboard"))
        accept("clipboard", Providers.local(LauncherConfig.get("clipboard"), engine))
    Connections {
        target: ClipboardHistory
        function onWatchingChanged() {
            if (engine.active)
                engine.search();
        }
    }
    onWindowsChanged: if (ready && active && buckets.windows)
        Qt.callLater(refreshWindows)
    function refreshWindows() {
        if (!active || !buckets.windows)
            return;
        const p = LauncherConfig.get("windows");
        buckets.windows = Providers.rank(p, Providers.local(p, engine), engine);
        publish();
    }
    property bool workerReady: false
    property var workerPending: new Map()
    property var outbox: []
    function send(req) {
        if (!active)
            return;
        workerPending.set(req.op, req.token);
        const line = JSON.stringify(req) + "\n";
        if (worker.running && workerReady)
            worker.write(line);
        else {
            outbox.push(line);
            if (!worker.running)
                worker.running = true;
        }
    }
    function previewFile(path) {
        if (path === thumbPath)
            return;
        thumb = "";
        thumbPath = path;
        ++thumbToken;
        thumbLater.stop();
        if (path && Files.prefs.thumbnails)
            thumbLater.restart();
    }
    Timer {
        id: thumbLater
        interval: 160
        onTriggered: engine.send({
            op: "thumb",
            token: engine.thumbToken,
            path: engine.thumbPath
        })
    }
    Process {
        id: worker
        command: ["python3", "-B", Quickshell.shellPath("shell/launcher/worker.py")]
        stdinEnabled: true
        onExited: {
            engine.workerReady = false;
            engine.workerPending.clear();
            if (engine.active && engine.outbox.length)
                worker.running = true;
            else if (engine.active)
                for (const id of ["files", "emoji"])
                    engine.accept(id, [], "Fonte indisponível");
        }
        onStarted: {
            engine.workerReady = true;
            for (const line of engine.outbox)
                write(line);
            engine.outbox = [];
        }
        stdout: SplitParser {
            onRead: line => {
                if (!engine.active)
                    return;
                let r;
                try {
                    r = JSON.parse(line);
                } catch (e) {
                    return;
                }
                if (engine.workerPending.get(r.op) === r.token)
                    engine.workerPending.delete(r.op);
                if (r.op === "thumb") {
                    if (r.token === engine.thumbToken)
                        engine.thumb = r.rows[0] || "";
                    return;
                }
                if (r.token !== engine.generation)
                    return;
                if (r.op === "entry") {
                    if (r.rows[0])
                        engine.reveal(r.rows[0]);
                    else
                        engine.issue = "Entrada não localizada";
                    return;
                }
                if (r.op === "emoji") {
                    const p = LauncherConfig.get("emoji");
                    engine.accept("emoji", Providers.emoji(p, engine, r.rows), r.error);
                }
                if(r.op==="files"){
                    const p=LauncherConfig.get("files");
                    engine.accept("files",r.rows.map(v=>Providers.file(p,v)),r.error);
                }
            }
        }
    }
}
