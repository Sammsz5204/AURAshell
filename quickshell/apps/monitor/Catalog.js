.pragma library

const pages = ["Visão geral","CPU","Memória","GPU","Discos","Rede","Processos","Sensores","Sistema","Gravações","Studio","Preferências"]
const icons = ["󰕮","󰻠","󰍛","󰢮","󰋊","󰖩","󰓩","󰔏","󰍹","󰻃","󰙀","󰒓"]
const graphs = ["Área","Linha","Barras","Histograma","Anel","Medidor","Número","Miniatura","Núcleos","Duplo"]
const rates = [500,1000,2000,5000]
const windows = [15,30,60,120,300]
const info = {
    cpu:["CPU","%","basic","cpu"],temp:["CPU térmica","°C","basic","cpu"],
    memory:["Memória","%","basic","memory"],ramFree:["Disponível","MiB","ram","memory"],
    swap:["Swap","%","ram","memory"],pressure:["Pressão · 10 s","%","ram","memory"],
    gpu:["GPU","%","gpu","gpu"],gtemp:["GPU térmica","°C","gpu","gpu"],
    gclock:["Clock GPU","MHz","gpu","gpu"],vram:["VRAM","%","gpu","gpu"],
    gtt:["GTT","%","gpu","gpu"],power:["Potência GPU","W","gpu","gpu"],
    memBusy:["Atividade VRAM","%","gpu","gpu"],disk:["Volume /","%","basic","storage"],
    read:["Leitura","MiB/s","storage","storage"],write:["Escrita","MiB/s","storage","storage"],
    rx:["Recebido","MiB/s","net","network"],tx:["Enviado","MiB/s","net","network"],
    auraCpu:["Aura · CPU¹","%","aura","bench"],auraRam:["Aura · RSS","MiB","aura","bench"],
    procCpu:["CPU¹","%","processes","processes"],procMem:["RSS","MiB","processes","processes"]
}
const keys=Object.keys(info).filter(k=>!k.startsWith("proc"))
function meta(k,sensors,labels) {
    if(info[k])return info[k]
    const s=sensors?.find(v=>v.key===k)
    return [labels?.[k] || (s?s.chip+" · "+s.label:k)," "+(s?.unit||""),"sensors","sensors"]
}
function fmt(v,unit="",n=1) {
    return typeof v==="number" && isFinite(v)?v.toFixed(n)+(unit && unit!=="%"?" ":"")+unit:"—"
}
function item(key,graph=0,w=1,h=1,color=0,pair="") {
    return {key,graph,w,h,color,pair,label:"",radius:21,alpha:100,font:26,precision:1,
            rate:0,span:0,hidden:false,animate:true,shape:0,mono:false}
}
const presets={
    Hardware:[item("cpu",0,2,2),item("memory",4,2,2,1),item("gpu",1,2,1,2),item("temp",5,1,1,1),
              item("disk",4),item("rx",9,2,1,0,"tx"),item("read",9,2,1,2,"write")],
    Minimal:[item("cpu",7,2,1),item("memory",7,2,1,1),item("gpu",7,2,1,2),item("temp",5,2)],
    Gaming:[item("gpu",0,2,2,2),item("cpu",8,2,2),item("vram",4,2,1,1),item("gtemp",1,2),item("gclock",2,2),item("memory",7,2,1,1)],
    Development:[item("cpu",8,2,2),item("memory",0,2,2,1),item("swap",5),item("pressure",2),item("write",9,2,1,2,"read")],
    Processes:[item("auraCpu",1,2,2),item("auraRam",0,2,2,1),item("cpu",8,2,1),item("ramFree",7,2,1,2)],
    "Full telemetry":keys.map((k,i)=>item(k,i%4,2,1,i%3))
}
function validKey(k){
    return keys.includes(k) || (typeof k==="string" && /^[\w.-]{1,50}\/hwmon\d+\/[\w]+$|^thermal_zone\d+$/.test(k))
}
function decode(layout){
    if(layout?.version!==1 || typeof layout.name!=="string" || !layout.name.trim() || layout.name.length>40
       || !Array.isArray(layout.modules) || !layout.modules.length || layout.modules.length>32)return null
    const modules=[]
    for(const m of layout.modules){
        if(!validKey(m?.key))return null
        const v=item(m.key)
        for(const [key,min,max] of [["w",1,4],["h",1,3],["graph",0,9],["shape",0,2],["color",0,3],["radius",0,46],
                                     ["alpha",0,100],["font",14,48],["precision",0,3]]){
            if(Number.isInteger(m[key]))v[key]=Math.max(min,Math.min(m[key],max))
        }
        for(const key of ["hidden","animate","mono"])if(typeof m[key]==="boolean")v[key]=m[key]
        if(rates.includes(m.rate))v.rate=m.rate
        if(windows.includes(m.span))v.span=m.span
        if(typeof m.label==="string")v.label=m.label.slice(0,48)
        if(keys.includes(m.pair) && info[m.pair][1]===info[m.key]?.[1])v.pair=m.pair
        if(v.graph===9 && !v.pair)v.graph=0
        if(v.graph===8)v.key="cpu"
        modules.push(v)
    }
    return {version:1,name:layout.name.trim(),modules}
}
function pack(modules,cols,edit){
    const used=new Set(),rects=[]
    let rows=0
    for(const m of modules){
        if(!edit && m.hidden){rects.push(null);continue}
        const w=Math.min(cols,m.w),h=m.h
        let index=0
        function fit(){
            if(index%cols+w>cols)return false
            for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(used.has(index+y*cols+x))return false
            return true
        }
        while(!fit())index++
        for(let y=0;y<h;y++)for(let x=0;x<w;x++)used.add(index+y*cols+x)
        const row=Math.floor(index/cols)
        rows=Math.max(rows,row+h)
        rects.push({x:index%cols,y:row,w,h})
    }
    return {rects,rows}
}
