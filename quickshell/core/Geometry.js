.pragma library
// All lengths here are logical Wayland coordinates. Edge order is clockwise.
// Configuration is data only. Never resolve a component, command or path from it.
const presets = ["Classic Islands","Full-width","Floating","Integrated","Vertical","Zen","Hybrid"]
const kinds = ["islands","solid","float","integrated"]
const modes = ["off","decorative","reserved","integrated"]
const policies = ["always","fullscreen","auto","shortcut"]
const types = ["launcher","idle","files","music","play","spaces","clock","tasks","timer","tray","notices","center","settings","separator"]
const retired = ["resources","gpu","audio"]
const cornersOSD = ["topLeft","topRight","bottomLeft","bottomRight","manual"]
const surfaces = ["center","notices","banners","launcher","media","volume","clipboard","emoji","clock","audio","transfer","resources","files","monitor","settings","games"]
const anchors = ["center","notices","notices","launcher","music","center","launcher","launcher","clock","center","files","center","files","center","settings","launcher"]
const styles = ["auto","connected","island","floating","slide","popup","fade","instant","off"]
const roles = ["low","surface","high","primaryContainer","secondaryContainer","tertiaryContainer","variant","primary","secondary","tertiary","transparent"]
const motions = ["Expressive","Fluid","Snappy","Soft","Minimal","Reduced","Instant"]
const handoffs = ["auto","overlap","separate"]
const curves = ["cubic","smooth","quint","spring","linear"]
const clamp = (x,a,b)=>Math.max(a,Math.min(b,x))
const pick = (array,x,d)=>array.includes(x)?x:d
const str = x=>typeof x==="string" && !/[\x00-\x1f]/.test(x)?x.trim().slice(0,48):""
const num = (x,a,b,d)=>Number.isFinite(x)?clamp(Math.round(x),a,b):d
const tone = x=>typeof x==="string" && /^#[a-f0-9]{6}$/i.test(x)?x:pick(roles,x,undefined)
function timing(i) {
    return {name:motions[i],duration:[380,460,220,520,150,100,0][i],curve:curves[[3,1,2,0,0,4,4][i]],
        reveal:[38,36,16,25,0,0,0][i],opacity:35,collapse:74,corner:100,
        overshoot:i===0?7:0,stiffness:90,damping:75,origin:50,shape:i<4}
}
function motion(x,parent) {
    if(!x)return parent
    const m=parent||timing(0)
    const out=Object.assign({},m,{name:pick(motions,x.name,m.name),curve:pick(curves,x.curve,m.curve),shape:x.shape??m.shape})
    for(const [k,a,b] of [["duration",0,1100],["reveal",0,85],["opacity",5,100],["collapse",20,150],["corner",0,100],["overshoot",0,20],["stiffness",40,160],["damping",20,100],["origin",0,100]])
        out[k]=num(x[k],a,b,m[k])
    if (handoffs.includes(x.handoff)) out.handoff=x.handoff
    out.shape=out.shape===true
    return out
}
function paint(v) {
    const o={}
    for(const [k,a,b] of [["radius",0,80],["tl",0,80],["tr",0,80],["bl",0,80],["br",0,80],["alpha",0,100],["line",0,4],["spacing",0,32],["padding",0,32]])
        if(Number.isFinite(v[k]))o[k]=num(v[k],a,b,0)
    for(const k of ["tone","stroke"])if(tone(v[k]))o[k]=tone(v[k])
    if(v.motion)o.motion=motion(v.motion)
    return o
}
function part(x) {
    const a=Object.assign(paint(x),{output:str(x.output),pos:num(x.pos,0,100,50),length:num(x.length,0,8192,0),min:num(x.min,0,1024,0),max:num(x.max,0,8192,0),offset:num(x.offset,-2000,2000,0),workspace:num(x.workspace,0,99,0),visibility:pick(policies,x.visibility,"always")})
    return a
}
function moduleSpec(x) {
    const m=typeof x==="string"?{type:x}:x
    if(!types.includes(m.type))throw Error("Módulo inválido")
    return Object.assign(part(m),{type:m.type,always:m.always===true,expand:m.expand!==false,compact:!!m.compact,count:num(m.count,1,9,5),size:num(m.size,0,96,0)})
}
// Retire only bar entries, leaving detail surfaces, gesture modules and the
// saved source file alone. Do this before the bar measures or leases anything.
function retiredModule(m){return retired.includes(typeof m==="string"?m:m?.type)}
function group(x) {
    if(!Array.isArray(x.modules)||x.modules.length>24)throw Error("Grupo inválido")
    return Object.assign(part(x),{modules:x.modules.filter(m=>!retiredModule(m)).map(moduleSpec),size:num(x.size,0,100,0)})
}
function bar(x) {
    if(!Array.isArray(x.groups)||x.groups.length>12)throw Error("Barra inválida")
    return Object.assign(part(x),{groups:x.groups.map(group),kind:pick(kinds,x.kind,"islands"),edge:num(x.edge,0,3,0),
        size:num(x.size,32,100,40),gap:num(x.gap,0,80,6),margin:num(x.margin,0,160,0),inset:num(x.inset,0,160,0),reserve:x.reserve!==false})
}
function frame(v) {
    const x=v||{}
    return Object.assign(paint(x),{mode:pick(modes,x.mode,"off"),thickness:num(x.thickness,1,64,8),
        radius:num(x.radius,0,96,26),visibility:pick(policies,x.visibility,"fullscreen"),workspace:num(x.workspace,0,99,0)})
}
function popup(k,v) {
    const x=v||{}, d=anchors[surfaces.indexOf(k)]
    const cfg={style:pick(["settings","files","monitor"].includes(k)?styles.slice(0,-1):styles,x.style,"auto"),edge:num(x.edge,-1,3,-1),pos:num(x.pos,-1,100,-1),
        gap:num(x.gap,0,240,8),output:str(x.output),anchor:pick(types,x.anchor,d),motion:motion(x.motion)}
    if(k==="volume"){
        const positioned=cfg.edge>=0||cfg.pos>=0||["connected","island"].includes(cfg.style)
        cfg.volumeCorner=pick(cornersOSD,x.volumeCorner,positioned?"manual":"bottomRight")
    }
    return cfg
}
function clean(x) {
    if(x?.version!==1||!Array.isArray(x.bars)||x.bars.length>8||!x.bars.length)throw Error("Perfil inválido")
    const popups={}
    for(const k of surfaces)popups[k]=popup(k,x.popups?.[k])
    const bars=x.bars.map(bar)
    if(bars.reduce((n,b)=>n+b.groups.reduce((a,g)=>a+g.modules.length,0),0)>96)throw Error("Limite de 96 módulos")
    if(!bars.some(b=>b.groups.some(g=>g.modules.length))){
        // Even a legacy profile consisting entirely of meters can still open Controls.
        const i=x.bars.findIndex(b=>b.groups.some(g=>g.modules.some(retiredModule)))
        if(i<0)throw Error("Mantenha ao menos um módulo")
        const j=x.bars[i].groups.findIndex(g=>g.modules.some(retiredModule))
        bars[i].groups[j].modules=[moduleSpec("center")]
    }
    return {version:1,name:str(x.name)||"Aura",bars,frame:[0,1,2,3].map(i=>frame(x.frame?.[i])),popups,
        look:paint(x.look||{}),motion:motion(x.motion,timing(0))}
}
function preset(i) {
    const b={kind:["islands","solid","float","integrated","solid","islands","solid"][i],edge:i===4?3:0,
        inset:i===0||i===2||i===5?8:0,margin:i===0||i===2||i===5?10:0,size:i===4?52:40,groups:[
        {pos:0,modules:["launcher","idle","files","music","play"]},
        {pos:50,spacing:5,padding:6,modules:["spaces","clock","tasks"]},
        {pos:100,spacing:6,modules:["timer","tray","notices","center"]}]}
    const x={version:1,bars:[b],name:presets[i]}
    if(i===3)x.frame=[0,1,2,3].map(()=>({mode:"integrated"}))
    if(i===4)b.groups[0].modules=["launcher","files","music","idle"]
    if(i===5){b.groups=[{pos:50,modules:["launcher","spaces","clock","center"]}];b.reserve=false}
    if(i===6){
        b.groups[0].modules=["launcher","resources","idle","files"]
        x.bars.push({kind:"islands",edge:2,inset:12,reserve:false,tone:"secondaryContainer",groups:[{pos:50,modules:["music","play","clock"]}]})
        x.popups={media:{style:"island",edge:2}}
    }
    return clean(x)
}
function matches(x,o,ws){return (!x.output||x.output===o)&&(!x.workspace||x.workspace===ws)}
function shown(x,full,reveal){return x.visibility==="always"||reveal||(!full&&x.visibility==="fullscreen")}
function extent(x,base,room){return Math.min(room,Math.max(x.min,Math.min(x.max||room,x.length||base)))}
// Allocate every nonempty group a scrollable share before distributing slack.
// Positions remain ordered when the requested centers collide.
function pack(items,room,gap) {
    const sorted=items.filter(i=>i.natural>0).sort((a,b)=>a.pos-b.pos)
    const out=items.map(()=>({start:0,length:0}))
    gap=Math.max(0,Math.min(gap,Math.floor(room/(sorted.length*2+1))))
    let left=Math.max(0,room-gap*(sorted.length-1)),start=0
    const order=sorted.slice().sort((a,b)=>a.natural-b.natural)
    order.forEach((x,j)=>{
        const n=Math.min(x.natural,Math.floor(left/(order.length-j)))
        out[items.indexOf(x)].length=n
        left-=n
    })
    for(const x of sorted) {
        const r=out[items.indexOf(x)]
        r.start=clamp(Math.round((room-r.length)*x.pos/100)+x.offset,start,start+left)
        left-=r.start-start
        start=r.start+r.length+gap
    }
    return out
}
function plan(profile,output,w,h,ws,full,reveal) {
    const frames=profile.frame.map(f=>matches(f,output,ws)&&shown(f,full,reveal)&&f.mode!=="off"?f.thickness:0)
    const reserved=frames.map((n,i)=>profile.frame[i].mode==="decorative"?0:n)
    const depth=frames.slice(), lanes=[]
    profile.bars.forEach((b,index)=>{
        if(!matches(b,output,ws))return
        const e=b.edge,vertical=e%2===1, start=vertical?0:3,end=vertical?2:1
        const active=shown(b,full,reveal)
        const groups=b.groups.filter(g=>matches(g,output,ws)&&shown(g,full,reveal))
            .map(g=>Object.assign({},g,{modules:g.modules.filter(m=>matches(m,output,ws)&&shown(m,full,reveal))}))
            .filter(g=>g.modules.length)
        if(!active||!groups.length)return
        const max=vertical?w:h
        const inset=depth[e]+b.inset
        if(inset+b.size>max*.36)return
        const available=(vertical?h:w)-depth[start]-depth[end]-2*b.margin
        if(available<32)return
        const length=extent(b,available,available)
        const along=depth[start]+b.margin+clamp(Math.round((available-length)*b.pos/100)+b.offset,0,available-length)
        const {x,y}=box(e,along,inset,length,b.size,w,h)
        lanes.push({b,index,groups,e,x,y,vertical,length,inset})
        depth[e]=inset+b.size
        if(b.reserve&&b.visibility!=="auto"&&b.visibility!=="shortcut")reserved[e]=depth[e]
    })
    return {frames,reserved,depth,lanes}
}
function catalog(){return {presets,kinds,modes,policies,types,cornersOSD,surfaces,styles,roles,motions,curves,handoffs}}
function overlaps(a,b){return a.x<b.x+b.w&&a.x+a.w>b.x&&a.y<b.y+b.h&&a.y+a.h>b.y}
function box(e,t,n,length,size,W,H) {
    return e%2?{x:e===3?n:W-n-size,y:t,w:size,h:length}:{x:t,y:e===0?n:H-n-size,w:length,h:size}
}
// A join is a proof about a single painted interval, never the bounding box of a set of islands.
function place(cfg,W,H,w,h,homeX,homeY,layout,sources,occupied) {
    const d=layout.depth
    w=Math.max(1,Math.min(w,W-d[1]-d[3]-8))
    h=Math.max(1,Math.min(h,H-d[0]-d[2]-8))
    // Corner feedback is detached. Use the same available area, collision
    // handling and final fit as every other surface, on the routed output.
    const corner=cfg.volumeCorner && cfg.volumeCorner!=="manual" ? cfg.volumeCorner : ""
    const valid=corner?[]:sources.filter(s=>s.painted && (cfg.edge<0||s.e===cfg.edge))
    // An isolated anchor can orient a detached popup, but can never supply a seam.
    const origin=valid.find(s=>s.modules.includes(cfg.anchor))
    const wanted=cfg.style==="island"?"island":"continuous"
    const candidates=valid.filter(s=>s.kind===wanted && (!origin || s.e===origin.e))
    const match=candidates.find(s=>s.modules.includes(cfg.anchor))
    const a=match||(wanted==="continuous" && origin?.kind!=="island"
        ? candidates.find(s=>s.inner===d[s.e]):null)
    const e=corner?(corner.startsWith("top")?0:2):cfg.edge>=0?cfg.edge:(a?.e??origin?.e??layout.lanes?.[0]?.e??0)
    const vertical=e%2,span=vertical?H:W,L=vertical?h:w,D=vertical?w:h
    const lo=d[vertical?0:3]+4,hi=span-d[vertical?2:1]-L-4
    const home=vertical ? (origin ? Math.round((origin.centers?.[cfg.anchor]??origin.center)-L/2) : homeY) : homeX
    const ideal=cfg.pos>=0?Math.round((span-L-16)*cfg.pos/100)+8:home
    const canConnect=cfg.style==="connected"||cfg.style==="auto"
    if(a && (canConnect||cfg.style==="island") && a.end>a.start && a.inner===d[e]) {
        const island=a.kind==="island"
        const r=island?0:Math.min(18,Math.floor(L/6),Math.floor(D/4))
        const from=Math.max(island?0:lo,island?Math.max(a.before,a.end-L):a.start+r)
        const to=Math.min(island?span-L:hi,island?Math.min(a.after-L,a.start):a.end-L-r)
        const n=island?a.outer:a.inner
        const size=island?D+(a.inner-a.outer):D
        if(from<=to && (!island||a.end-a.start<=L) && size+n<=(vertical?W:H)-d[(e+2)%4]) {
            const t=clamp(cfg.pos<0&&match?Math.round((island?a.center:(a.centers?.[cfg.anchor]??a.center))-L/2):ideal,from,to)
            const bounds=box(e,t-r,n,L+2*r,size,W,H)
            if(!occupied.some(o=>overlaps(bounds,o)))return {bounds,e,r,source:a,body:box(e,t,n,L,size,W,H),island}
        }
    }
    // Independent fallback. Never carry over an old seam, notch, or anchor.
    let body=corner?{x:corner.endsWith("Left")?d[3]+cfg.gap:W-d[1]-cfg.gap-w,
        y:e===0?d[0]+cfg.gap:H-d[2]-cfg.gap-h,w,h}:cfg.edge<0&&cfg.pos<0&&(e===0||cfg.keepHome||!layout.lanes?.length && !origin)?{x:homeX,y:homeY,w,h}:box(e,clamp(ideal,lo,hi),d[e]+cfg.gap,L,D,W,H)
    function fit(b) {
        return {x:clamp(Math.round(b.x),d[3]+4,W-d[1]-w-4),y:clamp(Math.round(b.y),d[0]+4,H-d[2]-h-4),w,h}
    }
    body=fit(body)
    if(occupied.some(o=>overlaps(o,body))) {
        const alternatives=[]
        for(const o of occupied)alternatives.push({x:body.x,y:o.y+o.h+8},{x:body.x,y:o.y-h-8},{x:o.x-w-8,y:body.y},{x:o.x+o.w+8,y:body.y})
        body=alternatives.map(fit).find(b=>!occupied.some(o=>overlaps(o,b)))||body
    }
    return {bounds:body,body,e,r:0,source:null,island:false}
}
function interpolate(a,b,p){return a+(b-a)*p}
function curve(m,t) {
    if(t<=0||t>=1)return clamp(t,0,1)
    if(m.curve==="spring"){
        const f=m.stiffness/12, k=m.damping/12
        const f0=x=>1-Math.exp(-k*x)*(Math.cos(f*x)+k/f*Math.sin(f*x))
        return clamp(f0(t)/f0(1),0,1+m.overshoot/100)
    }
    if(m.curve==="smooth")return t*t*(3-2*t)
    if(m.curve==="linear")return t
    return 1-Math.pow(1-t,m.curve==="quint"?5:3)
}

