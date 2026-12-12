pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: files
    readonly property var prefs: DesktopPrefs.values.files
    property bool opened: false
    property bool ready: false
    property bool initialized: false
    property string output: ""
    property bool pinned: false
    property bool expanded: false
    property bool split: false
    property int active: 0
    readonly property var current: active === 1 ? second : first
    readonly property var other: active === 1 ? first : second
    property alias leftPane: first
    property alias rightPane: second
    FilePaneState {
        id: first
        hub: files
        slot: 0
    }
    FilePaneState {
        id: second
        hub: files
        slot: 1
    }
    property var places: []
    property var devices: []
    property string home: Quickshell.env("HOME")
    property bool audio: false
    property string message: ""
    property string busStatus: "Desativado"
    property var jobs: ({})
    property var lastJob: null
    property int undoCount: 0
    readonly property var tasks: Object.values(jobs)
    readonly property bool busy: tasks.length > 0
    readonly property var conflict: tasks.find(j => j.state === "conflict") || null
    readonly property string progressText: conflict ? "Escolha o destino" : tasks.length ? jobText(tasks[0]) : ""
    property var pending: null
    property var menu: null
    property var detail: null
    property int detailId: 0
    property bool playing: false
    property bool quick: false
    property var pictureCache: new Map()
    property var waiting: new Set()
    property var pendingPath: null
    property var dragPaths: []
    property int tabDrag: -1
    property var tabPane: null
    signal display(string name)
    signal focusView
    signal photo(string key, string url)
    readonly property var captions: ({
            "@home": "Início",
            "@trash": "Lixeira",
            "@recent": "Locais recentes"
        })
    readonly property var actions: ({
            copy: "Copiar",
            move: "Mover",
            rename: "Renomear",
            link: "Criar link",
            trash: "Mover à lixeira",
            purge: "Excluir para sempre",
            delete: "Excluir para sempre",
            restore: "Restaurar",
            duplicate: "Duplicar",
            mkdir: "Nova pasta",
            touch: "Novo arquivo",
            permissions: "Alterar permissões",
            undo: "Desfazer"
        })
    function name(p) {
        return captions[p] || p?.split("/").pop() || "/";
    }
    function bytes(n) {
        if (!n)
            return "0 B";
        const v = Math.min(4, Math.floor(Math.log(n) / Math.log(1024)));
        return (n / Math.pow(1024, v)).toFixed(v && n < 10 * Math.pow(1024, v) ? 1 : 0) + " " + ["B", "KB", "MB", "GB", "TB"][v];
    }
    function jobText(j) {
        if (!j)
            return "";
        return (actions[j.kind] || "") + (j.total ? " · " + Math.min(100, Math.floor(j.done * 100 / j.total)) + "%" : "") + (j.speed > 0 ? " · " + bytes(j.speed) + "/s" : "");
    }
    function set(k, v) {
        DesktopPrefs.set("files", k, v);
    }
    function toggleList(k, v) {
        const a = prefs[k];
        set(k, a.includes(v) ? a.filter(x => x !== v) : a.concat([v]));
    }
    function star(p) {
        toggleList("favorites", p);
        if (current.home)
            current.load();
    }
    function viewFor(path) {
        if (prefs.perFolder)
            try {
                return JSON.parse(prefs.views)[path] ?? prefs.defaultView;
            } catch (e) {}
        return prefs.defaultView;
    }
    function storeView(path, mode) {
        let views = {};
        try {
            views = JSON.parse(prefs.views);
        } catch (e) {}
        delete views[path];
        views[path] = mode;
        const keys = Object.keys(views);
        if (keys.length > 128)
            delete views[keys[0]];
        set("views", JSON.stringify(views));
    }
    function saveSoon() {
        if (initialized)
            save.restart();
    }
    function persist() {
        if (initialized)
            set("session", JSON.stringify({
                a: first.serialize(),
                b: second.serialize(),
                split,
                active
            }));
    }
    Timer {
        id: save
        interval: 250
        onTriggered: files.persist()
    }
    function initialize() {
        let data = {};
        if (prefs.restore)
            try {
                data = JSON.parse(prefs.session);
            } catch (e) {}
        first.restore(data?.a);
        second.restore(data?.b);
        split = !!data?.split;
        active = split && data.active === 1 ? 1 : 0;
        initialized = true;
    }
    function toggle(name = "") {
        if (opened && output === Composition.route("files",name || Utilities.currentScreen()))
            close();
        else
            open("", false, name);
    }
    function open(path = "", reveal = false, name = "") {
        if (Notices.locked)
            return;
        const target = Composition.route("files",name || Utilities.currentScreen());
        if (!pinned) Composition.navigate(target,"files")
        if (!initialized)
            initialize();
        if (!opened || output !== target) {
            if (!pinned) Composition.dismissOn(target,"files")
            output = target;
            opened = true;
            display(output);
            if (!worker.running)
                worker.running = true;
            if (ready)
                show();
        }
        if (path) resolve(path, reveal);
        focusView();
    }
    function look(path) {
        open(path, true);
        if (opened) pendingInspect = path;
    }
    function show() {
        send("show");
        first.load();
        if (split)
            second.load();
        if (pendingPath) {
            send("resolve", pendingPath);
            pendingPath = null;
        }
    }
    property int resolveToken: 0
    property int resolvingPane: -1
    // A sidebar click or tab change can happen before the worker even starts.
    // Invalidate both a queued location and an in-flight reply for that pane.
    function cancelLocation(slot) {
        if (slot !== resolvingPane) return;
        ++resolveToken;
        resolvingPane = -1;
        pendingPath = null;
        pendingInspect = "";
    }
    function resolve(path, reveal = false) {
        const request = {token: ++resolveToken, pane: active, path, reveal};
        resolvingPane = active;
        pendingInspect = "";
        pendingPath = ready ? null : request;
        if (ready) send("resolve", request);
    }
    function close() {
        if (!opened)
            return;
        opened = false;
        cancelLocation(resolvingPane);
        dragPaths = [];
        display("");
        dismiss();
        persist();
        first.release();
        second.release();
        send("hide");
        runningCheck.restart();
    }
    function dismiss() {
        menu = null;
        pending = null;
        quick = false;
        stopAudio();
        detail = null;
        ++detailId;
    }
    function info(text) {
        message = text;
        hint.restart();
    }
    Timer {
        id: hint
        interval: 3700
        onTriggered: files.message = ""
    }
    function send(op, args = {}) {
        if (ready)
            worker.write(JSON.stringify(Object.assign({
                op
            }, args)) + "\n");
    }
    function revisions(paths) {
        if (!paths.length)
            return {};
        const wanted = new Set(paths), result = {};
        for (const row of current.rows) {
            if (wanted.has(row.path))
                result[row.path] = row.revision;
            if (wanted.delete(row.path) && !wanted.size)
                break;
        }
        return result;
    }
    function job(kind, paths = [], dest = "", name = "", confirmed = false, stamps = null) {
        send("job", {
            data: {
                kind,
                paths,
                dest,
                name,
                revisions: stamps || revisions(paths),
                confirmed
            }
        });
    }
    function answer(action, every = false) {
        if (conflict)
            send("control", {
                id: conflict.id,
                action,
                every
            });
    }
    function transfer(paths, dest, move) {
        if (dest?.startsWith("/") && paths.length)
            job(move ? "move" : "copy", paths, dest);
    }
    // Multiple delegates can show the same file in split view.
    readonly property var consumers: new Map()
    function releaseThumbnail(key) {
        if (!key || !consumers.has(key)) return;
        const left = consumers.get(key) - 1;
        if (left) consumers.set(key, left);
        else {
            consumers.delete(key);
            if (waiting.delete(key)) send("cancelThumb", {key});
        }
    }
    function thumbnail(item) {
        if (!item || !prefs.thumbnails || item.dir || item.link || !(/^(image\/|video\/|application\/pdf)/.test(item.mime)))
            return "";
        const k = item.path + "#" + item.revision;
        consumers.set(k, 1 + (consumers.get(k) || 0));
        if (pictureCache.has(k))
            return pictureCache.get(k);
        if (ready && !waiting.has(k)) {
            waiting.add(k);
            send("thumb", {
                key: k,
                path: item.path
            });
        }
        return "";
    }
    function stopAudio() {
        if (playing)
            send("media", {
                path: ""
            });
        playing = false;
    }
    function inspect(path, full = true) {
        if (!path)
            return;
        stopAudio();
        detail = null;
        quick = full;
        send("detail", {
            path,
            seq: ++detailId
        });
    }
    function action(op, paths = null) {
        const pane = current, item = pane.chosen, list = paths || pane.paths, dest = pane.path;
        menu = null;
        switch (op) {
        case "open":
            pane.openItem();
            break;
        case "terminal":
            send("terminal", {
                path: dest
            });
            break;
        case "apps":
            if (item)
                send("apps", {
                    path: item.path
                });
            break;
        case "info":
            if (item)
                inspect(item.path);
            break;
        case "star":
            star(item?.path || dest);
            break;
        case "newTab":
            pane.add(item?.dir ? item.path : dest);
            break;
        case "copyPath":
        case "copyName":
            Utilities.copyText(list.map(p => op === "copyName" ? name(p) : p).join("\n"));
            info("Copiado");
            break;
        case "copy":
        case "cut":
            if (list.length)
                send("offer", {
                    paths: list,
                    cut: op === "cut"
                });
            break;
        case "paste":
            if (pane.local)
                send("paste", {
                    path: dest
                });
            break;
        case "pasteLink":
            if (list.length)
                job("link", list, dest);
            break;
        case "send":
        case "moveTo":
            transfer(list, other.path, op === "moveTo");
            break;
        case "undo":
            job("undo");
            break;
        case "duplicate":
            if (pane.local && list.length)
                job(op, list, dest);
            break;
        case "restore":
            if (pane.trash && list.length)
                job(op, list);
            break;
        case "trash":
            if (!prefs.confirmTrash && !pane.trash) {
                if (list.length)
                    job(op, list);
                break;
            }
        default:
            {
                let kind = pane.trash && ["empty", "trash", "delete"].includes(op) ? "purge" : op;
                if (["touch", "mkdir"].includes(kind) && !pane.local)
                    return;
                let targets = op === "empty" ? pane.rows.map(r => r.path) : list;
                if (!targets.length && !["mkdir", "touch"].includes(kind))
                    return;
                pending = {
                    kind,
                    paths: targets,
                    stamps: revisions(targets),
                    dest,
                    name: kind === "rename" ? item.name : kind === "permissions" ? item.octal : ""
                };
            }
        }
    }
    function receive(r) {
        const pane = r.pane === 1 ? second : first;
        switch (r.event) {
        case "ready":
            ready = true;
            send("bus", {
                enable: prefs.dbus
            });
            if (opened)
                show();
            break;
        case "places":
            home = r.home;
            places = r.rows;
            audio = r.audio;
            break;
        case "location":
            if (r.token !== resolveToken || r.pane !== resolvingPane) break;
            resolvingPane = -1;
            if (opened)
                pane.go(r.path, r.select);
            if (opened && pendingInspect) {
                inspect(pendingInspect);
                pendingInspect = "";
            }
            break;
        case "devices": {
            const paths = devices.map(d => d.path).join("\n");
            devices = r.rows;
            if (opened && prefs.storage && paths !== devices.map(d => d.path).join("\n"))
                for (const p of split ? [first,second] : [first])
                    if (p.home) p.load();
            break;
        }
        case "listError":
        case "batch":
        case "partial":
        case "home":
        case "listed":
            pane.result(r);
            break;
        case "refresh":
            if (pane.busy)
                pane.again = true;
            else if (!pane.searching)
                pane.load();
            break;
        case "thumb":
            waiting.delete(r.key);
            if (!r.aborted) {
                if (pictureCache.size >= 512)
                    pictureCache.delete(pictureCache.keys().next().value);
                pictureCache.set(r.key, r.url);
                photo(r.key, r.url);
            }
            break;
        case "launched":
            if (!pinned)
                close();
            break;
        case "bus":
            busStatus = r.status;
            break;
        case "external":
            if (!Notices.locked) {
                open(r.paths[0], r.method !== "ShowFolders");
                if (r.method === "ShowItemProperties")
                    pendingInspect = r.paths[0];
            }
            break;
        case "apps":
            if (!opened)
                break;
            if (r.items.length)
                pending = {
                    kind: "apps",
                    items: r.items,
                    path: r.path
                };
            else
                info("Nenhum aplicativo associado");
            break;
        case "detail":
            if (r.seq === detailId) {
                const original = current.rows.find(e => e.path === r.item.path);
                detail = original?.origin ? Object.assign({}, r.item, {
                    origin: original.origin,
                    deleted: original.deleted,
                    name: original.name
                }) : r.item;
            }
            break;
        case "mediaEnd":
            playing = false;
            if (r.failed)
                info("Áudio indisponível");
            break;
        case "info":
        case "error":
            if (r.token !== undefined) {
                if (r.token !== resolveToken) break;
                cancelLocation(resolvingPane);
            }
            info(r.message);
            if (r.event === "error" && quick && !detail)
                quick = false;
            break;
        case "job":
            {
                const all = Object.assign({}, jobs);
                if (["done", "error", "cancelled"].includes(r.state)) {
                    delete all[r.id];
                    undoCount = r.undo;
                    lastJob = r;
                    const msg = r.error || (r.state === "cancelled" ? "Cancelado" : "Concluído") + " · " + r.completed + (r.completed === 1 ? " item" : " itens") + (r.skipped ? " · " + r.skipped + " ignorados" : "");
                    info(msg);
                    if (opened) {
                        for (const p of split ? [first, second] : [first])
                            if (!p.local || p.searching)
                                p.load();
                    }
                    if (!opened || r.total > 33554432)
                        notify(msg);
                } else {
                    all[r.id] = r;
                    if (r.state === "conflict" && !opened)
                        notify("Abra Aura Files para resolver um conflito");
                }
                jobs = all;
                if (!opened && !busy)
                    runningCheck.restart();
                break;
            }
        }
    }
    property string pendingInspect: ""
    function notify(msg) {
        if (!Notices.locked)
            Quickshell.execDetached(["notify-send", "-a", "Aura Files", "-t", "3500", "--", "Aura Files", msg]);
    }
    onSplitChanged: {
        if (!initialized)
            return;
        if (!split) {
            second.release();
            active = 0;
        } else {
            if (second.path === "@home")
                second.go(first.local ? first.path : home);
            else
                second.load();
        }
        saveSoon();
    }
    onActiveChanged: saveSoon()
    readonly property bool registration: prefs.dbus
    onRegistrationChanged: {
        if (registration && !worker.running)
            worker.running = true;
        else
            send("bus", {
                enable: registration
            });
    }
    Component.onCompleted: if (registration)
        worker.running = true
    Timer {
        id: runningCheck
        interval: 30000
        onTriggered: if (!files.busy && !files.opened && !files.registration && !files.undoCount)
            worker.running = false
    }
    Process {
        id: worker
        command: ["python3", "-B", Quickshell.shellPath("apps/files/backend/service.py"), Quickshell.stateDir + "/files"]
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    files.receive(JSON.parse(line));
                } catch (e) {
                    console.warn("Aura Files:", e);
                }
            }
        }
        stderr: SplitParser {
            onRead: line => console.warn("Aura Files:", line)
        }
        onExited: {
            files.ready = false;
            files.waiting.clear();
            files.jobs = {};
            files.undoCount = 0;
            if (files.opened)
                files.info("Serviço interrompido · reabra Aura Files");
        }
    }
    Connections {
        target: Notices
        function onLockedChanged() {
            if (Notices.locked)
                files.close();
        }
    }
    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (files.opened && !Quickshell.screens.some(s => s.name === files.output))
                files.close();
        }
    }
    IpcHandler {
        target: "files"
        function toggle(): void {
            files.toggle();
        }
        function open(): void {
            files.open();
        }
        function directory(path: string): void {
            files.open(path);
        }
        function reveal(path: string): void {
            files.open(path, true);
        }
        function settings(): void {
            files.close();
            Utilities.settings(11);
        }
        function close(): void {
            files.close();
        }
    }
}
