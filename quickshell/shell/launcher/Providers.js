.pragma library
.import "../../core/LauncherRegistry.js" as Registry
.import "Actions.js" as Actions

function row(p,key,title,subtitle,actions,data,extra) {
    return Object.assign({id:p.id+"/"+key,provider:p.id,title,subtitle:subtitle||p.name,
        glyph:p.icon,actions,data,score:0,terms:""},extra||{})
}
function actionRows(p,items) {
    return items.map(a=>row(p,a[0],a[1],a[2],[["action","Executar"]],a[0],{glyph:a[3],terms:a[4]}))
}
function apps(p,ctx) {
    const list=[]
    for (const app of ctx.apps) {
        const a=app.entry, pin=ctx.pins.includes(a.id)
        if (ctx.category && !(ctx.category==="favorite" ? pin : a.categories.includes(ctx.category)))continue
        const desktop=a.actions||[]
        const terms=app.terms+" "+a.categories.join(" ")+" "+desktop.map(x=>x.name).join(" ")
        const score=Registry.match(a.name,terms,ctx.needle)
        if(!score)continue
        const acts=[["launch","Abrir"],["new","Nova instância"],["pin",pin?"Desafixar":"Fixar nos favoritos"]]
        desktop.forEach((x,i)=>acts.push(["desktop"+i,x.name]))
        acts.push(["entry","Mostrar arquivo .desktop"])
        list.push(row(p,a.id,a.name,a.comment||a.genericName,acts,a,{entry:a,score,pin}))
    }
    return list
}
function settings(p,ctx) {
    const entries=Actions.settings.map(s=>row(p,s[0],s[1],s[5]||"AURA Settings · "+s[1],
        [["settings","Abrir ajustes"]].concat(s[4] ? [[s[4],({dnd:"Alternar silêncio",scheme:"Alternar tema",widgets:"Alternar widgets",reduce:"Reduzir movimento"})[s[4]]]] : []),
        s,{terms:s[2]}))
    const bluetooth=ctx.apps.find(a=>/^(blueman-manager|org\.kde\.bluedevil|overskride)(\.desktop)?$/i.test(a.entry.id))
    if(bluetooth)entries.push(row(p,"bluetooth","Bluetooth",bluetooth.entry.name,[["launch","Abrir"]],bluetooth.entry,{entry:bluetooth.entry}))
    return entries
}
function time(p,ctx) {
    const seconds=Registry.duration(ctx.needle)
    const rows=actionRows(p,Actions.tools)
    if(seconds)rows.unshift(row(p,"timer","Temporizador · "+Math.floor(seconds/60)+" min "+seconds%60+" s",
        "Enter para iniciar",[["timer","Iniciar"]],null,{seconds,score:125}))
    return rows
}
function emoji(p,ctx) {
    const rows=[]
    const recent=ctx.recentEmoji
    const group=({animals:"animal",animais:"animal",natureza:"plant",comida:"food",bandeiras:"flag",flags:"flag",corações:"heart",coracoes:"heart",faces:"face",rostos:"face"})[ctx.needle]
    // The picker already folds all aliases. Only rank candidates, never normalize
    // the full Unicode catalog on each keystroke.
    const q=group||ctx.needle.replace(/[_:]+/g," ").trim()
    const tokens=q.split(/\s+/)
    const first=[]
    for (const e of ctx.emojis) {
        if(q && e.e!==q && !tokens.every(w=>e.search.includes(w) || e.n.includes(w)))continue
        const rank=q?-1:recent.indexOf(e.e)
        const score=q ? (e.e===q?110:Registry.match(e.n,e.search,q)||42) : (rank>=0?100-rank:1)
        if(!q && rank<0 && rows.length>=p.limit)continue
        const hit=row(p,e.e,e.n,"Copiar emoji",[["emoji","Copiar"],["picker","Seletor de emoji"]],e,{emoji:e.e,score})
        if(score>=88)first.push(hit)
        else if(rows.length<p.limit*3)rows.push(hit)
        if(!q && rows.length>=p.limit && !recent.length)break
    }
    return first.concat(rows)
}
function windows(p,ctx) {
    const rows=[]
    for(const w of ctx.windows) {
        const app=w.wayland?.appId || w.lastIpcObject.class || ""
        const title=w.title||app
        const ws=w.workspace?.id
        const actions=[["focus","Focar janela"]]
        if(/^[a-f0-9]+$/i.test(w.address))for(const n of ctx.workspaces)if(n!==ws)actions.push(["move"+n,"Mover para a área "+n])
        rows.push(row(p,w.address,title,app+" · Área "+(ws||"—"),actions,w,{entry:ctx.application(app),terms:app}))
    }
    for(const n of ctx.workspaces)rows.push(row(p,"ws"+n,"Área de trabalho "+n,"Alternar área",
        [["space","Alternar"]],n,{terms:"workspace "+n}))
    return rows
}
function local(p,ctx) {
    switch(p.id) {
    case "games":{
        const special={"favorites":1,"favoritos":1,"recent":2,"recentes":2,"installed":0,"instalados":0}
        const filter=ctx.sourceId==="games" && Object.prototype.hasOwnProperty.call(special,ctx.needle)
        return ctx.games.filter(filter?"":ctx.needle,filter?special[ctx.needle]:0).map(v=>{
            const fav=ctx.games.prefs.favorites.includes(v.id)
            const actions=[["game","Jogar"],["gameFav",fav?"Desfavoritar":"Favoritar"]]
            if(v.folder)actions.push(["gameFolder","Abrir pasta"])
            return row(p,v.id,v.title,v.source,actions,v,{entry:v.entry,terms:v.source,score:filter?1:0,pin:fav})
        })
    }
    case "apps":return apps(p,ctx)
    case "time":return time(p,ctx)
    case "windows":return windows(p,ctx)
    case "commands":return actionRows(p,Actions.commands)
    case "settings":return settings(p,ctx)
    case "calc":{
        const value=ctx.calculate()
        return value===null ? [] : [row(p,"result",value,ctx.needle+"   ·   Copiar resultado",[["copy","Copiar resultado"]],value,{score:135})]
    }
    case "emoji":return emoji(p,ctx)
    case "clipboard":return ctx.clips.filter(x=>!x.image).map(x=>row(p,x.key,x.label,"Texto local",
        [["clip","Copiar"],["preview","Prévia"],["history","Abrir histórico"]],x.key))
    case "bookmarks":return ctx.bookmarks.filter(b=>Actions.validBookmark(b.kind,b.target)).map(b=>
        row(p,b.id,b.title,b.target,[["bookmark","Abrir"],["copy","Copiar destino"],["manage","Gerenciar"]],b,{entry:b.kind==="app"?ctx.application(b.target):null}))
    default:return []
    }
}
function music(p,v,root,queue) {
    const names={album:"Álbum",genre:"Gênero",artist:"Artista",playlist:"Playlist"}
    const play=[["play","Tocar agora"],["next","Tocar a seguir"],["append","Adicionar à fila"],["replace","Substituir fila e tocar"]]
    let actions, sub
    if(v.kind) {
        actions=[["group","Abrir no Aura Music"]]
        if(v.count)actions.push(["playGroup","Tocar coleção"])
        sub=[names[v.kind],v.artist,v.count+" faixas"].filter(Boolean).join(" · ")
    } else {
        actions=[play[queue],...play.slice(0,3).filter((_,i)=>i!==queue),
            ["fav",v.favorite?"Remover das favoritas":"Favoritar"],["show","Abrir no Aura Music"]]
        if(v.album)actions.push(["album","Ver álbum"])
        if(v.artist)actions.push(["artist","Ver artista"])
        if(root && !v.uri.includes("://") && !v.uri.startsWith("/") && !v.uri.split("/").includes("..")) {
            v.path=root+"/"+v.uri
            actions.push(["reveal","Mostrar no Aura Files"])
        }
        sub=[v.artist,v.album,v.favorite?"♥":""].filter(Boolean).join(" · ")
    }
    return row(p,(v.kind||"track")+"-"+(v.key??v.uri),v.title,sub,actions,v,{score:v.score||1,art:true})
}
function file(p,v) {
    const actions=[["file","Abrir"],["reveal","Mostrar no Aura Files"],["parent","Abrir pasta superior"],["path","Copiar caminho"],["terminal","Terminal na pasta"]]
    if(!v.folder)actions.push(["look","Quick Look"])
    return row(p,v.path,v.name,v.path,actions,v,{glyph:v.folder?"󰉋":"󰈔",pin:v.star})
}
function process(p,v,ctx) {
    const target=ctx.windows.find(w=>w.lastIpcObject.pid===v.pid)
    const actions=[["inspect","Ver no Aura Monitor"],["preview","Inspeção rápida"]]
    if(target)actions.push(["focus","Focar janela"])
    if(v.path.startsWith("/") && !v.path.endsWith(" (deleted)"))actions.push(["reveal","Mostrar executável"])
    return row(p,v.pid+"-"+v.birth,v.name,"PID "+v.pid+"   ·   CPU "+(v.cpu==null?"—":v.cpu+"%")+"   ·   "+v.memory+" MiB",actions,v,
        {score:1,target,entry:ctx.application(target?.wayland?.appId || v.exe || v.name),terms:v.pid+" "+v.exe,
        detail:[v.path||v.exe,v.threads+" threads   ·   Estado "+v.state].join("\n")})
}
function rank(p,rows,ctx) {
    const hits=[]
    const history=ctx.stats
    for (const item of rows) {
        let score=item.score || Registry.match(item.title,item.terms+" "+item.subtitle,ctx.needle)
        if(!score)continue
        const usage=history.get(item.id)
        item.used=usage||0
        item.score=score+p.priority+(item.pin?19:0)+item.used
        if(p.primary && item.actions.length>1 && ["files","apps"].includes(p.id)) {
            const index=item.actions.findIndex(a=>a[0]===(p.id==="apps"?"new":"reveal"))
            if(index>0)item.actions.unshift(item.actions.splice(index,1)[0])
        }
        item.ordinal=hits.length
        hits.push(item)
    }
    return hits.sort((a,b)=>b.score-a.score || a.ordinal-b.ordinal)
}
