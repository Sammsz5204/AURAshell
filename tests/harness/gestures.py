"""Private monitor, fake library, private PipeWire and HOME only."""
from bench import *

src,out=map(Path,sys.argv[1:3])
mode=sys.argv[3]
data={}
def save(k,v):
    data[k]=v
    (out/'metrics.json').write_text(json.dumps(data,indent=2))
    print(k,str(v)[:310],flush=True)
def launcher(key):
    save(key+'Show',timed(lambda:ipc('panels','launcher'),lambda:layer('qs-launcher')))
    time.sleep(.65)
    save(key+'Query',[elapsed(lambda:ipc('benchSearch','find',s)) for s in ['au','aura','aura f','aura files','firefox','kitty','term','aura']*3])
    ipc('panels','launcher')
    time.sleep(.65)

monitors=json.loads(run('hyprctl','-j','monitors'))
assert len(monitors)==1 and monitors[0]['name']=='AURA-STAGE' and abs(monitors[0]['refreshRate']-100)<1
place(src)
run('mpc','clear');run('mpc','add','tone.flac')
def benchmark():
    save('idle',sample(4));save('rest',sample(4))
    launcher('silent')
    run("mpc","play");wait(lambda:st()['play'])
    ipc("music","open")
    probe('player','spectrum');time.sleep(1.3)
    save('bars',st()['bars'])
    launcher('music')
    save('play',sample(3))
    probe('player','close')
if mode=='baseline':
    start();time.sleep(3)
    benchmark()
    logs();stop()
    sys.exit()
def inject():
    p=q/'shell.qml'
    s=p.read_text().rstrip()
    p.write_text(s[:-1]+"""
    IpcHandler {
        target:"edgeTest"
        function opts(change:string):void {
            const d=JSON.parse(JSON.stringify(Gestures.data)),p=d.profiles[d.active]
            const c=JSON.parse(change)
            if(c.zone)Object.assign(p.zones[0],c.zone)
            if(c.pref)Object.assign(p.defaults,c.pref)
            if(c.policy)p.policy=c.policy
            if(c.items)p.zones[0].stages=c.items.map(list=>Plan.stage(...list))
            Gestures.data=Plan.validate(d)
        }
        function flag(name:string,v:int):void {
            if(name==="locked")Notices.locked=!!v
            if(name==="game")Gaming.manual=v
            if(name==="boot")Startup.desktopLoaded=!v
            if(name==="composition")Composition.apply(G.preset(v))
            if(name==="hide")Utilities.closePanels()
            if(name==="save")Gestures.save(Gestures.data)
            if(name==="collapse")for(const z of Gestures.opened.slice())z.dismiss()
            if(name==="cancel")for(const z of Gestures.opened.slice())z.controller.cancel()
        }
        function info():string {
            return JSON.stringify({screens:Object.keys(Composition.hosts),volume:Audio.percent,armed:Gestures.ready,
                growth:Gestures.profile.zones[0]?.growth,profiles:Gestures.data.profiles.map(p=>p.name),bars:LockData.spectra,count:Gestures.opened.length,
                actions:Gestures.testCount,panels:Composition.panels.filter(p=>p.showingSurface).map(p=>[p.surfaceKey,p.display?.origin,p.viewport.activeFocus])})
        }
        function profile(index:int):void {
            const data=Plan.initial()
            data.profiles=[Plan.preset(index)]
            data.enabled=true
            Gestures.data=Plan.validate(data)
        }
        function status():string {
            return JSON.stringify(Gestures.opened.map(z=>({name:z.spec.id,output:z.host.output,phase:z.controller.phase,
                n:z.controller.value,pose:z.frame.rect,stops:z.plan.stages.map(s=>s.stop),
                sizes:z.frame.parts.filter(t=>t.opacity>0).map(t=>z.sideways?t.view.w:t.view.h)})))
        }
    }
}""")
    p.write_text(p.read_text().replace("import qs.core",'import qs.core\nimport "core/GesturePlan.js" as Plan\nimport "core/Geometry.js" as G'))
