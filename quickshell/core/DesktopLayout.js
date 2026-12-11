.pragma library
.import "LockLayout.js" as L
.import "ShapeStyle.js" as Shapes

// Integer thousandths of the usable output size. Overlap is intentional; array order is stacking order.
var shortcut = {type:"shortcut",name:"Aplicativo",icon:"󰀻",note:"Atalho de aplicativo",size:[2,2],min:[1,1]}
var modules = L.modules.concat([shortcut])
var presets = ["Constelação","Essencial","Estúdio"]
function spec(type) { return modules.find(m => m.type === type) }
function frame(x,y,w,h) {
    w = Math.round(L.limit(w,36,1000,180))
    h = Math.round(L.limit(h,36,1000,200))
    return {x:Math.round(L.limit(x,0,1000-w,20)), y:Math.round(L.limit(y,0,1000-h,20)), w,h}
}
function item(type,index) {
    const m = L.item(type,0,0,2,2)
    return Object.assign(m,frame(50+(index%8)*32,70+(index%8)*38,
        type==="media"?380:195,type==="clock"||type==="weather"?295:170),
        {id:"m"+(index+1),locked:false,monitor:"",app:"",outline:false,shadow:false,tint:"",shapeStyle:{name:"rectangle"}})
}
function preset(index) {
    const parts = index===1 ? [["clock",70,64,240,310,"none",0],["date",70,382,240,95,"none"]] :
        index===2 ? [["system",45,60,270,300,"rectangle"],["calendar",750,50,200,300,"Arch"],["media",45,715,420,215,"rectangle"]] :
        [["weather",48,90,220,320,"Pill"],["clock",705,55,226,348,"Cookie12Sided",3],["media",55,680,392,244,"rectangle"],["spectrum",467,680,215,244,"rectangle"]]
    return {enabled:true,snap:false,gridStep:25,city:"",reduced:false,modules:parts.map((p,i)=>{
        const m=Object.assign(item(p[0],i),frame(p[1],p[2],p[3],p[4]))
        m.shapeStyle={name:p[5],palette:i===3?"secondary":"primary"}
        m.style=p[6]||0;m.controls=p[0]==="media";m.seconds=m.style===3
        return m
    })}
}
function clean(raw) {
    const result=preset(0)
    const style=Shapes.clean(raw?.shapeStyle)
    if(Object.keys(style).length)result.shapeStyle=style
    result.enabled=raw?.enabled===true
    result.snap=raw?.snap===true
    result.gridStep=Math.round(L.limit(raw?.gridStep,5,100,25))
    result.city=String(raw?.city||"").slice(0,80)
    result.modules=[]
    for(const v of (Array.isArray(raw?.modules)?raw.modules:[]).slice(0,32)){
        if(!v||!spec(v.type)||result.modules.some(m=>m.id===v.id))continue
        // Normalize visual properties with the shared renderer schema, independently of desktop placement.
        const shared=L.clean({modules:[Object.assign({},v,{type:v.type==="shortcut"?"text":v.type,x:0,y:0,w:8,h:4})]}).modules[0]
        if(!shared)continue
        result.modules.push(Object.assign(shared,frame(v.x,v.y,v.w,v.h),{type:v.type,locked:v.locked===true,
            monitor:String(v.monitor||"").slice(0,80),app:String(v.app||"").slice(0,220),
            spectrumStyle:Math.round(L.limit(v.spectrumStyle,-1,4,-1)),outline:v.outline===true,shadow:v.shadow===true,tint:/^#[0-9a-f]{6}$/i.test(v.tint)?v.tint:""}))
    }
    return result
}
