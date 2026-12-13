// Pure geometry and data contract. No Qt, desktop or external packages.
const assert=require('node:assert/strict'),vm=require('node:vm'),fs=require('node:fs')
function load(name,keys,context={}){
 const text=fs.readFileSync(__dirname+'/../quickshell/core/'+name+'.js','utf8').replace(/^\..*$/gm,'')
 return vm.runInNewContext(text+'\n;({'+keys+'})',context)
}
const G=load('Geometry','box,overlaps,clamp,union,interpolate,rectAt,corners')
const O=load('GestureOutline','profile,shape,runs',{G})
const Modules=load('GestureModules','catalog,get,reason')
const Osd=load('GestureOsd','buttons,valid,visible,measure,layout,localImage')
const P=load('GesturePlan','preset,stage,zone,plan,pose,regions,progress,distance,snap,validate,initial,normal,cells',{G,Modules,Outline:O,Osd})
const all=Object.assign(P.initial(),{profiles:Array.from({length:7},(_,i)=>P.preset(i))})
assert.equal(P.validate(all),all)
const zones=all.profiles[0].zones, z=zones[0]
for(const bad of [{edge:4},{start:98},{cmd:"echo"},{stages:[]},{stages:[{items:[{id:"unknown"}]}]},
 {stages:[{autoOpen:true,items:[{id:"session"}]}]},{stages:[{items:[{id:"volume",component:"bad"}]}]}]){
 Object.assign(zones,{0:{...z,...bad}})
 assert.throws(()=>P.validate(all))
}
zones[0]=z
function resolve(a){return P.regions({zones:a,defaults:{}},"A","Classic",1920,1080)}
const first={...z,id:'first',priority:1,start:50,end:55}
const overlap=resolve([z,first])
assert.equal(overlap.warnings.length,1)
assert.equal(overlap.zones[1].mask.length,2)
assert.equal(resolve([z,{...z,id:'blocked'}]).zones.length,1)
assert.equal(resolve([{...z,output:'B'},{...z,composition:'other'}]).zones.length,0)
assert.equal(resolve([{...z,unit:'px',start:0,end:23}]).zones[0].mask[0].h,23)
const cross=resolve([{...z,edge:0,start:0,end:100},{...first,start:0,end:10}])
assert(!G.overlaps(cross.zones[0].mask[0],cross.zones[1].mask[0]))
for(const m of Modules.catalog){
 assert.ok(fs.existsSync(__dirname+'/../quickshell/shell/gestures/'+m.component+'.qml'),m.component)
 assert.equal(Modules.get(m.id),m)
}
for(let edge=0;edge<4;edge++){
 const a=resolve([{...z,edge}]).zones[0],d=[0,0,0,0]
 const project=(order,source=[])=>P.plan({...a,order},1920,1080,d,source)
 const p=project('behind')
 const pos=(p,n,i=0)=>{
   const pose=P.pose(p,n),r=pose.parts[i].view
   return P.normal(edge,pose.rect.x+r.x+(edge===1?r.w:0),pose.rect.y+r.y+(edge===2?r.h:0))
 }
 const initial=pos(p,1)
 for(const f of [.01,.2,.5,.8,1,.5,.1,0]){
    assert(Math.abs(pos(p,1+f)-initial-p.stages[1].size*f)<.001)
    assert(Math.abs(pos(project('front'),1+f)-initial)<.001)
    assert(Math.abs(P.progress(p,P.distance(p,1+f),0)-1-f)<.001)
 }
 assert.equal(P.pose(project('replace'),2).parts[0].opacity,0)
 assert.equal(P.pose(p,2).parts[0].opacity,1)
 assert.equal(P.snap(p,a,1.2,1,0),1)
 assert.equal(P.snap(p,a,1.8,1,0),2)
 assert.equal(P.snap(p,a,1.2,1,900),2)
 assert.equal(P.snap(p,a,1.8,2,-900),1)
 assert.equal(P.progress(p,-2,30),0)
 assert(P.progress(p,900,30)<2.301)
 const src={e:edge,painted:true,start:0,end:1920,inner:0,kind:'continuous'}
 assert(project('behind',[src]).src)
 assert(!project('behind',[{...src,kind:'island'}]).src)
 assert(!project('behind',[{...src,painted:false}]).src)
}
console.log("Gesture plans, four orientations, reversals, priorities, roles and schema passed")