def edges():return json.loads(ipc('edgeTest','status'))
def profile(n):ipc('edgeTest','profile',n);time.sleep(.6)
def driver():
    xml=Path(os.environ.get("AURA_POINTER_XML","/usr/share/wlr-protocols/unstable/wlr-virtual-pointer-unstable-v1.xml"))
    run("wayland-scanner","client-header",xml,"pointer.h")
    run("wayland-scanner","private-code",xml,"pointer.c")
    run("cc","pointer.c","pointer-driver.c","-lwayland-client","-o","pointer")
    return sp.Popen(["./pointer"],stdin=sp.PIPE,stdout=sp.PIPE,text=True)
# Only the nested compositor. Ignore the parent Wayland seat while the
# test driver owns a drag on the sole headless output.
assert str(runtime) in os.environ["DBUS_SESSION_BUS_ADDRESS"]
assert "AURA-STAGE" in run("hyprctl","-j","monitors")
run("hyprctl","eval",'hl.device({name="wl_pointer",enabled=false})')
device=driver()
def event(op,x=272,y=0):
    print(op,int(clock()*1000)%2**32,int(x),int(y),file=device.stdin,flush=True)
    assert device.stdout.readline().strip()=="ok"
def move(x,y):event("m",x,y)
def sweep(x,y,a,b,n=30):
    for i in range(1,n+1):
        move(round(x+(a-x)*i/n),round(y+(b-y)*i/n));time.sleep(.012)
def pointer(x,y,op="move",a=0,b=0,steps=30):
    move(x,y);time.sleep(.08)
    if op!="move":
        event("d");time.sleep(.06)
        if op=="drag":sweep(x,y,a,b,steps);time.sleep(.1)
        event("u")
def shot(name):
    time.sleep(.4);run('grim','-l','1',out/(name+'.png'))
def instrument():
    def edit(file,old,new):
        path=q/file
        assert old in path.read_text()
        path.write_text(path.read_text().replace(old,new,1))
    edit('core/Gestures.qml','id: store','id: store\n    property int testCount: 0')
    if mode=="validate":
        # Inspect the delivered Item rectangles at the swap, in addition to
        # the pure planner tests. The backing controls may be partly revealed.
        edit("core/Gestures.qml","id: store","id: store\n    property int samples:0")
        edit("shell.qml",'target:"edgeTest"','''target:"edgeTest"
        function samples():int{return Gestures.samples}''')
        edit("shell/gestures/GestureContent.qml","id: content",'''id: content
    function verify(r,w,h) {
        if(!(r.clip && r.x>=-.001 && r.y>=-.001 && r.width>=0 && r.height>=0
              && r.x+r.width<=w+.001 && r.y+r.height<=h+.001))
            console.error("Gesture overflow",r.x,r.y,r.width,r.height,w,h)
    }
    Connections {
        target:content.Window.window
        function onFrameSwapped(){
            if(content.preview || !content.visible || content.owner.forwarding)return
            for(const stage of content.children){
                if(!stage.item || !stage.visible)continue
                content.verify(stage,content.width,content.height)
                for(const cell of stage.item.children)
                    if(cell.visible && cell.width>0 && cell.height>0)
                        content.verify(cell,stage.width,stage.height)
            }
            Gestures.samples++
        }
    }''')
    if mode=="latency":
        edit("shell/launcher/LauncherPopup.qml","id: page",'''id: page
        property var samples: []
        property int sequence: 0
        property double mark: 0
        Connections {
            target: page.Window.window
            function onFrameSwapped(){
                if (page.mark) {
                    page.samples.push(Date.now()-page.mark)
                    page.mark=0
                }
            }
        }
        Timer {
            id: latencyProbe
            interval: 48
            repeat: true
            onTriggered: {
                if(page.mark)return
                if(page.sequence===48){stop();return}
                const k=page.sequence++%8
                page.mark=Date.now()
                if(k<4)query.insert(query.text.length,"aura"[k])
                else query.remove(query.text.length-1,query.text.length)
            }
        }
        IpcHandler {
            target:"typingProbe"
            function start():void {
                query.text=""
                page.samples=[];page.sequence=0;page.mark=0
                latencyProbe.start()
            }
            function result():string {return JSON.stringify(page.samples)}
        }''')
    if mode=='measure':
        edit('core/Gestures.qml','id: store','''id: store
    property var frames:[]
    property var updates:[]
    property var enters:[]''')
        edit('shell.qml','target:"edgeTest"','''target:"edgeTest"
        function times():string{
            return JSON.stringify({frames:Gestures.frames,updates:Gestures.updates,enters:Gestures.enters})
        }''')
        edit('shell/gestures/GestureZone.qml','id: zone','''id: zone
    Connections {
        target: zone.Window.window
        function onFrameSwapped(){
            if(motion.dragging)Gestures.frames.push(Date.now())
        }
    }
    onPoseChanged:if(motion.dragging)Gestures.updates.push([Date.now(),Math.round(frame.depth)])
        else if(motion.goal===1 && frame.depth>0 && frame.depth<64)Gestures.enters.push(Date.now())''')
    edit('shell/gestures/GestureSession.qml','Quickshell.execDetached(powerAction.cmd)','Gestures.testCount++')
    edit('shell/settings/GestureStudio.qml','id: editor','''id: editor
    IpcHandler {
        target:"designTest"
        function command(a:string,b:int):void {
            if(a==="tab")editor.tab=b
            if(a==="test")editor.testing=!!b
            if(a==="add")editor.addZone(b)
            if(a==="delete")editor.set("profile","zones",editor.profile.zones.slice(0,-1))
            if(a==="set")editor.set("item","weight",b)
            if(a==="rim")editor.set("item","rim",b)
            if(a==="size")editor.patch("zone",{sizing:"inward",baseSize:70,growth:b,minSize:58,maxSize:152,stackGap:8,cornerMode:"scale"})
            if(a==="stage")editor.selectStage(b)
            if(a==="move")editor.modify("stages",0,b,"move")
            if(a==="append")editor.modify("items",0,"mic","add")
            if(a==="undo")editor.undo()
            if(a==="redo")editor.undo(false)
            if(a==="cancel")editor.cancel()
            if(a==="save")editor.apply(true)
            if(a==="apply")editor.apply(false)
            if(a==="duplicate")editor.addProfile(editor.profile)
            if(a==="preset")editor.addProfile(Plan.preset(b))
        }
        function state():string{
            const p=diagram.mapToItem(null,diagram.width/2,diagram.height/2)
            return JSON.stringify({x:p.x,y:p.y,scale:diagram.factor,n:diagram.progress,
                dirty:editor.dirty,growth:editor.zone.growth,count:editor.profile.zones.length,weight:editor.moduleSpec.weight,rim:editor.moduleSpec.rim,
                tab:editor.tab,stage:editor.si,items:editor.stepData?.items.length})
        }
    }''')
