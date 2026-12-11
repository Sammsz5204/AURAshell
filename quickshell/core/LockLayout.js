.pragma library
.import "TypeStyle.js" as Styles
.import "ShapeStyle.js" as Shapes

// Geometry is measured in cells of an 8 × 4 grid above the authentication region.
var columns = 8, rows = 4
var modules = [
    {type:"clock", name:"Relógio", icon:"󰥔", note:"Hora e tipografia", size:[3,3], min:[2,2]},
    {type:"date", name:"Data", icon:"󰃭", note:"Data local", size:[3,1], min:[2,1]},
    {type:"media", name:"Mídia", icon:"󰝚", note:"MPD e MPRIS", size:[5,2], min:[3,1]},
    {type:"system", name:"Sistema", icon:"󰍛", note:"Métricas do computador", size:[3,2], min:[2,1]},
    {type:"calendar", name:"Calendário", icon:"󰸗", note:"Mês e dia atual", size:[3,3], min:[2,2]},
    {type:"status", name:"Conexões", icon:"󰖩", note:"Rede, som e bateria", size:[3,1], min:[2,1]},
    {type:"weather", name:"Clima", icon:"󰖐", note:"Cidade escolhida · Open-Meteo", size:[2,2], min:[2,1]},
    {type:"spectrum", name:"Espectro", icon:"󰝰", note:"Áudio em reprodução · CAVA", size:[3,1], min:[2,1]},
    {type:"profile", name:"Perfil", icon:"󰀄", note:"Identidade opcional", size:[3,1], min:[2,1]},
    {type:"text", name:"Texto", icon:"󰊄", note:"Mensagem pessoal", size:[3,1], min:[1,1]}
]
var presets = ["Expressivo","Celeste","Pixel","Mínimo","Mídia","Sistema","Órbita"]
var clocks = ["Empilhado","Horizontal","Dividido","Analógico","Geométrico","Minimal"]
function spec(t) { return modules.find(m => m.type === t) }
function clone(v) { return JSON.parse(JSON.stringify(v)) }
function limit(v,lo,hi,fallback) { return typeof v === "number" && isFinite(v) ? Math.min(hi,Math.max(lo,v)) : fallback }
function item(t,x,y,w,h,style) {
    return {type:t,x:x,y:y,w:w,h:h,style:style || 0,role:t==="media"?2:t==="clock"?0:1,back:t!=="date",opacity:.94,
        shape:0, forecast:false, scale:1, align:1, font:0, bold:true, tracking:0, seconds:false,hour12:false,showDate:false,
        info:true, controls:false, progress:true, hideEmpty:false, enabled:true,text:"",avatar:"",metric:0}
}
function preset(index) {
    const c=(x,y,w,h,s)=>item("clock",x,y,w,h,s)
    const sets=[
        [c(0,0,3,3,4),item("date",0,3,3,1),item("system",3,0,3,2),item("status",6,0,2,2),item("media",3,2,5,2)],
        [item("calendar",0,0,3,3),c(3,0,3,2,2),item("system",6,0,2,3),item("status",0,3,3,1),item("media",3,3,5,1)],
        [c(0,0,4,3,0),item("date",0,3,4,1)],
        [c(1,1,6,2,5),item("date",2,3,4,1)],
        [item("media",0,0,5,3),c(5,0,3,3,3),item("spectrum",0,3,5,1),item("date",5,3,3,1)],
        [item("system",0,0,4,3),c(4,0,4,2,1),item("status",4,2,4,2),item("date",0,3,4,1)]
    ]
    const orbital = [
        Object.assign(item("weather",0,0,3,3), {shapeStyle:{name:"Pill",angle:0,palette:"secondary"}}),
        Object.assign(c(5,1,3,3,3), {seconds:true,showDate:true,shapeStyle:{name:"Cookie12Sided",palette:"secondary"}})
    ]
    const out = index === sets.length ? orbital : sets[index] || sets[0]
    if(index===2||index===3)out[0].back=false
    out.forEach((m,i)=>m.id="m"+(i+1))
    return {modules:out, background:"desktop",wall:"",dim:.52, fit:"cover",placement:1, gap:9, reduced:false, city:"",blur:0}
}
function fits(list,m,id) {
    return m.x>=0 && m.y>=0 && m.x+m.w<=columns && m.y+m.h<=rows && !list.some(n=>n.id!==id && n.x<m.x+m.w && m.x<n.x+n.w && n.y<m.y+m.h && m.y<n.y+n.h)
}
// On a full grid, exchange one neighbor with the old footprint when both fit.
function placement(list, id, next) {
    const old = list.find(m => m.id === id)
    if (!old) return null
    const moved = Object.assign({}, old, next)
    const rest = list.filter(m => m.id !== id)
    if (fits(rest, moved, "")) return list.map(m => m.id === id ? moved : m)
    if (old.w !== moved.w || old.h !== moved.h) return null
    const hit = rest.filter(m => m.x < moved.x + moved.w && moved.x < m.x + m.w &&
                                 m.y < moved.y + moved.h && moved.y < m.y + m.h)
    if (hit.length !== 1) return null
    const other = Object.assign({}, hit[0], {x: old.x, y: old.y})
    const fixed = rest.filter(m => m.id !== other.id)
    if (!fits(fixed, moved, "") || !fits([...fixed, moved], other, "")) return null
    return list.map(m => m.id === id ? moved : m.id === other.id ? other : m)
}
function vacant(list,m) {
    for(let y=0;y<=rows-m.h;y++)for(let x=0;x<=columns-m.w;x++){
        const pos=Object.assign({},m,{x,y})
        if(fits(list,pos,""))return pos
    }
    return null
}
function localImage(v) { return typeof v==="string" && v.startsWith("/") && !v.includes("/../") && /\.(png|jpe?g|webp|avif|jxl)$/i.test(v) ? v : "" }
function clean(raw) {
    if (!raw || !Array.isArray(raw.modules))return preset(0)
    const out=preset(0)
    out.modules=[]
    const layoutShape = Shapes.clean(raw.shapeStyle)
    if (Object.keys(layoutShape).length) out.shapeStyle = layoutShape
    out.background=["desktop","wall","solid","gradient"].includes(raw.background)?raw.background:"desktop"
    out.wall=localImage(raw.wall);out.city=String(raw.city||"").slice(0,80)
    out.dim=limit(raw.dim,0,.9,.52);out.blur=Math.round(limit(raw.blur,0,3,0))
    out.fit=raw.fit==="contain"?"contain":"cover";out.placement=Math.round(limit(raw.placement,0,2,1))
    out.gap=limit(raw.gap,2,20,9);out.reduced=raw.reduced===true
    for(const v of raw.modules.slice(0,32)){
        if(!v||!spec(v.type)||typeof v.id!=="string"||!/^m\d{1,8}$/.test(v.id)||out.modules.some(m=>m.id===v.id))continue
        const d=spec(v.type),m=item(v.type,0,0,0,0)
        m.id=v.id
        const widgetShape = Shapes.clean(v.shapeStyle)
        if (Object.keys(widgetShape).length) m.shapeStyle = widgetShape
        if(v.type==="spectrum" && Number.isInteger(v.spectrumStyle))m.spectrumStyle=limit(v.spectrumStyle,-1,4,-1)
        if (v.typography) m.typography = Styles.clean(v.typography)
        for(const [key,lo,hi,def] of [["x",0,7,0],["y",0,3,0],["w",d.min[0],8,d.size[0]],["h",d.min[1],4,d.size[1]],["style",0,5,0],["role",0,3,m.role],["shape",0,3,0],["font",0,2,0],["align",0,2,1],["metric",0,5,0],["tracking",-4,8,0]])m[key]=Math.round(limit(v[key],lo,hi,def))
        for(const key of ["back","bold","seconds","hour12","showDate","info","controls","progress","hideEmpty","enabled","forecast"])if(typeof v[key]==="boolean")m[key]=v[key]
        m.opacity=limit(v.opacity,.2,1,.94);m.scale=limit(v.scale,.6,1.5,1);m.text=String(v.text||"").slice(0,160);m.avatar=localImage(v.avatar)
        if(fits(out.modules,m,""))out.modules.push(m)
    }
    return out
}
