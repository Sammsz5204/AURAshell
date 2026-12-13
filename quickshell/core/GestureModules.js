.pragma library
// Trusted presentations only. Paths and full-panel targets never come from JSON.
// Dimensions are normal and tangential to the edge, in logical pixels.
const catalog = []
function register(id,name,icon,component,service,depth,length,route="",options={}) {
    catalog.push(Object.assign({id,name,icon,component,services:service.split("+"),depth,length,route,
        variants:["compact","standard","expanded"],edges:[0,1,2,3],min:48,max:640,
        focus:route?"destination":"pointer",privacy:"unlocked",multiple:true,coexists:true,
        loading:"visible",interactive:true,handoff:!!route},options))
}
register("volume","Volume","󰕾","GestureVolume","Audio",72,300)
register("mic","Microfone","󰍬","GestureVolume","Audio",72,300)
register("session","Sessão","󰐥","GestureSession","SystemPanelModules",70,300)
register("devices","Saídas de áudio","󰓃","GestureDevices","Audio",92,300)
register("spaces","Áreas de trabalho","󰖲","GestureBar","Workspaces",68,286)
register("tasks","Janelas","󰘔","GestureBar","Taskbar",64,284)
register("tray","Bandeja","󰀻","GestureBar","TrayModule",64,284)
register("favorites","Favoritos","󰓎","GestureApps","AppCatalog",74,354)
register("catalog","Catálogo","󰀻","GestureApps","AppCatalog",244,354)
register("track","Tocando agora","󰎈","GestureMedia","MediaSession",100,336)
register("player","Reprodução","󰐊","GestureMedia","MediaSession",146,336)
register("spectrum","Espectro","󰝚","GestureMedia","LockData",104,336)
register("queue","Fila do Aura Music","󰲸","GestureMedia","Music",200,336)
for (const [id,name,icon,service] of [
    ["clock","Relógio","󰥔","SystemClock"],["weather","Clima","󰖐","LockData"],
    ["cpu","Processador","󰻠","Metrics"],["ram","Memória","󰍛","Metrics"],
    ["gpu","Gráficos","󰢮","Metrics"],["temp","Temperatura","󰔏","Metrics"],
    ["gaming","Modo jogo","󰊴","Gaming"],["alerts","Notificações","󰂚","Notices"],
    ["jobs","Transferências","󰉋","Files"]])
    register(id,name,icon,"GestureStatus",service,102,242)
for (const [id,name,icon,key] of [
    ["center","Painel do sistema","󰒓"],["settings","Aura Settings","󰢻"],
    ["launcher","Launcher","󰍉"],["notices","Central de notificações","󰂚"],
    ["files","Aura Files","󰉋"],["monitor","Aura Monitor","󰄨"],["games","Aura Games","󰊴"],
    ["audio","Áudio completo","󰓃"],["media","Mídia completa","󰎈"],["resources","Recursos","󰻠"],
    ["transfer","Transferências completas","󰇚"],["calendar","Calendário","󰃭","clock"],
    ["clipboard","Área de transferência","󰅌"],["emoji","Emojis","󰞅"]])
    register(id,name,icon,"GestureLink","Composition",94,320,key||id)
function get(id) { return catalog.find(m=>m.id===id) }
function reason(list,id,edge) {
    const m=get(id)
    if (!m || !m.edges.includes(edge)) return "Orientação indisponível"
    if (!m.multiple && list.some(a=>a.id===id)) return "Instância única"
    if (list.length && (!m.coexists || list.some(a=>!get(a.id)?.coexists))) return "Requer etapa exclusiva"
    return list.length>=8 ? "Limite de oito módulos" : ""
}