def opts(**kwargs):ipc('edgeTest','opts',json.dumps(kwargs));time.sleep(.32)
def flag(name,v=0):ipc('edgeTest','flag',name,v);time.sleep(.34)
def info():return json.loads(ipc('edgeTest','info'))
def studio(cmd,b=0):ipc('designTest','command',cmd,b);time.sleep(.18)
def view():return json.loads(ipc('designTest','state'))
def check(key,ok):
    if not ok:raise AssertionError(key+' '+str(edges())+' '+str(info()))
    print("PASS",key,flush=True)
def at(n):return any(abs(a['n']-n)<.05 for a in edges())
def reset():
    move(660,750);flag("collapse");time.sleep(.48)
def session():
    profile(0)
    for edge,(x,y,a,b,c,d) in enumerate([(956,0,956,86,956,155),(1919,540,1880,540,1812,540),
                    (957,1079,957,1040,957,973),(0,540,32,540,101,540)]):
        opts(zone=dict(edge=edge,dwell=100))
        move(x,y);time.sleep(.65)
        check("hover "+str(edge),at(1))
        before=info()['volume']
        pointer(a,b,'drag',c,d)
        time.sleep(.47)
        check("pull "+str(edge),at(2) and info()['volume']==before)
        shot('side'+str(edge))
        pointer(c,d,'drag',a,b);time.sleep(.47)
        check('reverse '+str(edge),at(1))
        reset()
        check('dismiss '+str(edge),not edges())
    for x,y in [(0,0),(1919,0),(0,1079),(1919,1079)]:
        opts(zone=dict(edge=2 if y else 0,start=94 if x else 0,end=100 if x else 6))
        move(x,y);time.sleep(.58);check('corner '+str((x,y)),at(1));reset()