// Check actual viewports, including interpolated replacement, clipping in
// small outputs and the overshoot of a spring on return.
function inside(box,w,h){
    assert([box.x,box.y,box.w,box.h].every(Number.isFinite))
    assert(box.x>=-1e-7&&box.y>=-1e-7&&box.w>=0&&box.h>=0)
    assert(box.x+box.w<=w+1e-7&&box.y+box.h<=h+1e-7)
}
let outlines=0
function contour(p,n,blend=0){
    const f=P.pose(p,n),profile=f.outline
    const shape=O.shape(profile,f.rect.w,f.rect.h,G.corners(f.radius,-1),blend)
    const boxes=O.runs(shape,0,0,0)
    assert(!/NaN|Infinity|undefined/.test(shape.path))
    let end=0
    for(const seg of shape.segments||[]){
        assert(seg.x0>=end-1e-7 && seg.x1>=seg.x0 && seg.x1<=f.depth+1e-7)
        end=seg.x1
    }
    let covered=0
    for(const b of boxes){
        assert(b.w>0 && b.h>0)
        inside(b,Math.round(f.rect.w),Math.round(f.rect.h))
        const pos=p.v?b.x:b.y,size=p.v?b.w:b.h
        assert.equal(p.e===1||p.e===2?Math.round(f.depth)-pos-size:pos,covered)
        covered+=size
    }
    if(f.length>10)assert(Math.abs(covered-Math.round(f.depth))<=1)
    outlines++
    return {profile,shape,boxes}
}
let checked=0
function inspect(p,n){
    const frame=P.pose(p,n)
    inside(frame.rect,p.w,p.h)
    inside({...frame.rect,x:frame.rect.x-p.envelope.x,y:frame.rect.y-p.envelope.y},p.envelope.w,p.envelope.h)
    frame.parts.forEach(part=>{
        if(!part.opacity)return
        inside(part.view,frame.rect.w,frame.rect.h)
        for(const c of part.cells){
            inside(c,part.view.w,part.view.h)
            if(c.w>0&&c.h>0){
                assert(c.dx<=1e-7&&c.dy<=1e-7)
                assert(c.w<=c.width+c.dx+1e-7&&c.h<=c.height+c.dy+1e-7)
            }
        }
    })
    checked++
    return frame
}
for(const bad of [{junctionRadius:0},{junctionRadius:65},{stages:[{items:[{id:"volume",rim:37}]}]},{sizing:"other"},{growth:-1},{minSize:91,maxSize:90},{cornerMode:"bad"},{baseSize:999},{stackGap:-1},
    {stages:[{items:[{id:"session"}],sizeScale:0}]}]){
    const d=P.initial()
    Object.assign(d.profiles[0].zones[0],bad)
    assert.throws(()=>P.validate(d))
}
for(let edge=0;edge<4;edge++){
    const make=(stages,options={},w=1920,h=1080)=>{
        const zone={...z,edge,stages,...options}
        const region=P.regions({zones:[zone],defaults:{}},"A","Classic",w,h).zones[0]
        const p=P.plan(region,w,h,[33,7,8,31],[])
        inside(p.envelope,w,h)
        return p
    }
    const size=b=>edge%2?b.w:b.h
    const outer=(a,b)=>P.normal(edge,a.x-b.x,a.y-b.y)
    const standard=["volume","session","track","cpu","mic"].map(id=>P.stage(id))
    for(const sizing of ["outward","inward","uniform"])for(const order of ["behind","front"]){
        const p=make(standard,{sizing,order,baseSize:68,growth:14,stackGap:6,cornerMode:"scale"})
        for(let n=1;n<=5;n++){
            const f=inspect(p,n)
            const sorted=f.parts.map(a=>a.view).sort(outer)
            for(let j=0;j<n;j++){
                const rank=sizing==="inward"?j:n-j-1
                if(sizing!=="uniform")assert.equal(size(sorted[j]),68+14*rank)
            }
            for(let j=1;j<n;j++)assert(!G.overlaps(sorted[j-1],sorted[j]))
        }
        for(let k=1;k<=250;k+=2)contour(p,k/50)
        const {boxes,profile}=contour(p,5)
        const insets=Array.from(profile.rows,r=>r.top)
        const delta=insets[4]-insets[0]
        assert(sizing==="uniform"?delta===0:sizing==="outward"?delta>=56:delta<=-56)
        // Same tangent position, opposite ends. Only the large end accepts input.
        function hit(n){
            const x=edge===1||edge===2?profile.depth-n:n
            return boxes.some(b=>p.v?b.x<=x&&x<b.x+b.w&&b.y<=12:b.y<=x&&x<b.y+b.h&&b.x<=12)
        }
        assert.equal(hit(36),sizing!=="inward")
        assert.equal(hit(profile.depth-36),sizing!=="outward")
        const flat=contour(p,5,1).shape
        assert(flat.start===0 && flat.segments.every(seg=>seg.top===0&&seg.bottom===0))
        for(let k=-5;k<=260;k++)inspect(p,k/50)
        for(let k=250;k>=0;k--)inspect(p,k/50)
    }
    // A 418 px session next to a 300 px slider leaves a 59 px step on each
    // side. Probe positions where the old diagonal and the arcs disagree.
    const tall=[P.stage("volume"),{...P.stage("session"),length:418,sizeScale:99}]
    const classic=make(tall)
    const {boxes,shape}=contour(classic,2)
    const join=shape.segments[0]
    assert.equal(join.r,26)
    assert.equal(join.upper.run,26)
    assert.equal(join.lower.rise,26)
    assert.equal(shape.path.match(/A26 26 /g).length,4)
    function hits(n,t){
        if(edge===1||edge===2)n=shape.d-1-n
        const [x,y]=edge%2?[n,t]:[t,n]
        return boxes.some(b=>x>=b.x&&x<b.x+b.w&&y>=b.y&&y<b.y+b.h)
    }
    for(const flip of [false,true]){
        assert(hits(74,flip?409:8))
        assert(!hits(94,flip?367:50))
    }
    for(const junctionRadius of [1,18,30,64]){
        const stack=make(tall,{junctionRadius})
        for(const n of [1.12,1.33,1.61,1.92,2,1.42,1.08]){
            const {shape}=contour(stack,n),s=shape.segments[0]
            assert(s.r<=junctionRadius)
            // The chord ends on the circle. Shallow opposing arcs meet at
            // half-rise, full turns meet the perpendicular at zero offset.
            for(const turn of [s.upper,s.lower]){
                assert(Math.abs(Math.hypot(turn.run,s.r-turn.rise)-s.r)<1e-7)
                assert(Math.abs(turn.rise-Math.min(s.r,Math.abs(s.top-shape.start)/2))<1e-7)
            }
        }
    }
    const p=make(standard,{baseSize:60,growth:15,minSize:70,maxSize:100})
    assert.deepEqual(Array.from(inspect(p,5).parts,t=>size(t.view)),[70,85,100,100,100])
    const mixed=[P.stage("volume"),{...P.stage("session"),padding:0},
        {...P.stage("player","mic","temp","devices"),layout:"grid",order:"front",gap:36,padding:36},
        {...P.stage("track"),order:"replace",depth:50,length:88},
        {...P.stage("volume","mic","session"),order:"behind",sizeScale:125}]
    for(const [w,h] of [[1920,1080],[220,122],[68,48]]){
        const group=make(mixed,{stackGap:48},w,h)
        for(let k=0;k<=512;k++)inspect(group,k/100)
    }
    const custom=make([{items:[{id:"volume",rim:2}],padding:10,reveal:80},P.stage("session")])
    assert.equal(contour(custom,.35).profile.rows[0].top,8)
    const compact=make(mixed,{stackGap:10},376,326)
    for(let k=1;k<=500;k+=3)contour(compact,k/100)
    const grouped=make([P.stage("volume","mic","session")],{baseSize:72,growth:14})
    const sorted=inspect(grouped,1).parts[0].cells.sort(outer)
    assert(size(sorted[0])>size(sorted[1])&&size(sorted[1])>size(sorted[2]))
}
console.log("PASS",checked,"gesture frames including reversals, small screens, mixed stacks and clipping")
console.log("PASS",outlines,"animated gesture outlines and input masks on four edges")

