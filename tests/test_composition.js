// Optional developer check, no Node runtime dependency for the shell.
const assert = require('node:assert/strict')
const fs = require('node:fs'), path=require('node:path'),vm=require('node:vm')
const src=fs.readFileSync(path.join(__dirname,'../quickshell/core/Geometry.js'),'utf8')
const G=vm.runInNewContext(src.replace(/^\.pragma library/,'')+
    '\n;({catalog,clean,plan,preset,pack,place,popup,timing,curve,interpolate,union,rectAt,canMorph})')
const classic=G.preset(0)
function plan(p,screen='A',ws=1,full=false,wake=false){return G.plan(p,screen,1920,1080,ws,full,wake)}
assert.equal(plan(classic).reserved.join(','),'48,0,0,0')
assert.equal(plan(G.preset(3)).reserved.join(','),'48,8,8,8')
assert.equal(plan(G.preset(6)).lanes.length,2)
assert.equal(classic.bars[0].groups[1].modules.map(m=>m.type).join(','),'spaces,clock,tasks')
for(let i=0;i<7;i++){
 const s=G.preset(i)
 const plain=v=>JSON.parse(JSON.stringify(v))
 assert.deepEqual(plain(G.clean(plain(s))),plain(s))
}
// Old bar entries must not start delegates or leave phantom groups. Their
// detail surfaces and explicit manual placement are still valid.
const retired=['resources','gpu','audio']
for(let i=0;i<7;i++){
 const profile=G.preset(i)
 assert(!profile.bars.some(b=>b.groups.some(g=>g.modules.some(m=>retired.includes(m.type)))))
 for(const [width,height] of [[1920,1080],[850,480],[238,164]]){
  const layout=G.plan(profile,'A',width,height,1,false,true),d=layout.depth
  for(const corner of ['topLeft','topRight','bottomLeft','bottomRight']){
   const cfg=G.popup('volume',{volumeCorner:corner,gap:10})
   const fit=G.place(cfg,width,height,246,54,0,0,layout,[],[])
   assert(!fit.source && fit.r===0)
   const {x,y,w,h}=fit.body
   assert(x>=d[3] && y>=d[0] && x+w<=width-d[1] && y+h<=height-d[2])
   if(width>300){
    assert.equal(x,corner.endsWith('Left')?d[3]+10:width-d[1]-10-w)
    assert.equal(y,corner.startsWith('top')?d[0]+10:height-d[2]-10-h)
   }
  }
 }
}
const legacy=G.clean({version:1,bars:[{groups:[{modules:['resources',{type:'gpu'}]},{modules:['audio','clock']}]}],
 popups:{volume:{style:'auto',edge:-1,pos:-1,anchor:'audio'},audio:{style:'off'}}})
assert.equal(plan(legacy).lanes[0].groups.length,1)
assert.equal(plan(legacy).lanes[0].groups[0].modules[0].type,'clock')
assert.equal(legacy.popups.volume.volumeCorner,'bottomRight')
assert.equal(legacy.popups.audio.style,'off')
assert.equal(G.popup('volume',{edge:3,pos:50}).volumeCorner,'manual')
assert.equal(G.popup('volume',{style:'island'}).volumeCorner,'manual')
assert.equal(G.popup('volume',{style:'off'}).style,'off')
const c=G.preset(0)
c.bars[0].visibility='fullscreen'
assert.equal(plan(c,'A',1,true).lanes.length,0)
assert.equal(plan(c,'A',1,true,true).lanes.length,1)
c.bars[0].output='B'
assert.equal(plan(c).lanes.length,0)
c.bars[0].groups[1].workspace=2
assert.equal(plan(c,'B',2).lanes[0].groups.length,3)
assert.equal(plan(c,'B',3).lanes[0].groups.length,2)
for(const room of [116,320,490,720,1440]) {
 const a=G.pack([0,10,11,99].map(pos=>({pos,offset:10,natural:340})),room,6)
 a.forEach((r,i)=>{assert.ok(r.length>0&&r.start+r.length<=room);if(i)assert.ok(r.start>=a[i-1].start+a[i-1].length+6)})
}
const island={kind:'island',e:0,painted:true,modules:['center'],before:1210,after:1910,start:1660,end:1910,inner:48,outer:8,center:1785}
const span={...island,kind:'continuous',start:40,end:1880}
function test(style,sources,mods={},taken=[]){
 return G.place(G.popup('center',{style,...mods}),1920,1080,420,440,1490,54,plan(classic),sources,taken)
}
for(const style of ['auto','connected','popup','instant','slide','floating','fade']) {
 const a=test(style,[island,{...island,start:0,end:1100}])
 assert.equal(a.r,0);assert.equal(a.source,null)
}
const a=test('island',[island])
assert.equal(a.island,true);assert.equal(a.r,0);assert.equal(a.body.y,8)
assert.ok(a.body.x<=island.start&&a.body.x+a.body.w>=island.end)
for(const mods of [{painted:false},{inner:45},{before:1580},{modules:[]},{end:1920}])
 assert.equal(test('island',[{...island,...mods}]).source,null)