def modes():
    profile(0)
    for order in ['front','replace','behind']:
        opts(zone=dict(order=order))
        move(1919,546);wait(lambda:at(1));time.sleep(.2)
        pointer(1904,546,'drag',1858,546)
        shot(order)
        check(order,at(2))
        reset()
    profile(1)
    run('mpc','play');wait(lambda:st()['play'])
    move(1919,540);wait(lambda:at(1));time.sleep(.2)
    stops=next(z["stops"] for z in edges() if z["name"]=="session")
    pointer(1882,546,"drag",1882-round(stops[2]-stops[0]),546,steps=64)
    shot("audio");check("audio and session",at(3))
    reset()
    move(959,0);wait(lambda:at(1));time.sleep(.2);pointer(950,100,"drag",950,300);shot("media")
    check("media",at(3) and info()['bars']==1)
    reset()
    check("media release",info()['bars']==0)
    move(948,1079);wait(lambda:at(1));time.sleep(.2);pointer(947,1046,"drag",947,958);shot("apps")
    check("launcher carrier",['launcher','qs-gesture-apps',True] in info()['panels'])
    flag("hide");reset()
def design():
    profile(0)
    ipc("gestures","studio");time.sleep(1)
    for t in [0,1,2,3,4]:
        studio("tab",t);shot("studio"+str(t))
    studio("tab",2);studio("rim",3)
    check("module margin",view()["dirty"] and view()["rim"]==3)
    studio("undo");check("inherit stage margin",not view()["dirty"] and view()["rim"]==8)
    studio("set",128)
    check("nested dirty",view()['dirty'] and view()['weight']==128)
    studio('undo');check("undo",not view()['dirty'])
    studio('redo');check("redo",view()['dirty'])
    studio('append');check('combine',view()['items']==2)
    studio('move',1);check('reorder',view()['stage']==1)
    studio('add',3);check("new",view()['count']==2)
    studio("delete");check("delete",view()['count']==1)
    studio("cancel");check("cancel",not view()['dirty'])
    studio("duplicate");studio('apply')
    studio("size",16);studio("tab",3)
    check("sizing dirty",view()["dirty"] and view()["growth"]==16)
    shot("sizing");studio('save');wait(lambda:not view()['dirty'])
    check('save',len(info()['profiles'])==2)
    flag("hide");time.sleep(.4)
    lines=logs()
    (out/"studio.log").write_text("\n".join(lines))
    assert not any('WARN scene' in l or 'ERROR' in l for l in lines)
    stop();start();time.sleep(3)
    check('persisted',len(info()['profiles'])==2 and info()['armed'] and info()['growth']==16)
def gates():
    profile(0)
    for k in ("game","locked","boot"):
        move(1919,540);time.sleep(.55);move(1880,540);event('d');sweep(1880,540,1850,540,10)
        flag(k,1)
        event('u');move(600,830)
        check(k,not layer('qs-gesture-session') and not edges())
        flag(k)
        check(k+' restored',layer('qs-gesture-session'))
    move(1919,540);time.sleep(.55);move(1880,540);event('d');sweep(1880,540,1850,540,10)
    flag("composition",3);event('u');reset()
    move(1919,540);time.sleep(.4);print("frame",layer("qs-gesture-session"),edges(),run("hyprctl","cursorpos"),flush=True);shot("frame");check('new composition',at(1))
    reset()
    run('hyprctl','output','create','headless','AURA-SECOND');time.sleep(.8)
    check('two monitors',len(info()['screens'])==2)
    monitors=json.loads(run('hyprctl','-j','monitors'))
    second=next(m for m in monitors if m['name']=='AURA-SECOND')
    left=min(m['x'] for m in monitors)
    width=max(m['x']+m['width'] for m in monitors)-left
    def point(inset):
        move(round((second['x']-left+second['width']-inset)*1920/width),540)
    point(2);time.sleep(.65)
    point(42);time.sleep(.1);event('d');time.sleep(.08)
    for i in range(15):
        point(44+i*2);time.sleep(.015)
    check("second screen owns pull",any(a['phase']=="dragging" and a['output']=="AURA-SECOND" for a in edges()))
    run('hyprctl','output','remove','AURA-SECOND');time.sleep(.75)
    event('u');move(960,710)
    check('removed grab released',not any(a['phase']=="dragging" for a in edges()))
    check('second gone',len(info()['screens'])==1)
    flag("composition",0)
