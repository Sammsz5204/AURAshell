"""Real layer and topology checks in tests/session.py's private compositor only."""
from bench import *
src,out=map(Path,sys.argv[1:3])
place(src)
p=q/'shell.qml'
p.write_text('pragma ComponentBehavior: Bound\nimport "core/Geometry.js" as G\n'+p.read_text().replace('pragma ComponentBehavior: Bound','').replace('target: "bench"','''target: "bench"
        function scene(i:int):void{Composition.apply(G.preset(i))}
        function sound():string{return JSON.stringify([Audio.percent,Audio.muted])}
        function animate(i:int):void{
            const p=G.preset(i)
            p.motion.duration=850
            p.motion.curve="smooth"
            Composition.apply(p)
        }
        function orient(edge:int):void{
            const p=G.preset(1)
            p.bars[0].edge=edge
            p.bars[0].inset=6
            p.bars[0].margin=12
            Composition.apply(p)
        }
        function resize():void{
            const p=Composition.panels.find(p=>p.surfaceKey==="center")
            if(p){p.resizing=true;p.dragWidth=520;p.dragHeight=570}
        }
        function rapid():void{cycling.restart()}
        function cycles():int{return cycling.left}
        function regions():string{
            const h=Composition.hosts["AURA-STAGE"]
            const regions=[]
            for(const w of h.windows){
                for(const r of w.mask.regions)
                    for(const a of [r,...r.regions])
                        if(a.width&&a.height)regions.push([w.margins.left+a.x,w.margins.top+a.y,a.width,a.height])
            }
            return JSON.stringify(regions)
        }
        function detail(k:string):void{Composition.hosts[Composition.focused].togglePanel(k)}
        function studio(i:int):void{Composition.studio(i)}
        function hide():void{Utilities.closePanels()}
        function state():string{
            const h=Composition.hosts["AURA-STAGE"]
            return JSON.stringify({profile:h.profile.name,lanes:h.layout.lanes.length,depth:h.layout.depth,
             sources:h.sources.map(a=>[a.kind,a.e,a.start,a.end,a.modules,a.painted]),pending:!!Composition.pending,
             panels:Composition.panels.map(p=>[p.surfaceKey,p.location.r,p.location.island,p.visible,p.screen?.name])})
        }
        function special(mode:string):void{
            const p=G.preset(mode==="second"?4:0)
            if(mode==="second"){Composition.apply(p,"AURA-SECOND");return}
            if(mode==="disabled")p.popups.volume.style="off"
            else p.popups.center.style=mode
            Composition.apply(p)
        }
''').replace('    id: root','''    id: root
        Timer {
            id:cycling
            property int left:0
            interval:97
            repeat:true
            onRunningChanged:if(running)left=0
            onTriggered:{
                const h=Composition.hosts["AURA-STAGE"]
                h.togglePanel(["center","center","center","notices","center","center"][left%6])
                if(++left===30)stop()
            }
        }
'''))
p=q/'shell/settings/CompositionStudio.qml'
p.write_text(p.read_text().replace("    id: editor","""    id: editor
    IpcHandler {
        target:"studioTest"
        function exercise():bool{
            const start=JSON.stringify(editor.draft)
            editor.select(0,0,1)
            editor.edit("split")
            if(editor.bar.groups.length!==4)return false
            editor.edit("merge")
            editor.add(2,"settings")
            editor.edit("move",1)
            editor.select(0,1,1)
            editor.write("pos",63)
            if(editor.group.pos!==63||!editor.group.modules.some(m=>m.type==="settings"))return false
            editor.add(0,"")
            editor.add(1,"")
            if(editor.bar.groups.length!==2)return false
            editor.reset(JSON.parse(start))
            exchange.setText(JSON.stringify(editor.draft))
            return editor.draft.bars.length===1
        }
        function imported():bool{
            editor.reset(G.preset(5))
            editor.read()
            return editor.draft.name==="Integrated"
        }
    }""",1))
