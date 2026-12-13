pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: music
    readonly property var prefs: DesktopPrefs.values.music
    property bool opened: false
    property bool mini: false
    property bool displaying: false
    property bool ready: false
    property bool online: false
    property bool indexing: false
    property var now: ({})
    property double stamp: 0
    property string cover: ""
    property string rootFolder: ""
    property var folders: []
    property int count: 0
    property var lists: []
    property var favorites: []
    property var home: []
    property var queue: []
    property int queueReaders: 0
    onQueueReadersChanged: {
        if (queueReaders === 1) send("queue")
        if (!queueReaders && !opened) queue = []
    }
    property var lyrics: []
    property string lyricsSource: ""
    property int lyricsToken: 0
    property string page: "home"
    property string searchTitle: ""
    property string message: ""
    property string drawer: ""
    property var covers: new Map()
    property var requested: new Set()
    property int serial: 0
    signal launcherResults(var data)
    property int launcherSequence: 0
    function findTracks(query,limit,recent) {
        const token=++launcherSequence
        send("launcher",{query,limit,token,recent,folders:prefs.folders})
        return token
    }
    function releaseSearch(token) {
        if (token) send("endLauncher",{token})
    }
    signal catalogChanged(string reason)
    signal result(var data)
    signal artwork(string uri, string url)
    property var group: null
    property string category: "track"
    signal searchKey(int direction)
    signal editList(string mode, var list, var paths)
    function navigate(section, detail = null) {
        group = detail;
        page = section;
    }
    function activate(item) {
        if (item.kind)
            navigate(item.kind === "playlist" ? "playlists" : "library", item);
        else
            playItem(item);
    }
    function retry() {
        if (!bridge.running)
            bridge.running = true;
        else
            send("retry");
    }
    readonly property bool motion: Motion.allowed("selections") && prefs.animation > 0 && !prefs.economy
    readonly property int transition: motion ? Math.round(Motion.effectsDefault * prefs.animation / 100) : 0
    readonly property bool play: !!now.playing
    readonly property bool presented: opened && displaying && !Notices.locked
    readonly property string uri: now.uri || ""
    readonly property real length: now.length || 0
    property real position: 0

    function set(key, value) {
        DesktopPrefs.set("music", key, value);
    }
    function open(section = "", small = false) {
        if (Notices.locked)
            return;
        Utilities.closePanels();
        if (section)
            navigate(section);
        mini = small;
        opened = true;
        raiseWindow();
    }
    signal raiseWindow
    function close() {
        displaying = false;
        opened = false;
        drawer = "";
        home = [];
        if (!queueReaders) queue = [];
        lists = [];
        folders = [];
        lyrics = [];
        requested.clear();
        indexing = false;
    }
    function send(op, values = {}) {
        if (ready)
            bridge.write(JSON.stringify(Object.assign({
                op
            }, values)) + "\n");
    }
    function configure() {
        send("config", {
            history: prefs.history,
            folders: prefs.folders
        });
    }
    // UI-only changes should never send a library configuration request.
    readonly property string libraryKey: JSON.stringify([prefs.history, prefs.folders])
    onLibraryKeyChanged: configure()
    property bool catalogRequested: false
    function requestCatalog() {
        if (!opened || mini || !ready || catalogRequested)
            return;
        catalogRequested = true;
        send("open", {folders: prefs.folders});
    }
    onOpenedChanged: {
        if (opened) {
            if (!bridge.running)
                bridge.running = true;
            requestCatalog();
        } else {
            catalogRequested = false;
            send("close");
        }
    }
    function inform(text) {
        message = text;
        clearMessage.restart();
    }
    Timer {
        id: clearMessage
        interval: 3400
        onTriggered: music.message = ""
    }
    function time(v) {
        const seconds = Math.floor(Math.max(0, v || 0));
        return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0");
    }
    function transport(op, values = {}) {
        MediaSession.selected = "mpd";
        send(op, values);
    }
    function playItem(item) {
        transport("play", {
            uris: [item.uri],
            resume: item.resume || 0
        });
        if (prefs.openPlayer)
            navigate("playing");
    }
    function seek(seconds) {
        if (now.qid)
            transport("seek", {
                id: now.qid,
                seconds: Math.min(length, Math.max(0, seconds))
            });
    }
    function favorite(path) {
        if (path)
            send("favorite", {
                uris: [path]
            });
    }
    function askCover(path, stamp) {
        if (!path || path.includes("://"))
            return "";
        if (path === uri && cover && stamp === now.stamp)
            return cover;
        const cached = covers.get(path);
        if (cached && cached.stamp === stamp)
            return cached.url;
        if (ready && !requested.has(path)) {
            requested.add(path);
            send("art", {
                uri: path
            });
        }
        return "";
    }
    function loadLyrics() {
        lyrics = [];
        lyricsSource = "";
        ++lyricsToken;
        if (!uri || !presented || page !== "playing" || drawer !== "lyrics" || mini)
            return;
        lyricsSource = "Buscando letra…";
        send("lyrics", {
            online: prefs.onlineLyrics,
            token: lyricsToken
        });
    }
    function refreshDrawer() {
        if (presented && !mini && page === "playing" && drawer === "queue")
            send("queue");
        loadLyrics();
    }
    onDrawerChanged: refreshDrawer()
    onPresentedChanged: refreshDrawer()
    onMiniChanged: {
        refreshDrawer();
        requestCatalog();
    }
    onPageChanged: {
        if (page === "home" && opened)
            send("home");
        refreshDrawer();
    }
    function tick() {
        position = Math.min(length, (now.elapsed || 0) + (play ? Math.max(0, Date.now() - stamp) / 1000 : 0));
    }
    Timer {
        interval: music.prefs.economy ? 750 : music.drawer === "lyrics" && music.page === "playing" ? 125 : 300
        repeat: true
        running: music.presented && music.play
        onTriggered: music.tick()
    }
    function receive(data) {
        switch (data.event) {
        case "launcher":
            launcherResults(data)
            break
        case "ready":
            ready = true;
            configure();
            requestCatalog();
            break;
        case "offline":
            online = false;
            now = {};
            cover = "";
            indexing = false;
            queue = [];
            position = 0;
            loadLyrics();
            break;
        case "state":
            {
                const first = !online;
                const changed = uri !== data.item.uri || now.qid !== data.item.qid;
                online = true;
                stamp = Date.now();
                now = data.item;
                tick();
                if (changed || first) {
                    cover = covers.get(uri)?.stamp === now.stamp ? covers.get(uri)?.url || "" : "";
                    loadLyrics();
                    if (catalogRequested && page === "home")
                        send("home");
                    if (play && !first && prefs.notifications && !Notices.locked)
                        Quickshell.execDetached(["notify-send", "-a", "Aura Music", "-t", "3200", "--", now.title || "Aura Music", now.artist || ""]);
                }
                break;
            }
        case "indexing":
            indexing = true;
            break;
        case "library":
            if (!catalogRequested)
                break;
            indexing = false;
            count = data.count;
            folders = data.folders;
            rootFolder = data.root;
            requested.clear();
            lists = data.lists;
            favorites = data.favorites;
            catalogChanged("library");
            if (page === "home")
                send("home");
            refreshDrawer();
            break;
        case "personal":
            lists = data.lists;
            favorites = data.favorites;
            catalogChanged(data.action);
            if (page === "home")
                send("home");
            if (data.action === "insert")
                inform("Adicionado à playlist");
            break;
        case "art":
            requested.delete(data.uri);
            if (data.cancelled) break;
            if (covers.size >= 384)
                covers.delete(covers.keys().next().value);
            covers.set(data.uri, {
                url: data.url,
                stamp: data.stamp
            });
            if (data.uri === uri)
                cover = data.url;
            artwork(data.uri, data.url);
            break;
        case "home":
            if (opened && page === "home")
                home = data.sections;
            break;
        case "results":
            result(data);
            break;
        case "queueChanged":
            if (queueReaders || presented && !mini && page === "playing" && drawer === "queue")
                send("queue");
            break;
        case "queue":
            if (opened || queueReaders)
                queue = data.offset ? queue.slice(0, data.offset).concat(data.rows) : data.rows;
            break;
        case "lyrics":
            if (data.uri === uri && data.token === lyricsToken) {
                lyrics = data.rows;
                lyricsSource = data.source;
            }
            break;
        case "error":
            indexing = false;
            inform(data.message);
            break;
        case "info":
            inform(data.message);
            break;
        }
    }
    Timer {
        id: recover
        interval: 2000
        onTriggered: if (!bridge.running) bridge.running = true
    }
    Process {
        id: bridge
        command: ["python3", "-B", Quickshell.shellPath("apps/music/backend/service.py"), Quickshell.stateDir + "/music", Quickshell.cacheDir + "/music"]
        stdinEnabled: true
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    music.receive(JSON.parse(line));
                } catch (e) {
                    console.warn("Aura Music", e.message);
                }
            }
        }
        onExited: {
            recover.interval = music.ready ? 2000 : Math.min(60000, recover.interval * 2);
            recover.restart();
            music.ready = false;
            music.catalogRequested = false;
            music.online = false;
            music.now = {};
            music.cover = "";
            music.requested.clear();
            if (music.opened)
                music.inform("Serviço de música interrompido");
        }
    }
    IpcHandler {
        target: "music"
        function open(): void {
            music.open();
        }
        function mini(): void {
            music.open("", true);
        }
        function settings(): void {
            music.open("settings");
        }
        function control(action: string): void {
            MediaSession.act(action);
        }
    }
}