def interactions():
    move(700,700);profile(0)
    move(1880,476);time.sleep(.3)
    check('blank area input passes through',not edges())
    opts(zone=dict(dwell=340))
    move(1919,506);time.sleep(.09);move(1440,738);time.sleep(.4)
    check('leave during dwell',not edges())
    move(1919,542);time.sleep(.85)
    move(1881,540);time.sleep(.08);event('d');sweep(1881,540,1867,540,9)
    during=edges()[0]
    check('twenty percent',during['phase']=='dragging' and 1.14<during['n']<1.3)
    event('u');time.sleep(.5)
    check('below snap',at(1))
    pointer(1881,542,"drag",1881,467);time.sleep(.36)
    check('independent volume axis',info()['volume']>55 and at(1))
    pointer(1881,467,"drag",1881,540);time.sleep(.24)
    move(1881,540);event('d');sweep(1881,540,1821,540,15)
    flag("cancel");event('u');time.sleep(.5)
    check('cancel returns to current snap',at(1))
    pointer(1882,546,'drag',1812,546);time.sleep(.58)
    check('release cannot invoke session',info()['actions']==0)
    pointer(1884,426,'click');time.sleep(.1)
    check('first click arms only',info()['actions']==0)
    pointer(1884,426,'click');time.sleep(.2)
    check('mocked confirmation',info()['actions']==1)
    event('d',273);event('u',273);time.sleep(.24);move(1000,480);time.sleep(.95)
    check('pin',at(2))
    reset()
    opts(zone=dict(trigger='click',dwell=0))
    move(1919,530);time.sleep(.36);check('click excludes hover',not edges())
    pointer(1919,530,'click');time.sleep(.54)
    check('click',at(1))
    reset()
    opts(zone=dict(trigger='drag'))
    move(1919,530);time.sleep(.18);event("d");time.sleep(.08)
    sweep(1919,530,1883,530,16)
    check("thin edge follows pointer",any(.4<z["n"]<.6 and z["phase"]=="dragging" for z in edges()))
    sweep(1883,530,1855,530,14);event("u");time.sleep(.58)
    check('edge drag',at(1));reset()
    profile(0)
    for index,keys in enumerate([["tasks","tray","clock","cpu"],["ram","gpu","temp","jobs"],
            ["catalog","gaming","alerts","calendar"],["center","notices","clipboard","emoji"],
            ["files","monitor","games","resources"],["transfer","settings","media","audio"],["queue"]]):
        opts(items=[keys],zone=dict(dwell=0))
        move(1919,530);time.sleep(.65)
        check("compatible "+",".join(keys),at(1))
        reset()

def stack_sizes():
    profile(0)
    # Zero padding is intentional. A stage can be flush with the frame.
    stages=[dict(items=[dict(id=key)],padding=0 if key=="session" else 8)
            for key in ("volume","session","cpu","track")]
    opts(zone=dict(stages=stages,baseSize=72,growth=14,stackGap=6,cornerMode="scale"))
    move(1919,540);wait(lambda:at(1));time.sleep(.25)
    stops=next(z["stops"] for z in edges() if z["name"]=="session")
    before=info()["volume"]
    last=x=1884
    move(x,540);event("d");time.sleep(.08)
    for n in (2,3,4,3,2,1):
        goal=x-round(stops[n-1]-stops[0])
        sweep(last,540,goal,540,15)
        last=goal
        time.sleep(.07)
        v=edges()[0]
        check("progressive "+str(n),len(v["sizes"])==n and all(abs(size-(72+i*14))<1.1 for i,size in enumerate(v["sizes"])))
        if n in (3,4):shot("stack"+str(n))
    event("u");time.sleep(.45)
    check("volume stable after stack reversal",at(1) and info()["volume"]==before)
    reset()
    # A pointer over the old bounding box above the short inner track must
    # leave the surface. The same depth over the visible track stays live.
    opts(zone=dict(trigger="click",clickStage=4,exit=120))
    pointer(1919,540,"click");wait(lambda:at(4));time.sleep(.35)
    box=edges()[0]["pose"]
    move(round(box["x"]+36),round(box["y"]+65));time.sleep(.35)
    check("short track accepts input",at(4))
    move(round(box["x"]+36),round(box["y"]+12));wait(lambda:not edges(),2)
    check("empty shoulder passes through",not edges())
    reset()
