.pragma library
.import "Geometry.js" as G
.import "GestureOutline.js" as Outline
.import "GestureModules.js" as Modules
.import "GestureOsd.js" as Osd

const presets=["Classic Session","Distributed","Gesture-only Zen","Media","Productivity","Gaming-safe","Empty"]
const defaults={dwell:70,exit:320,hysteresis:6,trigger:"pull",modifier:"none",approach:"any",scroll:"stage",
    activation:6,distance:0,velocity:780,threshold:50,release:50,resistance:18,stiffness:100,damping:100,
    collapse:"exit",timeout:5000,animation:"spring",game:"off",join:true,order:"behind",clickStage:1,
    sizing:"outward",baseSize:0,growth:12,minSize:56,maxSize:320,stackGap:0,junctionRadius:26,cornerMode:"inherit"}
const zoneKeys={thickness:4,priority:0,handle:false,enabled:true,unit:"%",start:36,end:64,edge:1,output:"",composition:""}
const stageKeys={sizeScale:100,depth:0,length:0,min:48,max:640,radius:32,tone:"low",layout:"auto",align:"center",
    padding:8,gap:6,reveal:0,autoOpen:false}
const itemKeys={moduleSize:0,spacing:null,rim:null,variant:"standard",show:true,weight:100,tone:"inherit",radius:20}
function item(id) { return {id} }
function stage(...ids) {
    return {items:ids.map(item),autoOpen:ids.length===1 && !!Modules.get(ids[0]).route}
}
function zone(id,edge=1,start=36,end=64,stages=[stage("volume"),stage("session")]) {
    return {id,edge,start,end,stages}
}
function preset(n=0) {
    const right=zone("session"), media=zone("sound",0,32,68,[stage("track"),Object.assign(stage("player"),{depth:96}),stage("spectrum"),stage("queue")])
    const apps=zone("apps",2,33,67,[stage("favorites"),stage("launcher"),Object.assign({},stage("catalog"),{order:"replace"}),stage("games")])
    const corner=Object.assign({},zone("system",2,94,100,[stage("center"),stage("settings")]),{priority:10,handle:true})
    const time=zone("today",0,2,24,[stage("clock"),stage("weather"),stage("calendar")])
    const rail=zone("desktop",3,22,78,[stage("spaces"),stage("tasks"),stage("favorites"),stage("files")])
    const notes=zone("alerts",1,5,22,[stage("alerts"),stage("notices")])
    const desk=[Object.assign({},right,{stages:[stage("volume"),stage("devices","mic"),stage("session"),stage("center"),stage("settings")]}),notes,time,media,apps,rail,corner]
    const zones=[[right],desk,desk,[media],[apps,time,corner,zone("paste",1,30,70,[stage("clipboard"),stage("emoji")]),rail],
        [Object.assign({},zone("level",1,43,57,[stage("volume")]),{trigger:"drag",modifier:"shift",scroll:"volume",thickness:2})],[]][n]
    return {name:presets[n],policy:"monitor",defaults:{},zones,zen:n===2}
}
function initial(){return {version:1,enabled:false,active:0,profiles:[preset()]}}
function resolved(profile,z){return Object.assign({},defaults,zoneKeys,profile.defaults,z)}
const choices={sizing:["uniform","outward","inward"],cornerMode:["inherit","scale"],
    unit:["%","px"],trigger:["pull","hover","click","drag"],modifier:["none","shift","ctrl","super"],
    approach:["any","normal","positive","negative"],scroll:["stage","volume","workspace","media","none"],
    order:["behind","front","replace"],collapse:["exit","compact","outside","manual","idle"],animation:["spring","ease","instant"],
    game:["off","manual","shift","volume","allow"],tone:["inherit","low","surface","high","primaryContainer","secondaryContainer","tertiaryContainer"],
    layout:["auto","row","column","grid"],align:["start","center","end"],variant:["compact","standard","expanded"]}
const bounds={moduleSize:[0,320],spacing:[0,48],baseSize:[0,320],growth:[0,64],minSize:[40,320],maxSize:[40,640],stackGap:[0,48],junctionRadius:[1,64],sizeScale:[50,200],
    edge:[0,3],thickness:[1,32],start:[0,32768],end:[1,32768],priority:[-100,100],dwell:[0,2500],exit:[0,5000],
    hysteresis:[0,24],activation:[1,36],distance:[0,1000],velocity:[0,5000],threshold:[5,95],release:[5,95],
    resistance:[0,60],stiffness:[30,180],damping:[40,140],timeout:[500,60000],clickStage:[1,12],
    depth:[0,640],length:[0,1600],min:[40,640],max:[40,640],radius:[0,100],padding:[0,36],rim:[0,36],gap:[0,36],reveal:[0,90],weight:[25,400]}
