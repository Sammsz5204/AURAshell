.pragma library

// Stable IDs belong to the provider. Prefixes, ordering and ranking belong to the user.
// Allowed action families and optional preview surface for each provider.
// Dynamic suffixes select a desktop action or a validated workspace ID.
const capabilities = {
    games:["application",["game","gameFolder","gameFav"]],
    apps:["application",["launch","new","pin","desktop","entry"]],
    music:["albumArt",["play","next","append","replace","fav","show","album","artist","reveal","group","playGroup"]],
    files:["thumbnail",["file","reveal","parent","path","terminal","look"]],
    settings:["setting",["settings","scheme","reduce","dnd","widgets","launch"]],
    calc:["value",["copy"]], process:["details",["inspect","preview","focus","reveal"]],
    emoji:["glyph",["emoji","picker"]], clipboard:["plainText",["clip","preview","history"]],
    windows:["window",["focus","move","space"]], time:["timer",["timer","action"]],
    bookmarks:["target",["bookmark","copy","manage"]], commands:["action",["action"]]
}
const providers = [
    ["apps","a","Aplicativos","󰀻","Programas e ações instaladas",0,16,14,true],
    ["music","m","Música","󰝚","Faixas, artistas, álbuns e playlists",2,12,10,true],
    ["files","f","Arquivos","󰉋","Pastas, locais recentes e documentos",3,10,6,true],
    ["settings","s","Ajustes","󰒓","Preferências e controles da Aura",2,8,5,true],
    ["calc","c","Calculadora","󰃬","Cálculos e conversões",1,1,30,true],
    ["process","p","Processos","󰻠","Uso de CPU e memória da sessão",3,12,0,false],
    ["emoji","e","Emoji","󰞅","Símbolos, nomes e palavras-chave",3,16,0,true],
    ["clipboard","h","Histórico","󰅍","Textos locais da área de transferência",3,8,0,false],
    ["windows","w","Janelas","󰖯","Janelas e áreas de trabalho",1,10,7,true],
    ["time","t","Utilitários","󰔛","Relógios e ferramentas de captura",1,8,5,true],
    ["bookmarks","b","Marcadores","󰓎","Seus atalhos salvos",1,12,12,true],
    ["games","g","Jogos","󰊗","Game Hub · Steam e aplicativos",2,12,6,false],
    ["commands","cmd","Ações","󰘳","Comandos registrados na Aura",1,10,8,true]
].map(v => ({id:v[0], prefix:v[1], name:v[2], icon:v[3], description:v[4], min:v[5],
    limit:v[6], priority:v[7], universal:v[8], enabled:true, primary:0,
    preview:capabilities[v[0]][0], actions:capabilities[v[0]][1],
    async:["music","files","process","emoji","clipboard"].includes(v[0]),
    privateData:["clipboard","windows","process","music","files","games"].includes(v[0])}))

const home = [["pins","Favoritos","apps"],["used","Mais usados","apps"],["actions","Ações rápidas","commands"],
              ["music","Ouvidas recentemente","music"],["files","Locais recentes","files"],["all","Aplicativos","apps"]]
const defaults = {
    order:providers.map(p=>p.id), overrides:{}, start:"", grouped:false, debounce:110, history:64,
    home:home.map(h=>h[0]), hidden:["music","files"], chips:2, preview:true, layout:1,
    width:780,height:590, position:1, radius:32, opacity:98, density:1, thumb:38, visibleRows:8,
    color:true, motion:true, playing:true, spectrum:false, queue:0, precision:12, bonus:12,
    roots:"", exclude:"", modifier:0, recent:true, shape:0
}

function read(text, fallback) {
    try {const data=JSON.parse(text); if (data && Array.isArray(data)===Array.isArray(fallback) && typeof data==="object")return data} catch(e){}
    return fallback
}
function order(ids, saved) {
    return Array.from(new Set((Array.isArray(saved)?saved:[]).filter(x=>ids.includes(x)).concat(ids)))
}
function find(id) {return providers.find(p=>p.id===id)}
function parse(raw, list, legacy) {
    const text=raw.replace(/^\s+/,"")
    const match=text.match(/^([\w-]{1,20}):\s*/i)
    const file=legacy && text.match(/^(file|arquivo)\s+/i)
    if (!match && !file) return {id:"",q:text.trim()}
    const prefix=match ? match[1].toLowerCase() : list.find(p=>p.id==="files").prefix
    const p=list.find(p=>p.prefix===prefix)
    if (!p && /^\d+$/.test(prefix)) return {id:"",q:text.trim()}
    return {id:p?.id || "?",q:text.slice((match||file)[0].length).trim(),prefix,
            error:!p ? "Prefixo desconhecido" : !p.enabled ? "Fonte desativada" : ""}
}
function fold(s) {
    return String(s||"").normalize("NFD").replace(/[\u0300-\u036f]/g,"").toLowerCase()
}
function match(title,terms,needle,normalized=false) {
    if(!needle) return 1
    const t=normalized?title:fold(title)
    if(t===needle)return 110
    if(t.startsWith(needle))return 88
    if(t.includes(needle))return 74
    const other=normalized?terms:fold(terms)
    if(other.includes(needle))return 54
    if(needle.includes(" ") && needle.split(/\s+/).every(x=>t.includes(x)||other.includes(x)))return 48
    if(needle.length<3 || needle.length>36)return 0
    let j=-1, gap=0
    for(const c of needle) {
        const next=t.indexOf(c,j+1)
        if(next<0)return 0
        if(j>=0)gap+=next-j-1
        j=next
    }
    return gap<=needle.length+2 ? 36-gap : 0
}
function duration(text) {
    const s=fold(text).replace(/^(timer|temporizador|alarme)\s+/,"").replace(/\s+/g,"")
    if(!/^(?:\d+h)?(?:\d+m(?:in)?)?(?:\d+s)?$/.test(s))return 0
    let seconds=0
    for(const token of (s.match(/\d+[hms]/g)||[]))seconds+=parseInt(token)*({h:3600,m:60,s:1})[token.slice(-1)]
    return seconds<=604800?seconds:0
}
