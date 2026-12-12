import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core
import "Actions.js" as Actions

Scope {
    id: router
    required property var engine
    signal close
    signal preview(var row)
    signal failure(string text)
    property var launching: null
    Process {
        id: gtk
        onExited: code => {
            if (code)
                router.failure("Não foi possível abrir o aplicativo");
            else if (router.launching) {
                LauncherConfig.remember(router.launching);
                router.close();
            }
            router.launching = null;
        }
    }
    function runCommand(id) {
        if (!Actions.registered(id))
            return;
        switch (id) {
        case "games":Gaming.hub();break
        case "gaming":Gaming.toggle();break
        case "barstudio":Composition.studio(0);break
        case "compose":Composition.cycle();break
        case "frame":Composition.toggleFrame();break
        case "monitor":Monitor.open();break
        case "tasks":Monitor.open("processes");break
        case "sensors":Monitor.open("sensors");break
        case "files":
            Files.open();
            break;
        case "music":
            Music.open();
            break;
        case "region":
        case "desktop":
        case "window":
            Utilities.capture(id, "");
            break;
        case "record":
            Utilities.settings(10, "Gravação");
            break;
        case "timers":
            Utilities.settings(10, "Relógios");
            break;
        case "watch":
            TimeTools.watch(false);
            Utilities.settings(10, "Relógios");
            break;
        case "settings":
        case "wall":
            Utilities.settings(0);
            break;
        case "lock":
            Utilities.settings(1);
            break;
        case "launcher":
            Utilities.settings(12);
            break;
        case "tools":
            Utilities.settings(10);
            break;
        case "studio":
            Utilities.settings(9);
            break;
        case "emoji":
            EmojiPickerState.open();
            break;
        case "clipboard":
            Utilities.open("clipboard");
            break;
        case "color":
            Utilities.pickColor();
            break;
        case "notifications":
            ShellShortcuts.toggle("notices");
            break;
        case "controls":
            ShellShortcuts.toggle("center");
            break;
        case "reduce":
            DesktopPrefs.set("motion", "reduce", !Motion.prefs.reduce);
            break;
        }
    }
    function run(row, act = 0) {
        if (!row || !row.actions[act] || !engine.active || Notices.locked)
            return;
        const key = row.actions[act][0], v = row.data;
        const provider = LauncherConfig.get(row.provider);
        if (!provider?.enabled || !provider.actions.includes(key.replace(/\d+$/, "")))
            return;
        if (key==="gameFav") {
            GameLibrary.toggle("favorites",v.id)
            engine.search()
            return
        }
        if (key==="game" || key==="gameFolder") {
            if (key==="gameFolder" && v.folder) {
                close()
                Files.open(v.folder)
            } else if (GameLibrary.launch(v.id)) close()
            else failure("Inicializador indisponível")
            return
        }
        if(key==="inspect"){
            close()
            Monitor.open("processes",v.key||"",v.sort||"")
            return
        }
        if (key === "preview") {
            preview(row);
            return;
        }
        if (key === "pin") {
            LauncherConfig.pin(v.id);
            return;
        }
        if (key === "entry") {
            engine.send({
                op: "entry",
                token: engine.generation,
                entry: v.id
            });
            return;
        }
        if (key === "launch" || key === "new") {
            if (gtk.running)
                return;
            if (key === "new") {
                v.execute();
                close();
                LauncherConfig.remember(row);
                return;
            }
            launching = row;
            gtk.command = ["gtk-launch", "--", v.id];
            gtk.running = true;
            return;
        }
        if (key === "timer" && TimeTools.timers.length >= 32) {
            failure("Limite de 32 temporizadores");
            return;
        }
        if (key === "bookmark" && v.kind === "app" && !DesktopEntries.byId(v.target)) {
            failure("Aplicativo indisponível");
            return;
        }
        if (key === "clip" && !ClipboardHistory.watching)
            return;
        if (key === "focus" || key.startsWith("move")) {
            const w = row.target || v;
            if (!engine.windows.includes(w)) {
                failure("Janela já fechada");
                return;
            }
            if (key === "focus") {
                if (w.wayland)
                    w.wayland.activate();
                else if (/^[a-f0-9]+$/i.test(w.address))
                    Hyprland.dispatch("hl.dsp.focus({window='address:0x" + w.address + "'})");
            } else if (/^move\d+$/.test(key) && /^[a-f0-9]+$/i.test(w.address)) {
                Hyprland.dispatch("hl.dsp.window.move({window='address:0x" + w.address + "',workspace=" + Number(key.slice(4)) + "})");
            }
            close();
            return;
        }
        // Music commands must reach the shared bridge before the search lease is released.
        if (row.provider === "music") {
            if (!Music.online) {
                failure("MPD indisponível");
                return;
            }
            switch (key) {
            case "play":
                Music.transport("play", {
                    uris: [v.uri]
                });
                break;
            case "append":
                Music.transport("append", {
                    uris: [v.uri]
                });
                break;
            case "next":
                Music.transport("playNext", {
                    uri: v.uri
                });
                break;
            case "replace":
                Music.transport("replaceTrack", {
                    uri: v.uri
                });
                break;
            case "playGroup":
                Music.transport("playGroup", {
                    kind: v.kind,
                    key: v.key
                });
                break;
            case "fav":
                Music.favorite(v.uri);
                break;
            case "show":
                Music.searchTitle = v.title;
                Music.open("search");
                break;
            case "group":
                Music.open();
                Music.activate(v);
                break;
            case "album":
            case "artist":
                Music.open();
                Music.activate({
                    kind: key,
                    title: v[key],
                    key: key === "artist" ? v.artist : v.album + "\u001f" + v.albumArtist,
                    uri: v.uri,
                    stamp: v.stamp
                });
                break;
            case "reveal":
                Files.open(v.path, true);
                break;
            }
            close();
            return;
        }
        close();
        LauncherConfig.remember(row);
        if (key.startsWith("desktop")) {
            v.actions[Number(key.slice(7))]?.execute();
            return;
        }
        switch (key) {
        case "action":
            runCommand(v);
            break;
        case "timer":
            TimeTools.add("Timer", row.seconds);
            break;
        case "copy":
            Utilities.copyText(row.provider === "bookmarks" ? v.target : v);
            break;
        case "emoji":
            EmojiPickerState.copy(v);
            break;
        case "picker":
            EmojiPickerState.open();
            break;
        case "history":
            Utilities.open("clipboard");
            break;
        case "clip":
            ClipboardHistory.act("copy", v);
            break;
        case "space":
            Hyprland.dispatch("hl.dsp.focus({workspace=" + Number(v) + "})");
            break;
        case "settings":
            if(typeof v[3]==="string")Monitor.open(v[3])
            else if(v[3]===13)Composition.studio(v[6])
            else Utilities.settings(v[3],v[5]||"Capturas");
            break;
        case "scheme":
            DesktopPrefs.set("components", "scheme", Theme.light ? 0 : 1);
            break;
        case "dnd":
            DesktopPrefs.set("notices", "dnd", !Notices.prefs.dnd);
            break;
        case "reduce":
            runCommand("reduce");
            break;
        case "widgets":
            {
                const name = DesktopLayouts.selected || "Desktop";
                if (!DesktopLayouts.editing && !DesktopLayouts.pending)
                    DesktopLayouts.commit(DesktopLayouts.entries.filter(e => e.name !== name).concat([
                        {
                            name,
                            layout: Object.assign({}, DesktopLayouts.layout, {
                                enabled: !DesktopLayouts.layout.enabled
                            })
                        }
                    ]), name);
                break;
            }
        case "file":
            if (v.folder)
                Files.open(v.path);
            else
                Qt.openUrlExternally(Appearance.url(v.path));
            break;
        case "path":
            Utilities.copyText(v.path);
            break;
        case "reveal":
            Files.open(v.path, true);
            break;
        case "look":
            Files.look(v.path);
            break;
        case "parent":
            Files.open(v.path.slice(0, v.path.lastIndexOf("/")) || "/");
            break;
        case "terminal":
            Quickshell.execDetached(["kitty", "--directory", v.path.slice(0, v.path.lastIndexOf("/")) || "/"]);
            break;
        case "manage":
            LauncherConfig.settingsPage = 4;
            Utilities.settings(12);
            break;
        case "bookmark":
            if (!Actions.validBookmark(v.kind, v.target))
                return;
            if (v.kind === "app")
                DesktopEntries.byId(v.target).execute();
            if (v.kind === "site")
                Qt.openUrlExternally(v.target);
            if (v.kind === "path")
                Files.open(v.target);
            if (v.kind === "file")
                Qt.openUrlExternally(Appearance.url(v.target));
            if (v.kind === "action")
                runCommand(v.target);
            break;
        }
    }
}
