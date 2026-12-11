.pragma library

var parameters = [
    {key:"weight", label:"Peso", min:1, max:1000, step:1, initial:400},
    {key:"width", label:"Largura da fonte (%)", min:25, max:200, step:1, initial:100},
    {key:"xScale", label:"Escala horizontal (%)", min:40, max:200, step:1, initial:100},
    {key:"yScale", label:"Escala vertical (%)", min:50, max:220, step:1, initial:100},
    {key:"spacing", label:"Espaço entre letras (px)", min:-3, max:12, step:.25, initial:0},
    {key:"leading", label:"Altura da linha", min:.8, max:2, step:.05, initial:1}
]
var sizeParameter={key:"size",label:"Tamanho (px)",min:8,max:96,step:1,initial:16}
var roles=[["display","Destaque"],["headline","Manchete"],["title","Título"],["body","Corpo"],["label","Rótulo"],["number","Indicador"],["time","Hora"],["mono","Técnico"]]
// Desktop role defaults. Stored role, component and widget overrides are applied by GlyphLabel.
var metrics = {
    display:[48,560,-1.8], headline:[27,550,-.6], title:[18,570,-.25],
    body:[14,400,0], label:[12,520,.15], number:[17,550,-.3],
    time:[46,530,-2], mono:[12,450,0]
}
function roleFor(scope) {
    return ({heading:"display",settings:"headline",controls:"title",media:"title",workspaces:"label",bar:"time",clock:"time",metrics:"mono",volume:"number",emoji:"label",hint:"label"})[scope] || "body"
}
var tallThin = {weight:100, width:78, xScale:72, yScale:170, spacing:0, leading:1}
var components = [
    ["global","Padrão"], ...roles.map(r=>["role."+r[0],"Função · "+r[1]]), ["notifications","Notificações"], ["clock","Relógios"], ["widgets","Widgets"],
    ["bar","Relógio da barra"], ["workspaces","Áreas de trabalho"], ["metrics","Indicadores"],
    ["launcher","Aplicativos"], ["media","Reprodutor"], ["controls","Controles"], ["settings","Título de ajustes"],
    ["heading","Cabeçalho de controles"], ["volume","Volume"], ["hint","Dicas"], ["emoji","Legendas de emojis"]
]
function combine(...styles) {
    const result=Object.assign({},...styles)
    if (result.axes) result.axes=Object.assign({},...styles.filter(s=>s && s.axes).map(s=>s.axes))
    return result
}
function clean(value) {
    const result = {}
    if (!value || typeof value !== "object") return result
    if (typeof value.family === "string" && value.family.length && value.family.length <= 160)
        result.family = value.family
    if (value.axes && typeof value.axes==="object") {
        const axes={}
        for (const tag of Object.keys(value.axes).slice(0,32)) {
            if (tag!=="wdth" && tag!=="wght" && /^[A-Za-z0-9 ]{4}$/.test(tag) && Number.isFinite(value.axes[tag])) axes[tag]=value.axes[tag]
        }
        if (Object.keys(axes).length) result.axes=axes
    }
    for (const p of [...parameters,sizeParameter]) {
        const number = value[p.key]
        if (typeof number === "number" && Number.isFinite(number))
            result[p.key] = Math.max(p.min, Math.min(p.max, number))
    }
    return result
}
function axis(list, tag) {
    for (const a of list)
        if (String(a.tag) === tag) return a
    return null
}
