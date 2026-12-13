pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "Geometry.js" as G

Scope {
    id: store
    readonly property var catalog: G.catalog()
    readonly property var classic: G.preset(0)
    property var data: ({
            profiles: [classic],
            active: classic.name,
            outputs: {}
        })
    property var previous: null
    property var pending: null
    property var hosts: ({})
    property var panels: []
    property string message: ""
    property int studioPage: -1
    property bool reveal: false
    readonly property string exchangePath: Quickshell.stateDir + "/aura-profile.json"
    readonly property string focused: Hyprland.focusedMonitor?.name || Quickshell.screens[0]?.name || ""
    function profile(output) {
        const name = data.outputs[output] || data.active;
        return data.profiles.find(p => p.name === name) || data.profiles.find(p => p.name === data.active) || classic;
    }
    function route(key, normal) {
        const dest = profile(normal).popups[key]?.output;
        return dest && Quickshell.screens.some(s => s.name === dest) ? dest : normal;
    }
    function color(role, alpha = 100) {
        const c = Qt.color(role?.startsWith("#") ? role : (Theme[role || "low"] || "transparent"));
        return Qt.rgba(c.r, c.g, c.b, c.a * alpha / 100);
    }
    function register(name, host) {
        let all = Object.assign({}, hosts);
        if (host)
            all[name] = host;
        else
            delete all[name];
        hosts = all;
    }
    function own(p, add) {
        const list = panels.filter(x => x && x !== p);
        if (add)
            list.push(p);
        panels = list;
    }
    // Only a navigation intent can transfer a layer. Keep the current host
    // until the destination is constructed, including lazy module creation.
    property var offer: null
    property QtObject offeredSource: null
    function forget(p) {
        if (offeredSource === p) {
            timeout.stop()
            offer = null
            offeredSource = null
        }
    }
    function offered(p) { return offeredSource === p }
    function expire() {
        const previous = offeredSource
        offeredSource = null
        offer = null
        if (previous && !previous.showingSurface) previous.animateReveal(0)
    }
    Timer { id: timeout; interval: 240; onTriggered: store.expire() }
    function depart(source, destinations = [], explicit = false) {
        if (!source?.showingSurface || !source.visible || source.pinned || !source.duration ||
                !source.spatial || source.handoffMode === "separate" || (source.display.compact && source.surfaceKey !== "gesture")) return
        if (offer && !offered(source)) expire()
        offeredSource = source
        offer = {destinations, explicit, from:source.snapshot()}
        timeout.restart()
        // Untargeted launcher actions resolve synchronously. If they launch a
        // standalone app, release the hold at the end of this event turn.
        if (!destinations.length) {
            const ticket=offer
            Qt.callLater(()=>{ if (store.offer===ticket) store.expire() })
        }
    }
    function navigate(output, key, explicit = true) {
        const p = panels.find(v=>v?.interactive && v.showingSurface && !v.pinned && v.screen?.name===output)
        if (p && p.surfaceKey !== key) depart(p,[key],explicit)
    }
    function dismissOn(output,exceptKey) {
        for (const p of panels.slice()) {
            if (p?.interactive && !p.pinned && p.showingSurface && p.screen?.name===output && p.surfaceKey!==exceptKey)
                p.dismiss()
        }
    }
    function arrive(dest) {
        const t = offer, source = offeredSource
        if (!t || !source || !source.display || source === dest || t.from.output !== dest.screen?.name ||
                (!t.destinations.length ? !dest.interactive : !t.destinations.includes(dest.surfaceKey))) return
        forget(source)
        if (!source.pinned && !source.requestedVisible && !dest.pinned)
            dest.transformFrom(t.from,source,t.explicit)
        if (source.display && !source.showingSurface) source.animateReveal(0)
    }
    function priority(p) {
        return p.pinned ? 0 : p.surfaceKey === "banners" ? 2 : p.surfaceKey === "volume" ? 3 : 1;
    }
    function occupied(p) {
        const n = panels.indexOf(p);
        return panels.filter((v, i) => v && v !== p && v.screen === p.screen && v.requestedVisible && (priority(v) < priority(p) || (priority(v) === priority(p) && i < n))).map(v => v.location.bounds);
    }
    function validate(v) {
        if (v?.version !== 1 || !Array.isArray(v.profiles) || !v.profiles.length || v.profiles.length > 24)
            throw Error("1–24 perfis");
        const profiles = v.profiles.map(G.clean), names = profiles.map(p => p.name), outputs = {};
        if (new Set(names).size !== names.length)
            throw Error("Nome em uso");
        for (const [k, name] of Object.entries(v.outputs || {}).slice(0, 32))
            if (/^[\w.:-]{1,96}$/.test(k) && names.includes(name) && k !== "__proto__")
                outputs[k] = name;
        return {
            version: 1,
            profiles,
            outputs,
            active: names.includes(v.active) ? v.active : names[0]
        };
    }
    signal completed(bool success)
    function save(v) {
        if (pending || Notices.locked)
            return false;
        try {
            pending = validate(Object.assign({
                version: 1
            }, v));
            file.commit(pending);
            return true;
        } catch (err) {
            pending = null;
            message = String(err);
            return false;
        }
    }
    function apply(p, output = "", rename = "") {
        const profiles = data.profiles.filter(v => v.name !== p.name && v.name !== rename).concat([p]);
        const outputs = Object.assign({}, data.outputs);
        for (const k of Object.keys(outputs))
            if (outputs[k] === rename)
                outputs[k] = p.name;
        if (output)
            outputs[output] = p.name;
        return save({
            profiles,
            outputs,
            active: output && data.active !== rename ? data.active : p.name
        });
    }
    function remove(name) {
        return save(Object.assign({}, data, {
            profiles: data.profiles.filter(p => p.name !== name)
        }));
    }
    function mirror(output, name) {
        const outputs = Object.assign({}, data.outputs);
        if (name)
            outputs[output] = name;
        else
            delete outputs[output];
        return save(Object.assign({}, data, {
            outputs
        }));
    }
    function studio(i) {
        studioPage = i;
        Utilities.settings(13);
    }
    function cycle() {
        const i = (catalog.presets.indexOf(profile(focused).name) + 1) % catalog.presets.length;
        apply(data.profiles.find(p => p.name === catalog.presets[i]) || G.preset(i), data.outputs[focused] ? focused : "");
    }
    function toggleFrame() {
        const p = JSON.parse(JSON.stringify(profile(focused))), on = p.frame.some(f => f.mode !== "off");
        for (const f of p.frame)
            f.mode = on ? "off" : "integrated";
        apply(p, data.outputs[focused] ? focused : "");
    }
    function wake() {
        reveal = true;
        sleep.restart();
    }
    Timer {
        id: sleep
        interval: 3500
        onTriggered: store.reveal = false
    }
    ConfigFile {
        id: file
        path: Quickshell.stateDir + "/composition.json"
        onLoaded: try {
            store.data = store.validate(JSON.parse(text()));
        } catch (e) {
            store.message = String(e);
        }
        onCommitted: if (store.pending) {
            if (store.data.active !== store.pending.active || JSON.stringify(store.data.profiles) !== JSON.stringify(store.pending.profiles) || JSON.stringify(store.data.outputs) !== JSON.stringify(store.pending.outputs))
                store.previous = store.data;
            store.data = store.pending;
            store.pending = null;
            store.message = "Aplicado";
            store.completed(true);
        }
        onFailed: reason => {
            store.pending = null;
            store.message = "Falha ao salvar · " + reason;
            store.completed(false);
        }
    }
    IpcHandler {
        target: "composition"
        function studio(): void {
            store.studio(0);
        }
        function cycle(): void {
            store.cycle();
        }
        function toggleFrame(): void {
            store.toggleFrame();
        }
        function reveal(): void {
            store.wake();
        }
        function classic(): void {
            store.save({
                profiles: store.data.profiles.filter(p => p.name !== "Classic (resgate)").concat([Object.assign(G.preset(0), {
                        name: "Classic (resgate)"
                    })]),
                outputs: {},
                active: "Classic (resgate)"
            });
        }
    }
}