for (const mods of [{painted:false},{end:370},{inner:42}])assert.equal(test('connected',[{...span,...mods}]).r,0)
assert.equal(test('connected',[]).r,0)
assert.equal(test('connected',[span],{edge:1}).r,0)
for(const pos of [0,25,75,100]){
 const p=test('connected',[span],{pos})
 assert.equal(p.r,18);assert.ok(p.bounds.x>=span.start&&p.bounds.x+p.bounds.w<=span.end)
 assert.equal(test('connected',[span],{pos},[p.bounds]).r,0)
}
assert.equal(test('floating',[span],{edge:2,pos:50}).body.x,750)
assert.equal(G.interpolate(20,50,.5),35)
for(let i=0;i<7;i++){
 const m=G.timing(i)
 assert.equal(G.curve(m,0),0);assert.equal(G.curve(m,1),1)
 for(let j=1;j<100;j++)assert.ok(G.curve(m,j/100)>=0&&G.curve(m,j/100)<=1.2)
}
assert.throws(()=>G.clean({version:1,bars:[]}))
assert.throws(()=>G.clean({version:1,bars:[{groups:[{modules:['unsafe']}]}]}))
const p=G.clean({...classic,command:'arbitrary',look:{tone:'url',alpha:540},popups:{center:{style:'x',script:'unsafe'}}})
assert.equal(p.command,undefined);assert.equal(p.look.tone,undefined);assert.equal(p.look.alpha,100)
assert.equal(p.popups.center.script,undefined);assert.equal(p.popups.center.style,'auto')
console.log('PASS profiles, migration, visibility, overflow, ownership, placement, detach and motion')

const d=vm.runInNewContext(fs.readFileSync(path.join(__dirname,'../quickshell/core/Drafts.js'),'utf8').replace(/^\.pragma library/,'')+'\n;({equal,take,keep})')
const edit={parts:[{a:1,b:2},{axes:{wdth:52}}]}
const rekey={parts:[{b:2,a:1},{axes:{wdth:52}}]}
assert.ok(d.equal(edit,rekey))
rekey.parts.reverse()
assert.ok(!d.equal(edit,rekey))
rekey.parts.reverse()
rekey.parts[1].axes.wdth=54
assert.ok(!d.equal(edit,rekey))
d.keep("pending",edit)
assert.equal(d.take("pending"),edit)
assert.equal(d.take("pending"),undefined)
const source={output:'A',rect:{x:50,y:50,w:320,h:460},key:'launcher'}
const dest={output:'A',rect:{x:60,y:45,w:410,h:350},key:'files'}
assert.ok(G.canMorph(source,dest,'auto',false))
for(const next of [{output:'B'},{pinned:true},{rect:{x:410,y:0,w:300,h:200}}])
 assert.ok(!G.canMorph(source,{...dest,...next},'auto',false))
assert.ok(!G.canMorph(source,dest,'separate',true))
assert.ok(!G.canMorph({...source,pinned:true},dest,'auto',true))
const during=G.rectAt(source.rect,dest.rect,.46)
assert.deepEqual(G.rectAt(during,source.rect,0),during)
for(const [w,h] of [[640,480],[1280,720],[2560,1440]]){
 for(const e of [0,1,2,3])for(const type of [0,1,2,3,4]){
    const p=G.preset(type)
    p.bars[0].edge=e
    p.bars[0].size=48
    const layout=G.plan(p,"A",w,h,1,false,false),lane=layout.lanes[0]
    const anchor={...span,e,start:10,end:(e%2?h:w)-10,center:90,inner:layout.depth[e],kind:type===0?'island':'continuous'}
    const loc=G.place(p.popups.center,w,h,420,510,0,0,layout,[anchor],[])
    assert.equal(loc.e,e)
    if(type===0) assert.equal(loc.r,0)
    const b=loc.bounds
    assert.ok(lane.x>=0 && lane.y>=0 && b.x>=0 && b.y>=0 && b.x+b.w<=w && b.y+b.h<=h)
    if(loc.r)assert.equal([b.y,w-b.w-b.x,h-b.y-b.h,b.x][e],layout.depth[e])
 }
}
console.log("PASS structural drafts, navigation policy, interruption and 60 edge layouts")
const rulesSource=fs.readFileSync(path.join(__dirname,'../quickshell/core/GameRules.js'),'utf8')
const play=vm.runInNewContext(rulesSource.replace(/^\.pragma library/,'')+';({identify,adapt})')
const options={auto:true,steam:true,fullscreen:true,exclude:'example',include:'BrowserQA'}
assert.equal(play.identify('video',true,options,[]),null)
assert.equal(play.identify('steam',true,options,[]),null)
assert.equal(play.identify('steam_app_12',false,options,[]),null)
assert.ok(play.identify('steam_app_12',true,options,[]))
assert.ok(play.identify('browserqa',true,options,[]))
assert.equal(play.identify('EXAMPLE',true,options,[{app:'example',mode:'hud'}]),null)
assert.equal(play.identify('game',false,options,[{app:'Game',mode:'hud',windowed:true}]).mode,'hud')
assert.equal(play.identify('steam_app_3',true,options,[{app:'steam_app_3',mode:'off'}]),null)
const saved=JSON.stringify(classic)
assert.equal(plan(play.adapt(classic,{groups:'1.1, 1.3'})).lanes[0].groups.length,1)
assert.equal(plan(play.adapt(classic,{bars:'*'})).lanes.length,0)
assert.equal(JSON.stringify(classic),saved)
assert.equal(play.adapt(classic,null),classic)
assert.equal(plan(play.adapt(G.preset(3),{frame:true})).frames.join(''),'0000')
assert.ok(G.catalog().surfaces.includes('games'))
console.log('PASS registration, detection, exclusion, per-game overrides, temporary bars and frames')
