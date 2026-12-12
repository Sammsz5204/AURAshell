pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "GameRules.js" as Rules

Scope {
    id: game
    property string selectedId: ""
    readonly property var defaults: ({
        auto:false,steam:true,fullscreen:true,include:"",exclude:"",
        frame:true,bars:"",groups:"",widgets:true,quiet:true,critical:true,allow:"",
        overlays:true,telemetry:true,motion:true,hud:false,metrics:"cpu,gpu,ram,temp,clock",
        compact:false,art:0,history:true
    })
    readonly property var store: DesktopPrefs.values.gaming
    function parse(text,fallback) {
        try {
            const data=JSON.parse(text)
            if (data && typeof data==="object" && Array.isArray(data)===Array.isArray(fallback)) return data
        } catch (_) {}
        return fallback
    }
    readonly property var prefs: Object.assign({},defaults,parse(store.config,{}))
    readonly property var profiles: parse(store.profiles,[])
    function set(key,value) {
        DesktopPrefs.set("gaming","config",JSON.stringify(Object.assign({},prefs,{[key]:value})))
    }
    function saveRule(id,app,mode,windowed) {
        const next=profiles.filter(v=>v?.id && v.id!==id)
        if (app.trim()) next.unshift({id,app:app.trim(),mode,windowed})
        DesktopPrefs.set("gaming","profiles",JSON.stringify(next))
    }
    // Only inspect compositor metadata for visible windows on their workspace.
    // A Steam client, a browser video or another fullscreen app is insufficient.
    readonly property var match: {
        if (!prefs.auto) return null
        for (const t of Hyprland.toplevels.values) {
            const meta=t.lastIpcObject || {}, w=t.wayland
            if (meta.hidden || !t.workspace?.active) continue
            for (const id of [w?.appId,meta.class,meta.initialClass]) {
                const hit=Rules.identify(id,w?.fullscreen || meta.fullscreen===2,prefs,profiles)
                if (hit) return hit
            }
        }
        return null
    }
    property QtObject session: null
    // Mirrored by PersistentProperties so teardown never reads a retired scene.
    property int manual: 0
    readonly property bool active: manual===1 || (!manual && !!match)
    readonly property string policy: manual===1 ? "default" : match?.mode || "default"
    readonly property bool quiet: active && (prefs.quiet || policy==="quiet")
    readonly property bool minimal: active && (prefs.motion || policy==="quiet")
    readonly property bool economy: active && prefs.telemetry
    readonly property bool suppress: active && prefs.overlays
    readonly property bool hud: active && policy!=="quiet" && (prefs.hud || policy==="hud")
    readonly property var composition: active ? prefs : null
    function permits(app,critical) {
        return !quiet || (critical && prefs.critical) || Rules.names(prefs.allow).includes(app.toLowerCase())
    }
    function toggle() {
        if (session && !Notices.locked) session.manual = active ? (match ? -1 : 0) : 1
    }
    function follow() { if (session) session.manual=0 }
    onMatchChanged: if (!match && manual===-1) follow()
    function hub() { ShellShortcuts.toggle("games") }
    function settings() { Utilities.settings(14) }
    IpcHandler {
        target: "gaming"
        function hub():void { game.hub() }
        function toggle():void { game.toggle() }
        function follow():void { game.follow() }
        function settings():void { game.settings() }
        function active():bool { return game.active }
    }
}
