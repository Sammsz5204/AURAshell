pragma ComponentBehavior: Bound
import QtQuick

QtObject {
    id: pane
    required property var hub
    required property int slot
    property var tabs: []
    property int current: 0
    property var closed: []
    readonly property var tab: tabs[current] || ({
            path: "@home",
            view: 0,
            back: [],
            forward: [],
            sort: "name",
            desc: false
        })
    readonly property string path: tab.path
    readonly property bool local: path.startsWith("/")
    readonly property bool home: path === "@home"
    readonly property bool trash: path === "@trash"
    readonly property bool focused: hub.active === slot
    property string query: ""
    property var filter: ({
            recursive: true
        })
    property var roots: []
    property int seq: 0
    property bool busy: false
    property string problem: ""
    property var rows: []
    property var buffer: []
    property var sections: ({})
    property var selected: []
    property int anchor: -1
    property int cursor: -1
    property string reveal: ""
    property string prefix: ""
    property double prefixTime: 0
    property string requestKey: ""
    property bool again: false
    property bool partial: false
    property int columns: 1
    signal position(int index)
    readonly property var chosen: selected.length ? rows[selected[0]] || null : null
    readonly property var paths: selected.map(i => rows[i]?.path).filter(Boolean)
    readonly property bool searching: !!query || !!filter.ext || !!filter.type || !!filter.days || !!filter.min || !!filter.max
    function serialize() {
        return {
            tabs,
            current
        };
    }
    function make(path) {
        return {
            path,
            view: hub.viewFor(path),
            sort: "name",
            desc: false,
            back: [],
            forward: []
        };
    }
    function restore(data) {
        tabs = data?.tabs?.filter(t => typeof t.path === "string" && Array.isArray(t.back) && Array.isArray(t.forward)) || [];
        if (!tabs.length)
            tabs = [make(hub.prefs.start || "@home")];
        current = Math.min(tabs.length - 1, Math.max(0, data?.current || 0));
    }
    function update(fields) {
        let copy = tabs.slice();
        copy[current] = Object.assign({}, tab, fields);
        tabs = copy;
        hub.saveSoon();
    }
    function reset() {
        hub.cancelLocation(slot);
        query = "";
        filter = {
            recursive: true
        };
        roots = [];
        selected = [];
        cursor = -1;
        anchor = -1;
        problem = "";
        rows = [];
        sections = {};
        hub.dismiss();
        hub.focusView();
    }
    function go(dest, select = "") {
        if (!dest)
            return;
        if (dest !== path)
            update({
                path: dest,
                back: tab.back.concat([path]).slice(-64),
                forward: [],
                view: hub.prefs.perFolder ? hub.viewFor(dest) : tab.view
            });
        reset();
        reveal = select;
        load(true);
    }
    function history(back) {
        const src = back ? "back" : "forward", other = back ? "forward" : "back", items = tab[src];
        if (!items.length)
            return;
        const dest = items[items.length - 1];
        update({
            path: dest,
            [src]: items.slice(0, -1),
            [other]: tab[other].concat([path])
        });
        reset();
        load(true);
    }
    function parent() {
        if (local && path !== "/")
            go(path.slice(0, path.lastIndexOf("/")) || "/", path);
    }
    function add(dest = path, copy = null) {
        tabs = tabs.concat([copy || make(dest)]);
        switchTo(tabs.length - 1);
    }
    function switchTo(i) {
        if (i < 0 || i >= tabs.length)
            return;
        current = i;
        reset();
        load(true);
        hub.saveSoon();
    }
    function closeTab(i = current) {
        if (tabs.length === 1) {
            if (hub.split)
                hub.split = false;
            else
                hub.close();
            return;
        }
        closed = [tabs[i], ...closed].slice(0, 10);
        const target = current - (current > i ? 1 : 0);
        tabs = tabs.filter((_, n) => n !== i);
        switchTo(Math.min(tabs.length - 1, target));
    }
    function reopen() {
        if (closed.length) {
            const item = closed[0];
            closed = closed.slice(1);
            add(item.path, item);
        }
    }
    function reorder(from, to) {
        if (to < 0 || to >= tabs.length || from === to)
            return;
        const before = tab, next = tabs.slice();
        next.splice(to, 0, next.splice(from, 1)[0]);
        tabs = next;
        current = next.indexOf(before);
        hub.saveSoon();
    }
    function view(i) {
        update({
            view: i
        });
        if (hub.prefs.perFolder)
            hub.storeView(path, i);
    }
    function order(k) {
        update({
            sort: k,
            desc: tab.sort === k ? !tab.desc : false
        });
        load();
    }
    function cancel() {
        seq++;
        busy = false;
        buffer = [];
        again = false;
        hub.send("stop", {
            pane: slot
        });
    }
    function release() {
        hub.cancelLocation(slot);
        cancel();
        rows = [];
        sections = {};
        selected = [];
        cursor = -1;
    }
    function load(visit = false) {
        if (!hub.opened || (!hub.split && slot === 1) || !hub.ready)
            return;
        seq++;
        busy = true;
        partial = false;
        problem = "";
        buffer = [];
        again = false;
        const key = JSON.stringify([path, query, filter, roots]);
        if (requestKey !== key) {
            rows = [];
            selected = [];
            cursor = -1;
            requestKey = key;
        }
        hub.send("list", {
            pane: slot,
            seq,
            path,
            query,
            roots,
            filter,
            sort: tab.sort,
            desc: tab.desc,
            hidden: hub.prefs.showHidden,
            visit,
            stars: hub.prefs.favorites,
            mounts: hub.devices.filter(v => v.path && v.path !== "/").map(v => v.path)
        });
    }
    function result(r) {
        if (r.seq !== seq)
            return;
        if (r.event === "batch") {
            buffer.push(...r.rows);
            return;
        }
        if (r.event === "partial") {
            if (!rows.length || partial) {
                rows = rows.concat(r.rows);
                partial = true;
            }
            return;
        }
        if (r.event === "listError") {
            buffer = [];
            problem = r.message;
            rows = [];
            selected = [];
        }
        if (r.event === "home")
            sections = r.sections;
        if (r.event === "listed") {
            const keep = new Set(paths), old = rows[cursor]?.path;
            rows = buffer;
            buffer = [];
            const pick = [];
            let idx = -1;
            for (let n = 0; (keep.size || reveal || old) && n < rows.length; n++) {
                if (keep.has(rows[n].path))
                    pick.push(n);
                if (rows[n].path === (reveal || old))
                    idx = n;
            }
            selected = pick;
            cursor = idx;
            anchor = idx;
            if (reveal && idx >= 0) {
                selected = [idx];
                Qt.callLater(() => position(idx));
            }
            reveal = "";
            if (r.errors)
                hub.info(r.errors + " itens indisponíveis");
        }
        busy = false;
        if (again)
            load();
    }
    function select(i, mods = 0) {
        hub.active = slot;
        if (i < 0 || i >= rows.length) {
            selected = [];
            cursor = -1;
            anchor = -1;
            return;
        }
        cursor = i;
        if ((mods & Qt.ShiftModifier) && anchor >= 0) {
            const a = Math.min(i, anchor), b = Math.max(i, anchor);
            selected = Array.from({
                length: b - a + 1
            }, (_, j) => a + j);
        } else {
            anchor = i;
            selected = (mods & Qt.ControlModifier) ? (selected.includes(i) ? selected.filter(k => k !== i) : [...selected, i]) : [i];
        }
    }
    function step(n, mods = 0) {
        if (!rows.length)
            return;
        select(Math.max(0, Math.min(rows.length - 1, n)), mods);
        position(cursor);
    }
    function type(ch) {
        const now = Date.now();
        prefix = (now - prefixTime > 850 ? "" : prefix) + ch.toLocaleLowerCase();
        prefixTime = now;
        const idx = rows.findIndex(f => f.name.toLocaleLowerCase().startsWith(prefix));
        if (idx >= 0)
            step(idx);
    }
    function openItem(item = chosen) {
        if (!item)
            return;
        if (trash) {
            hub.action("info");
            return;
        }
        if (item.dir)
            go(item.path);
        else
            hub.send("open", {
                path: item.path
            });
    }
}