def verify_all():
    interactions();modes();stack_sizes();gates();session()
    frames=int(ipc("edgeTest","samples"))
    check("viewport bounds at swaps "+str(frames),frames>100)
    design()
    check("no session actions",info()['actions']==0)
def measure():
    move(700,700);save('disabled',sample(4))
    profile(0)
    benchmark()
    time.sleep(1)
    move(1000,500);time.sleep(.5)
    save("postMedia",sample(3))
    save('hoverStart',int(time.time()*1000))
    move(1919,540);time.sleep(.67)
    check('hover',at(1))
    move(1882,546);time.sleep(.05)
    event('d');time.sleep(.07)
    samples=[]
    for i in range(8):
        for j in range(1,36):
            d=2*j if not i%2 else 70-2*j
            samples.append([int(time.time()*1000),72+d])
            move(1882-d,546);time.sleep(.009)
    event('u');time.sleep(.28)
    stamps=json.loads(ipc('edgeTest','times'))
    save("frames",stamps["frames"]);save("updates",stamps["updates"]);save("input",samples)
    save("firstPaintChange",next(t for t in stamps["enters"] if t>=data["hoverStart"]))
    reset();save("firstClosed",sample(2))
    for i in range(18):
        move(1919,542);time.sleep(.25)
        move(1894,542);event('d');sweep(1894,542,1825,542,8);event('u')
        move(1300,545);time.sleep(.68)
    time.sleep(1)
    save("repeated",sample(3))
    profile(1)
    save("distributed",sample(3))
    opts(pref=dict(collapse='manual'),policy='multiple')
    move(1919,550);time.sleep(.55)
    move(940,0);time.sleep(.55)
    pointer(940,102,"drag",940,300)
    move(25,716);time.sleep(.15)
    save('simultaneous',edges())
    save("multi",sample(3))
    ipc('panels','launcher');time.sleep(.8)
    save("combined",info())
    save("combinedQuery",[elapsed(lambda:ipc('benchSearch','find',s)) for s in ['au','aura','aura f','aura files','firefox','kitty','term','aura']*3])
    flag("hide");reset()
    save('released',sample(3))
def latency():
    # Within one process, alternate the same query sequence under MPD playback.
    move(700,700)
    run("mpc","play");wait(lambda:st()['play'])
    ipc("music","open");probe("player","spectrum")
    wait(lambda:st()['bars']>0)
    ipc("panels","launcher");time.sleep(1)
    def trial(label):
        assert st()["play"] and st()["bars"] and layer("qs-launcher")
        ipc('typingProbe','start')
        time.sleep(2.45)
        wait(lambda:len(json.loads(ipc("typingProbe","result")))==48)
        save(label,json.loads(ipc("typingProbe","result")))
    trial("warm")
    trial("off1")
    profile(0)
    trial("idle1");trial("idle2")
    ipc("gestures","disable");wait(lambda:not info()["armed"])
    trial("off2")
    profile(1)
    opts(pref=dict(collapse="manual"),policy="multiple")
    move(948,0);time.sleep(.6)
    pointer(948,99,"drag",948,300);time.sleep(.6)
    check("active spectrum with launcher",at(3) and info()["bars"]>=2 and layer("qs-launcher"))
    trial("media")
    save("combined",info())
def begin(*bounds):
    if not Path('film').exists():
        xml=Path(os.environ.get("AURA_SCREENCOPY_XML","/usr/share/wlr-protocols/unstable/wlr-screencopy-unstable-v1.xml"))
        run("wayland-scanner","client-header",xml,"grab.h")
        run("wayland-scanner","private-code",xml,"grab.c")
        run("cc","-O2","grab.c","gesture-film.c","-lwayland-client","-o","film")
    rec=sp.Popen(["./film",*map(str,bounds)],stdout=sp.PIPE,text=True)
    rec.first=float(rec.stdout.readline())
    return rec