// A transition is expressed in output coordinates, independent of either layer's origin.
function union(a,b) {
    const x=Math.floor(Math.min(a.x,b.x)),y=Math.floor(Math.min(a.y,b.y))
    return {x,y,w:Math.ceil(Math.max(a.x+a.w,b.x+b.w))-x,h:Math.ceil(Math.max(a.y+a.h,b.y+b.h))-y}
}
function rectAt(a,b,t) {
    return {x:interpolate(a.x,b.x,t),y:interpolate(a.y,b.y,t),w:interpolate(a.w,b.w,t),h:interpolate(a.h,b.h,t)}
}
function sameParent(a,b) {
    return !!a && !!b && a.e===b.e && a.inner===b.inner && a.kind===b.kind && a.start===b.start && a.end===b.end
}
function canMorph(from,to,mode,shared) {
    if (!from || mode==="separate" || from.mode==="separate" || from.output!==to.output || from.pinned || to.pinned) return false
    const overlap=overlaps(from.rect,to.rect)
    if(mode==="overlap" || from.mode==="overlap") return overlap
    return shared || overlap || (sameParent(from.anchor,to.anchor) && from.key===to.key)
}

// Clockwise corners, starting at top left. Only an actual join can square
// the pair at the near edge.
function corners(r,e,from,t) {
    const target=[0,1,2,3].map(i=>e===i || (e>=0 && (e+1)%4===i) ? 0 : r)
    return from ? target.map((n,i)=>interpolate(from[i],n,t)) : target
}
