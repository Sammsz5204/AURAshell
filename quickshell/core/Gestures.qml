pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "GesturePlan.js" as Plan

Scope {
    id: store
    property var data: Plan.initial()
    property var trial: null
    readonly property var current: trial || data
    readonly property var profile: current.profiles[current.active]
    readonly property bool ready: current.enabled && Startup.desktopLoaded && !Startup.running && !Notices.locked
    property var pending: null
    property string message: ""
    signal completed(bool ok)
    property var opened: []
    function drop(zone) {
        if (opened.includes(zone)) opened = opened.filter(x => x && x !== zone)
    }
    function claim(zone) {
        const policy=profile.policy
        const conflicts=opened.filter(x=>x && x!==zone && x.host===zone.host && policy!=="multiple"
            && (policy!=="edge" || x.edge===zone.edge))
        if (conflicts.some(x=>x.controller.dragging || (x.pinned && policy!=="replace"))) return false
        for(const x of conflicts)x.dismiss()
        if(!opened.includes(zone))opened=opened.concat([zone])
        return true
    }
    function save(document) {
        if(pending)return
        try {
            pending=Plan.validate(document)
            file.commit(document)
        } catch(e) { message=String(e);pending=null;completed(false) }
    }
    ConfigFile {
        id: file
        path: Quickshell.stateDir+"/gestures.json"
        onLoaded: try { store.data=Plan.validate(JSON.parse(text())) } catch(e){store.message=String(e)}
        onCommitted: if(store.pending) {
            store.data=store.pending;store.trial=null
            store.pending=null
            store.message="Gestos aplicados"
            store.completed(true)
        }
        onFailed: reason=>{store.pending=null;store.message=String(reason);store.completed(false)}
    }
    IpcHandler {
        target: "gestures"
        function studio(): void { if(!Notices.locked)Utilities.settings(16) }
        function disable(): void { if(!Notices.locked){store.trial=null;store.save(Object.assign({},store.data,{enabled:false}))} }
        function close(): void { for(const z of store.opened.slice())z?.dismiss() }
    }
}