def finish(rec,name):
    time.sleep(.42)
    Path('stop-film').touch()
    stamps=[rec.first]+[float(s) for s in rec.stdout]
    assert rec.wait(timeout=5)==0 and len(stamps)>10
    Path('stop-film').unlink()
    (out/(name+'.json')).write_text(json.dumps(stamps))
    fps=(len(stamps)-1)/(stamps[-1]-stamps[0])
    run('ffmpeg','-loglevel','error','-framerate',round(fps,2),'-i','%03d.ppm',
        '-pix_fmt','yuv420p','-threads','2','-c:v','libx264','-crf','13',out/(name+'.mp4'))
    for f in base.glob("*.ppm"):f.unlink()
    print("Recorded",name,len(stamps),flush=True)
def movies():
    move(1000,773);profile(0)
    check("before hover",not edges())
    rec=begin(1400,308,520,460)
    time.sleep(.25);move(1919,546);time.sleep(.7)
    pointer(1884,546,"drag",1865,546);time.sleep(.32)
    pointer(1884,546,"drag",1821,546);time.sleep(.55)
    pointer(1821,546,"drag",1880,546);time.sleep(.52)
    move(1100,640);time.sleep(.6)
    finish(rec,"Classic")
    profile(1)
    move(1000,743)
    rec=begin(1360,308,560,460)
    move(1919,540);time.sleep(.72)
    move(1884,540);event('d');time.sleep(.08)
    sweep(1884,540,1694,540,48);time.sleep(.24)
    sweep(1694,540,1624,540,28);time.sleep(.42)
    sweep(1624,540,1810,540,42);time.sleep(.2)
    sweep(1810,540,1628,540,45);event('u')
    finish(rec,"Audio")
    shot("expanded");reset()
    rec=begin()
    move(950,1079);time.sleep(.68)
    pointer(950,1046,'drag',950,962)
    time.sleep(.9)
    finish(rec,'Handoff')
    check("focus",['launcher','qs-gesture-apps',True] in info()['panels'])
    flag("hide");reset()
    run('mpc','play');wait(lambda:st()['play'])
    rec=begin(612,0,700,700)
    move(946,0);time.sleep(.68)
    move(946,99);event('d');sweep(946,99,946,299,60);time.sleep(.85)
    sweep(946,299,946,486,38);time.sleep(.64)
    sweep(946,486,946,297,38);event('u')
    finish(rec,'Media')
    shot('playing');reset()
    profile(2)
    opts(policy='multiple',pref=dict(collapse="manual"))
    rec=begin()
    move(0,400);time.sleep(.64)
    move(1919,540);time.sleep(.65)
    stops=next(z["stops"] for z in edges() if z["name"]=="session")
    pointer(1882,540,'drag',1882-round(stops[2]-stops[0]),540,steps=64);time.sleep(.5)
    check("Zen session with neighboring edge",any(z["name"]=="session" and abs(z["n"]-3)<.05 for z in edges()))
    move(905,0);time.sleep(.65)
    move(1919,1079);time.sleep(.8)
    finish(rec,'Zen')
    shot('zen')
    print('zen',edges(),flush=True);reset()
    profile(0)
    ipc("gestures","studio");time.sleep(.9)
    studio("tab",1)
    v=view();print("diagram",v,flush=True)
    x=int(v['x']+960*v['scale']);y=int(v['y'])
    rec=begin(680,24,1240,864)
    pointer(x,y,'drag',x,y+54);time.sleep(.45)
    studio('undo');time.sleep(.2)
    studio("test",1);time.sleep(.4)
    move(x,y);time.sleep(.6)
    pointer(x-7,y,'drag',x-24,y);time.sleep(.52)
    finish(rec,'Studio')
    print("Preview",view(),flush=True)
    shot("studio")
    check("safe preview",info()['actions']==0 and info()['volume']==50)
inject();instrument()
try:
    start();time.sleep(3)
    if mode=="measure":measure()
    elif mode=="motion":movies()
    elif mode=="latency":latency()
    else:verify_all()
finally:
    device.stdin.close();device.wait(timeout=3)
    lines=logs()
    (out/'log').write_text('\n'.join(lines))
    stop()
    assert not any("WARN scene" in l or "ERROR" in l for l in lines)