// An OSD column is a single gesture item, including its optional image.
const buttons=Osd.buttons({})
assert.equal(buttons[2].id,"image")
assert.equal(Osd.measure({buttons},true).slots.length,5)
Object.assign(buttons[2],{source:"file:///tmp/My%20image%20%231.GIF",show:true,width:72,height:56,animate:true,background:false,gap:9})
assert(Osd.valid(buttons))
for(const invalid of [{id:"shell"},{id:"reboot"},{width:0},{height:999},{cmd:[]},{animate:1},
    {source:"https://example.org/test.gif"},{source:"file://host/path.png"},{source:"file:///a%00.png"}]){
    assert(!Osd.valid(buttons.map((b,i)=>i===2?{...b,...invalid}:b)))
}
const power={id:"session",buttons,spacing:9}
for(let edge=0;edge<4;edge++){
    const vertical=!!(edge%2)
    const raw=P.initial(),zone=raw.profiles[0].zones[0]
    Object.assign(zone,{edge,stages:[{items:[{id:"volume",moduleSize:78}]},{items:[{id:"cpu",show:false}]},{items:[power]}]})
    P.validate(raw)
    const region=resolve([zone]).zones[0]
    const p=P.plan(region,1920,1080,[8,8,8,8],[])
    assert.equal(p.stages.length,2)
    assert.equal(p.stages[0].size,78)
    assert.equal(p.stages[1].total,p.stages[0].size+p.stages[1].size+9)
    const f=inspect(p,2),cell=f.parts[1].cells[0],metrics=p.stages[1].items[0].strip
    const slots=Osd.layout(metrics,vertical,cell.w,cell.h,58)
    assert.equal(slots[2].width,72)
    assert.equal(slots[2].height,56)
    assert.equal(vertical?slots[3].y-slots[2].y-56:slots[3].x-slots[2].x-72,9)
    for(let k=1;k<=40;k++)contour(p,k/20)
    for(let mask=0;mask<64;mask++){
        const strip=Osd.measure({buttons:buttons.map((b,i)=>({...b,show:!!(mask&(1<<i))}))},vertical)
        for(const [w,h] of [[500,500],[64,240],[240,64],[40,42],[0,0]]){
            const boxes=Osd.layout(strip,vertical,w,h,58)
            let end=0
            for(const b of boxes){
                inside({x:b.x,y:b.y,w:b.width,h:b.height},w,h)
                assert((vertical?b.y:b.x)>=end-1e-7)
                end=vertical?b.y+b.height:b.x+b.width
            }
        }
    }
    zone.stages[0].items[0].show=false
    zone.stages[2].items=[{...power,buttons:buttons.map(b=>({...b,show:false}))}]
    assert.equal(resolve([zone]).zones.length,0)
    assert.equal(P.pose(P.plan(region,1920,1080,[0,0,0,0],[]),1).depth,0)
}
console.log("PASS OSD order, visibility, spacing, sizes, local media and all 64 button combinations on four edges")