function check(ok,msg){if(!ok)throw Error("Gestos · "+msg)}
function name(v){return typeof v==="string" && v.length<=64 && !/[\x00-\x1f]/.test(v)}
function record(v,fields,extra=[]) {
    check(v && typeof v==="object" && !Array.isArray(v),"objeto inválido")
    for (const k of Object.keys(v)) {
        if(extra.includes(k))continue
        check(Object.prototype.hasOwnProperty.call(fields,k),"campo inválido "+k)
        const x=v[k], b=bounds[k]
        check(b ? Number.isInteger(x)&&x>=b[0]&&x<=b[1] : choices[k] ? choices[k].includes(x) :
            typeof fields[k]==="boolean" ? typeof x==="boolean" : name(x),k)
    }
}
function list(a,min,max){check(Array.isArray(a)&&a.length>=min&&a.length<=max,"lista "+min+"–"+max);return a}
function unique(a,k){check(new Set(a.map(t=>t[k])).size===a.length,"nome repetido")}
function validate(data){
    record(data,{enabled:false},["active","profiles","version"])
    check(data.version===1 && typeof data.enabled==="boolean","versão")
    const profiles=list(data.profiles,1,16)
    check(Number.isInteger(data.active)&&!!profiles[data.active],"perfil ativo")
    for(const p of profiles) {
        record(p,{name:"",zen:false},["defaults","policy","zones"])
        check(name(p.name)&&p.name.trim()&&["monitor","edge","multiple","replace"].includes(p.policy),"perfil")
        record(p.defaults,defaults)
        check((p.defaults.minSize??defaults.minSize)<=(p.defaults.maxSize??defaults.maxSize),"limites do perfil")
        for(const z of list(p.zones,0,32)){
            record(z,Object.assign({},zoneKeys,defaults,{id:""}),["stages"])
            const a=resolved(p,z)
            check(a.minSize<=a.maxSize,"limites da região")
            check(name(z.id)&&z.id.trim()&&a.start<a.end&&(a.unit==="px"||a.end<=100),"região "+z.id)
            for(const s of list(z.stages,1,12)){
                record(s,Object.assign({},stageKeys,{order:"",distance:0,threshold:50,release:50}),["items"])
                check((s.min??48)<=(s.max??640),"limites")
                const group=[]
                for(const m of list(s.items,1,8)){
                    record(m,Object.assign({},itemKeys,{id:""}),m.id==="session"?["buttons"]:[])
                    if(m.buttons!==undefined)check(Osd.valid(m.buttons),"controles do OSD")
                    const why=Modules.reason(group,m.id,a.edge)
                    check(!why,why)
                    check(Modules.get(m.id).variants.includes(m.variant||"standard"),"variante")
                    group.push(m)
                }
                check(!s.autoOpen || (group.length===1&&Modules.get(group[0].id).route),"destino ambíguo")
            }
        }
        unique(p.zones,"id")
    }
    unique(profiles,"name")
    return data
}
// Resolve precedence in physical screen space, including perpendicular corners.
function subtract(a,b) {
    if(!G.overlaps(a,b))return [a]
    const x=Math.max(a.x,b.x),y=Math.max(a.y,b.y),r=Math.min(a.x+a.w,b.x+b.w),d=Math.min(a.y+a.h,b.y+b.h)
    return [Object.assign({},a,{h:y-a.y}),Object.assign({},a,{y:d,h:a.y+a.h-d}),{x:a.x,y,w:x-a.x,h:d-y},{x:r,y,w:a.x+a.w-r,h:d-y}].filter(v=>v.w>0&&v.h>0)
}
function regions(p,output,composition,w,h,game=false) {
    const zones=[],warnings=[],seen=[]
    const candidates=p.zones.map(z=>resolved(p,z)).filter(z=>z.enabled&&(!z.output||output===z.output)&&(!z.composition||z.composition===composition))
    for(let z of candidates.sort((a,b)=>b.priority-a.priority)){
        // A disabled step consumes neither pointer travel nor an input band.
        const first=z.stages.find(s=>s.items.some(Osd.visible))
        if(!first)continue
        if(game){
            if(z.game==="off")continue
            if(z.game==="volume"){
                if(!first.items.some(m=>m.show!==false&&m.id==="volume"))continue
                z=Object.assign({},z,{stages:[stage("volume")],scroll:"volume"})
            }
            if(z.game==="manual")z=Object.assign({},z,{trigger:z.trigger==="hover"?"click":z.trigger==="pull"?"drag":z.trigger})
            if(z.game==="shift")z=Object.assign({},z,{modifier:"shift"})
        }
        const span=z.edge%2?h:w,k=z.unit==="%"?span/100:1
        const start=Math.round(z.start*k),end=Math.min(span,Math.round(z.end*k))
        if(start>=end){warnings.push(z.id+" · fora do monitor");continue}
        const rect=G.box(z.edge,start,0,end-start,z.thickness,w,h)
        let mask=[rect]
        for(const prior of seen)if(G.overlaps(prior.rect,rect)){
            mask=mask.flatMap(r=>subtract(r,prior.rect))
            warnings.push(z.id+" · "+(mask.length?"recortada por ":"bloqueada por ")+prior.id)
        }
        seen.push({rect,id:z.id})
        if(mask.length)zones.push(Object.assign({},z,{rect,mask,center:(start+end)/2}))
    }
    return {zones,warnings}
}
// Each snap is a complete layout. Indices identify the same Loader through
// reordering, while rank is physical, independent of insertion chronology.
function stack(z,stages,order,span) {
    const ranked=z.sizing==="inward"?order.slice().reverse():order
    const parts=[]
    let prior=0,along=0
    for(const i of ranked){
        const s=stages[i],tracks=[]
        const gap=Math.min(s.gap,s.max/(2*s.tracks))
        const gaps=gap*(s.tracks-1)
        const preferred=z.sizing==="uniform"?s.preferred:z.baseSize||s.preferred
        const requested=s.depth?Math.max(1,s.depth-gaps)/s.tracks:preferred
        // Track 0 is left/top. Its physical position depends on the edge.
        const reverse=(z.edge===0||z.edge===3)!==(z.sizing==="inward")
        for(let j=0;j<s.tracks;j++){
            const k=reverse?s.tracks-1-j:j
            const want=s.sizes[k]
            let size=want.explicit || Math.max(requested*s.sizeScale/100,want.minimum)
            if(z.sizing!=="uniform"){
                size=G.clamp(want.explicit||Math.max(size,prior?prior+z.growth:0),z.minSize,z.maxSize)
                // A manual stage limit also changes where the next rank starts.
                size=G.clamp(size,(s.min-gaps)/s.tracks,(s.max-gaps)/s.tracks)
                prior=size
            }
            tracks[k]=size
        }
        const size=G.clamp(tracks.reduce((a,b)=>a+b,0)+gaps,s.min,s.max)
        // Increase the cross-axis span as well, without stretching controls.
        if(along && !s.fitted && z.sizing!=="uniform")along+=2*z.growth
        along=Math.min(span,Math.max(s.along,along))
        // Let a shortened power strip taper back in. Neighbouring stages
        // still own their full spans and the shared outline follows the cells.
        parts[i]={size,tracks,along:s.fitted?s.along:along}
    }
    let total=0
    for(let j=order.length-1;j>=0;j--){
        const part=parts[order[j]]
        if(total){
            const later=stages[Math.max(order[j],order[j+1])]
            total+=later.items[0].spacing??z.stackGap
        }
        part.offset=total
        total+=part.size
        if(z.sizing==="uniform" && !stages[order[j]].fitted)part.along=along
    }
    return {parts,total,length:along}
}
// Compute layout and cell endpoints only when the configuration or output changes.
function plan(z,w,h,depth,sources) {
    const e=z.edge,v=e%2,span=v?h:w,normal=v?w:h
    const lo=G.clamp(depth[v?0:3]+4,0,span),hi=G.clamp(span-depth[v?2:1]-4,lo,span)
    const stages=[],order=[]
    let preceding=[]
    for(const [sourceIndex,raw] of z.stages.entries()){
        const s=Object.assign({},stageKeys,raw)
        const items=s.items.filter(Osd.visible).map(x=>Object.assign({},itemKeys,x,{cap:Modules.get(x.id)}))
        if(!items.length)continue
        const scale=m=>m.variant==="expanded"?1.32:m.variant==="compact"?.8:1
        const columns=s.layout==="row"?items.length:s.layout==="column"?1:s.layout==="grid"?Math.ceil(Math.sqrt(items.length)):v?items.length:1
        const rows=Math.ceil(items.length/columns)
        const preferred=Math.max(...items.map(m=>m.cap.depth*scale(m)))
        const sizes=[],tracks=v?columns:rows
        const fitted=items.length===1 && !!items[0].buttons
        let length=fitted?0:s.length||Math.max(...items.map(m=>m.cap.length*scale(m)))
        for(const [index,m] of items.entries()){
            const k=v?index%columns:Math.floor(index/columns)
            const size=sizes[k]??{explicit:0,minimum:0}
            size.explicit=Math.max(size.explicit,m.moduleSize)
            if(m.id==="session"){
                m.strip=Osd.measure(m,!!v)
                if(m.strip.custom){
                    // cells() caps outer padding at a fifth of either dimension.
                    const fit=s.align==="center"?1:.86
                    const across=m.strip.cross/fit,along=(m.strip.along+m.strip.gaps)/fit
                    // A rectangular image at either tip must clear the rounded
                    // cap even when this stage normally has no padding.
                    const slots=m.strip.slots
                    if(fitted && (slots[0].button.id==="image" || slots[slots.length-1].button.id==="image"))
                        s.padding=Math.max(s.padding,Math.ceil(.3*Math.min(s.radius,across/2,along/2)))
                    const pad=Math.min(s.padding,across/3,along/3)
                    const count=v?rows:columns
                    size.minimum=Math.max(size.minimum,across+2*pad)
                    length=Math.max(length,along*count+(count-1)*s.gap+2*pad)
                }
            }
            sizes[k]=size
        }
        const along=Math.min(hi-lo,Math.max(80,length))
        const i=stages.length,op=i?(s.order||z.order):"replace"
        if(op==="replace"){preceding=[];order.length=0}
        for(const item of items)item.preceding=preceding
        preceding=preceding.concat(items.map(m=>m.id))
        if(op==="front")order.unshift(i)
        else order.push(i)
        Object.assign(s,{items,order:op,columns,rows,along,preferred,tracks,sizes,fitted,sourceIndex})
        stages.push(s)
        Object.assign(s,stack(z,stages,order,hi-lo))
    }
    // Studio can keep editing an entirely disabled stack.
    if(!stages.length)return {e,v,stages,travel:0,room:0,envelope:z.rect,w,h}
    const maxL=Math.max(...stages.map(s=>s.length))
    const c=G.clamp(z.center,lo+maxL/2,hi-maxL/2)
    const src=z.join?sources.find(a=>a.e===e&&a.kind==="continuous"&&a.painted&&a.start+16<=c-maxL/2&&a.end-16>=c+maxL/2&&a.inner===depth[e]):null
    const inset=G.clamp(src?src.inner:depth[e]+(depth[e]?6:0),0,normal)
    const room=Math.max(0,normal-inset-depth[(e+2)%4]-12)
    let max=0,travel=0
    for(const [i,s] of stages.entries()){
        const ratio=Math.min(1,room/s.total)
        s.total*=ratio
        max=Math.max(max,s.total)
        s.parts.forEach((part,j)=>{
            part.size*=ratio
            part.offset*=ratio
            const spec=stages[j]
            part.scale=z.cornerMode==="scale"?part.size/(spec.tracks*(z.baseSize||spec.preferred)):1
            part.cells=cells(spec,v?part.size:part.along,v?part.along:part.size,v,part.tracks)
        })
        s.size=s.parts[i].size
        s.baseRadius=s.radius
        s.radius*=s.parts[i].scale
        s.distance=s.distance||z.distance||Math.max(44,s.total-(s.order==="replace"?0:stages[i-1].total))
        travel+=s.distance;s.stop=travel
    }
    const wing=src?16:0
    const body=G.box(e,c-maxL/2-wing,inset,maxL+2*wing,Math.min(normal-inset,Math.max(max,travel)+12),w,h)
    return {e,v,stages,travel,src,inset,c,room,junctionRadius:z.junctionRadius,envelope:intersect(G.union(z.rect,body),w,h),w,h}
}
function distance(p,n) {
    const i=Math.floor(n)
    return (p.stages[i-1]?.stop||0)+(p.stages[i]?.distance||0)*(n-i)
}
function progress(p,d,resistance) {
    if(d<0)return 0
    const i=p.stages.findIndex(s=>s.stop>=d)
    if(i<0)return p.stages.length+resistance/100*(1-Math.exp((p.travel-d)/90))
    return i+1-(p.stages[i].stop-d)/p.stages[i].distance
}
function snap(p,z,n,start,speed) {
    if(n>=p.stages.length)return p.stages.length
    const i=Math.floor(n),s=p.stages[i]
    if(z.velocity&&Math.abs(speed)>=z.velocity)return speed>0?i+1:i
    const point=start>i?100-(s.release??z.release):(s.threshold??z.threshold)
    return i+(n-i>=point/100?1:0)
}
function normal(edge,x,y){return [y,-x,-y,x][edge]}
// A viewport is always inside its parent, even at zero progress. Keep a
// separate content origin so a partial reveal cannot reflow text or controls.
function intersect(r,w,h) {
    const x=G.clamp(r.x,0,w),y=G.clamp(r.y,0,h)
    return {x,y,w:G.clamp(r.x+r.w-x,0,w-x),h:G.clamp(r.y+r.h-y,0,h-y)}
}
function pose(p,n) {
    if(!p.stages.length)return {rect:{x:0,y:0,w:0,h:0},parts:[],length:0,depth:0,radius:0,i:0,f:0,outline:null}
    const count=p.stages.length,limit=G.clamp(n,0,count)
    const i=Math.max(0,Math.ceil(limit)-1),s=p.stages[i],prev=p.stages[i-1],f=limit-i
    const extra=G.clamp((n-count)*30,0,10)
    const depth=G.clamp(G.interpolate(prev?.total||0,s.total,f)+extra,0,p.room)
    const length=G.interpolate(prev?.length??s.length,s.length,f)
    const radius=Math.min(G.interpolate(prev?.radius??s.radius,s.radius,f),depth/2,length/2)
    const rect=G.box(p.e,p.c-length/2,p.inset,length,depth,p.w,p.h)
    const parts=[]
    for(let j=0;j<=i;j++){
        const old=prev?.parts[j],next=s.parts[j]
        const opacity=j===i?G.clamp((f-s.reveal/100)/(1-s.reveal/100),0,1):next?1:1-f
        if((!opacity && (j!==i || !f))||(!old&&!next)){parts.push({opacity:0});continue}
        const a=old||next,b=next||old
        const size=G.interpolate(a.size,b.size,f),along=G.interpolate(a.along,b.along,f)
        const offset=j===i&&s.order==="behind"?(f-1)*size:
            j===i&&s.order==="front"?G.interpolate(prev.total,b.offset,f):G.interpolate(a.offset,b.offset,f)
        const raw=G.box(p.e,(length-along)/2,offset,along,size,rect.w,rect.h)
        const view=intersect(raw,rect.w,rect.h)
        parts.push({opacity,view,scale:G.interpolate(a.scale,b.scale,f),cells:b.cells.map((cell,k)=>{
            const r=old&&next?G.rectAt(a.cells[k],cell,f):cell
            const x=raw.x-view.x+r.x,y=raw.y-view.y+r.y
            const box=intersect({x,y,w:r.w,h:r.h},view.w,view.h)
            return Object.assign(box,{dx:x-box.x,dy:y-box.y,width:r.w,height:r.h})
        })})
    }
    // Publish one snapshot. A Studio edit can otherwise pair old cells with
    // the new stage order while QML is updating dependent bindings.
    const frame={rect,parts,length,depth,radius,i,f}
    frame.outline=depth>0?Outline.profile(p,frame):null
    return frame
}
// Shrink spacing before allocating tracks. A minimum cell width of one
// pixel after subdivision would force the last cell outside tiny parents.
function axis(extent,count,pad,gap,weights,linear) {
    const free=extent-2*pad
    const gaps=weights.slice(1).map((_,i)=>Math.min(linear?.[i+1].spacing??gap,free/(2*count)))
    const budget=free-gaps.reduce((a,b)=>a+b,0),sum=weights.reduce((a,b)=>a+b,0)
    let start=pad
    return weights.map((weight,i)=>{
        const size=budget*weight/sum,slot={start,size}
        start+=size+(gaps[i]||0)
        return slot
    })
}
function cells(s,w,h,vertical,tracks) {
    const pad=Math.min(s.padding,w/5,h/5),fit=s.align==="center"?1:.86
    function weights(count,normal,linear){
        return Array.from({length:count},(_,i)=>(normal?tracks[i]:1)*(linear?s.items[i].weight:1))
    }
    const cols=axis(w,s.columns,pad,s.gap,weights(s.columns,vertical,s.rows===1),s.rows===1?s.items:null)
    const rows=axis(h,s.rows,pad,s.gap,weights(s.rows,!vertical,s.columns===1),s.columns===1?s.items:null)
    return s.items.map((m,i)=>{
        const col=cols[i%s.columns],row=rows[Math.floor(i/s.columns)]
        const shift=s.align==="end"?1-fit:0
        return intersect({x:col.start+shift*col.size,y:row.start+shift*row.size,w:col.size*fit,h:row.size*fit},w,h)
    })
}