def state():return json.loads(probe('state'))
def sequence(name,area,action,mid=None):
 series=out/'motion'
 series.mkdir(exist_ok=True)
 started=clock()
 action()
 procs=[]
 for i in range(9):
  time.sleep(max(0,started+.09+i*.105-clock()))
  if mid and i==4:mid()
  procs.append(sp.Popen(['grim','-l','1','-g',area,str(series/f'{name}-{i}.png')]))
 assert all(p.wait(timeout=6)==0 for p in procs)
def capture(name):
 time.sleep(.54)
 run('grim','-g','0,0 1920x1080',out/(name+'.png'))
 st=state()
 print(name,st['profile'],st['panels'],flush=True)
 if name=='classic-controls':assert st['panels'][0][1:3]==[0,False]
 if name in ('full','frame','rail','floating','launcher'):assert st['panels'][0][1:3]==[18,False]
 if name=='hybrid':assert st['panels'][0][1:3]==[0,True]
def hide():
 probe('hide');time.sleep(.47)
def scene(i):
 probe('scene',i);time.sleep(.26)
 assert not state()['pending']
def log():
 with (out/'qs.log').open('a') as f:f.write(run('qs','log','-p',q,'--no-color')+'\n')
try:
 print(run('qs','-p',q,'-d')[-1000:],flush=True)
 time.sleep(2)
 capture('classic')
 regions=json.loads(probe('regions'))
 def hit(x,y):return any(a<=x<a+w and b<=y<b+h for a,b,w,h in regions)
 assert hit(45,28) and hit(1880,28) and hit(950,28) and not hit(630,28) and not hit(10,8),regions
 print('PASS island input masks',flush=True)
 assert json.loads(run('hyprctl','-j','monitors'))[0]['reserved']==[0,48,0,0]
 probe('detail','center');capture('classic-controls')
 for k in ['connected','island']:
  probe('special',k);time.sleep(.25)
  print(k,state()['panels'],flush=True)
  assert state()['panels'][0][1:3]==[0,k=='island']
 hide()
 for i,label in enumerate(['classic','full','floating','frame','rail','zen','hybrid']):
  scene(i)
  if i==6:run("mpc","add","tone.flac");run("mpc","play");time.sleep(.6);probe('detail','media')
  if i in (1,2,3,4):probe('detail','center')
  capture(label)
  if i==3:
   reserve=json.loads(run('hyprctl','-j','monitors'))[0]['reserved']
   print('Frame zones',reserve,flush=True)
   assert reserve==[8,48,8,8],reserve
  hide()
 scene(3)
 probe('detail','launcher');capture('launcher')
 hide()
 run('wpctl','set-volume','@DEFAULT_AUDIO_SINK@','.42')
 capture('volume')
 def osd():
  levels=json.loads(run('hyprctl','-j','layers'))['AURA-STAGE']['levels']
  hits=[l for group in levels.values() for l in group if l['namespace']=='qs-volume']
  assert len(hits)==1,hits
  v=hits[0]
  assert v['x']+v['w']==1920-16 and v['y']+v['h']==1080-16,v
  return v['address']
 same=osd()
 for command,value,expected in [('set-volume','.52',[52,False]),('set-volume','.36',[36,False]),
                                ('set-mute','1',[36,True]),('set-mute','0',[36,False])]:
  run('wpctl',command,'@DEFAULT_AUDIO_SINK@',value)
  wait(lambda:json.loads(probe('sound'))==expected)
  time.sleep(.36)
  assert osd()==same
  if expected[1]:run('grim',out/'muted.png')
 time.sleep(.46)
 assert osd()==same
 wait(lambda:not layer('qs-volume'),2)
 print('PASS sink events, mute, retrigger, single surface and timeout',flush=True)
 run('wpctl','set-volume','@DEFAULT_AUDIO_SINK@','.42')
 run('notify-send','Aura','Teste da moldura')
 capture('notification')
 time.sleep(.7)
 probe('light',1)
 probe('detail','center');time.sleep(.65);capture('light')
 assert not layer('aura-notice-banners')
 hide()
 for i,label in [(0,'bars'),(1,'edges'),(2,'popups'),(3,'motion')]:
  probe('studio',i);capture(label)
  if i==0:
   assert ipc('studioTest','exercise')=='true'
   time.sleep(.6)
   assert ipc('studioTest','imported')=='true'
   print('PASS editor split, merge, move, size, export, import',flush=True)
  hide()
 probe('light',0)
 run("mpc","stop")
 scene(0)
 probe('special','disabled');time.sleep(.65)
 run('wpctl','set-volume','@DEFAULT_AUDIO_SINK@','.34')
 time.sleep(.35)
 assert not layer('qs-volume')
 print("PASS disabled volume",flush=True)
 time.sleep(1.4)
 scene(3)
 initial=children();began=clock()
 probe('rapid');wait(lambda:int(probe('cycles'))==30,15);time.sleep(.8);print('After rapid',state(),flush=True)
 assert not layer('qs-control-center') and not layer('aura-notifications')
 elapsed_s=clock()-began
 cpu=sum((v[1]-initial[k][1])/os.sysconf('SC_CLK_TCK')/elapsed_s*100 for k,v in children().items() if k in initial)
 print('PASS 30 reversals and switches',round(cpu,2),'%',flush=True)
 probe('animate',3);time.sleep(.55)
 area='1280,0 640x660'
 sequence('panel',area,lambda:probe('detail','center'))
 sequence('swap',area,lambda:probe('detail','notices'))
 hide()
 sequence('reverse',area,lambda:probe('detail','center'),lambda:probe('detail','center'))
 hide()
 sequence('resize',area,lambda:probe('detail','center'),lambda:probe('resize'))
 sequence('detach',area,lambda:probe('scene',0),lambda:probe('scene',3))
 hide()
 sequence('notice',area,lambda:run('notify-send','-t','1400','Aura','Geometria'))
 time.sleep(1.5)
 sequence('workspace','720,0 480x84',lambda:run('hyprctl','dispatch','hl.dsp.focus({workspace=3})'))
 probe('animate',6);time.sleep(.5)
 run('mpc','play');time.sleep(.6)
 sequence('media','680,690 560x390',lambda:probe('detail','media'))
 hide();run('mpc','stop')
 scene(0);time.sleep(1)
 stats={'rapidCpu':round(cpu,2),'one':sample(3)}
 run('hyprctl','output','create','headless','AURA-SECOND');time.sleep(.75)
 probe('special','second');time.sleep(.7)
 stats['two']=sample(3)
 run('grim',out/'dual.png')
 run('hyprctl','dispatch',"hl.dsp.focus({monitor='AURA-SECOND'})");time.sleep(.32)
 probe('detail','center')
 wait(lambda:layer('qs-control-center'))
 run('hyprctl','output','remove','AURA-SECOND')
 wait(lambda:not layer('qs-control-center'))
 time.sleep(1)
 print("PASS assigned monitor removed during animation",flush=True)
 stats['removed']=sample(2)
 (out/'performance.json').write_text(json.dumps(stats,indent=2))
 log()
 for e,expected in [(1,[0,0,46,0]),(2,[0,0,0,46]),(3,[46,0,0,0])]:
  probe('orient',e)
  time.sleep(.45)
  m=json.loads(run('hyprctl','-j','monitors'))[0]
  assert m['reserved']==expected,(e,m['reserved'])
  bar=layer('aura-bar')
  assert bar and (bar['h']==1056 if e%2 else bar['w']==1896),bar
 print('PASS direct edge reservations and margins',flush=True)
 for i,name in [(1,'full'),(2,'floating')]:
  scene(i);probe('detail','center');capture(name);hide()
 stop();start();time.sleep(.95)
 assert state()['profile']=='Floating'
 print('PASS profile restart',flush=True)
 probe('scene',0);time.sleep(2.4);probe('detail','center');capture('classic-controls')
finally:
 try:log()
 finally:stop()
assert not any(s in (out/'qs.log').read_text() for s in ('WARN scene','ERROR','Binding loop')), 'Review qs.log'
