pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "LauncherRegistry.js" as Registry

Scope {
    id: library
    property var steam: []
    property bool loaded: false
    property string error: ""
    readonly property bool busy: scan.running
    readonly property var prefs: Gaming.store
    readonly property var entries: {
        if (!loaded && !busy) return []
        const rows=steam.slice()
        const titles=new Set(rows.map(r=>Registry.fold(r.title)))
        for (const item of AppCatalog.apps) {
            const e=item.entry
            if (["steam","com.valvesoftware.steam","lutris","heroic"].includes(e.id.toLowerCase()) && !prefs.registered.includes(e.id)) continue
            if (!e.categories.includes("Game") && !prefs.registered.includes(e.id)) continue
            if (titles.has(Registry.fold(e.name)) && !prefs.registered.includes(e.id)) continue
            rows.push({id:"desktop:"+e.id,title:e.name,entry:e,source:prefs.registered.includes(e.id)?"Pessoal":"Desktop",
                       app:e.startupClass || e.id.replace(/\.desktop$/,""),available:true})
        }
        return rows.sort((a,b)=>a.title.localeCompare(b.title))
    }
    function ensure(force=false) {
        if (!(busy || Notices.locked) && (!loaded || force)) {
            error=""
            scan.running=true
        }
    }
    function filter(text,category=0) {
        const query=Registry.fold(text.trim())
        const recent=prefs.recent, favorites=prefs.favorites
        const out=entries.filter(r=>(category===0 || (category===1 && favorites.includes(r.id))
            || (category===2 && recent.includes(r.id)) || (category===3 && r.steam)
            || (category===4 && r.entry)) && Registry.match(r.title,r.source,query)>0)
        if (category===2) out.sort((a,b)=>recent.indexOf(a.id)-recent.indexOf(b.id))
        return out
    }
    function toggle(key,id) {
        const list=prefs[key]
        DesktopPrefs.set("gaming",key,list.includes(id)?list.filter(v=>v!==id):list.concat(id))
    }
    function launch(id) {
        const row=entries.find(r=>r.id===id)
        if (!row?.available || Notices.locked) return false
        if (row.entry) row.entry.execute()
        else if (/^[0-9]{1,10}$/.test(row.steam)) {
            const args=row.flat ? ["flatpak","run","com.valvesoftware.Steam"] : ["steam"]
            Quickshell.execDetached(args.concat(["-applaunch",row.steam]))
        } else return false
        if (Gaming.prefs.history)
            DesktopPrefs.set("gaming","recent",[id,...prefs.recent.filter(v=>v!==id)].slice(0,30))
        return true
    }
    Process {
        id: scan
        command: ["python3","-B",Quickshell.shellPath("apps/games/backend/catalog.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try { library.steam=JSON.parse(text) }
                catch (_) { library.error="Falha ao ler a biblioteca Steam" }
                library.loaded=true
            }
        }
        onExited: code=>{ if (code) library.error="Não foi possível consultar a Steam" }
    }
}
