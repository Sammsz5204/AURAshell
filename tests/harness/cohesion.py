"""XIII.V checks for real surfaces and FileView transactions in a disposable session."""
from bench import *
src,out=map(Path,sys.argv[1:3])
place(src)
def inject(path,key,code):
    f=q/path
    text=f.read_text()
    assert key in text
    f.write_text(text.replace(key,key+'\n'+code,1))
inject('shell.qml','target: "bench"', '''
        function setpage(i:int):void{Utilities.settings(i)}
        function same():void{
            Composition.apply(Composition.profile(Composition.focused))
            LockLayouts.commit([{name:"L",layout:LockLayouts.layout}],"L")
            DesktopLayouts.commit([{name:"D",layout:DesktopLayouts.layout}],"D")
        }
        function file():string{return Quickshell.stateDir+"/composition.json"}
        function check():string{return JSON.stringify([!!Composition.pending,!!LockLayouts.pending,!!DesktopLayouts.pending,Composition.message])}
        function hide():void{Utilities.closePanels()}
        function go(k:string):void{Composition.hosts[Composition.focused].togglePanel(k)}
        function reduce(v:bool):void{DesktopPrefs.set("motion","reduce",v)}
        function pin(v:bool):void{Files.pinned=v}
        function fullscreen():bool{return Composition.hosts["AURA-STAGE"].full}
        function expand():void{Composition.panels.find(p=>p.surfaceKey==="media").expandMedia()}
        function history():void{Composition.panels.find(p=>p.surfaceKey==="banners").openHistory()}
        function pose():string{
            return JSON.stringify(Composition.panels.filter(p=>p.visible && p.requestedVisible).map(p=>{
                const s=p.snapshot()
                return {key:s.key,box:s.rect,from:p.trip?.from.key,phase:p.phase,edge:p.edge,joined:p.connected,
                        hits:p.mask.regions.some(r=>r.width>0),pinned:p.pinned,tab:p.desktopPage,opacity:s.content}
            }))
        }
''')
f=q/'shell.qml'
f.write_text('import "core/Geometry.js" as G\n'+f.read_text())
inject('shell.qml','target: "bench"', '''
        function profile(i:int,e:int,n:int,kind:string):void{
            const p=G.preset(i)
            LauncherConfig.set("width",["apart","overlapOnly"].includes(kind)?600:780)
            p.motion.duration=760
            p.motion.curve="smooth"
            if(e>=0)p.bars[0].edge=e
            if(n)p.bars[0].size=n
            if(["overlap","apart","overlapOnly","separate"].includes(kind)){
                for(const k of ["settings","files","monitor","launcher"]){
                    p.popups[k].edge=0
                    p.popups[k].pos=["apart","overlapOnly"].includes(kind) && k!=="launcher"?100:0
                    p.popups[k].style="floating"
                }
                if(kind==="overlapOnly")p.motion.handoff="overlap"
                if(kind==="separate")p.motion.handoff="separate"
            }
            if(kind==="different"){p.popups.center.edge=0;p.popups.settings.edge=3}
            if(kind==="second"){Composition.apply(p,"AURA-SECOND");return}
            Composition.apply(p)
        }
''')
inject('shell/settings/SettingsPopup.qml','id: page','''
        IpcHandler {
            target:"pageTest"
            function tab(i:int):void{page.tab=i}
            function back():void{page.panel.navigate(false)}
        }
''')
inject('shell/launcher/LauncherPopup.qml','id: page','''
        IpcHandler {
            target:"launchTest"
            function choose(id:string):void{
                query.text=id==="settings" ? "s: screen frame" : "cmd: open "+id
                const r=page.results.find(x=>id==="settings"?x.data?.[0]==="frame":x.data===id)
                if (r) router.run(r)
                else console.error("No launcher match",id,JSON.stringify(page.results.map(x=>x.id)))
            }
        }
''')
inject('shell/settings/CompositionStudio.qml','id: editor','''
    IpcHandler {
        target:"studioTest"
        function change(n:int):void{
            editor.select(0,0,0)
            function find(node) {
                if (node.name==="Espessura" && node.visible && node.adjusted) return node
                for (const child of node.children) {
                    const hit=find(child)
                    if (hit) return hit
                }
                return null
            }
            const hit=find(editor)
            if (!hit) throw Error("Missing thickness slider")
            hit.gestureStarted()
            hit.adjusted(n)
            hit.gestureEnded()
        }
        function state():string{return JSON.stringify([editor.bar.size,!!Composition.pending,commitButton.enabled,editor.tab])}
        function save():void{editor.apply(false)}
        function exercise():bool{
            const saved=editor.draft
            editor.select(0,0,2)
            editor.edit("swap",1)
            if(editor.group.modules[1].type!=="launcher")return false
            editor.add(2,"settings")
            if(editor.part.type!=="settings")return false
            editor.edit("delete")
            editor.tab=1;editor.write("thickness",21)
            editor.tab=3;editor.scope=1;editor.write("duration",818)
            if(editor.draft.frame[0].thickness!==21||editor.currentMotion.duration!==818)return false
            editor.write("motion",undefined)
            editor.tab=0
            editor.switchTo(G.preset(2));editor.switchTo(saved)
            if(editor.draft.frame[0].thickness!==21)return false
            editor.reset(saved)
            return true
        }
        function undo():void{undoButton.clicked()}
        function redo():void{redoButton.clicked()}
    }
''')
for key,name in [('text: Composition.pending ?', 'commitButton'),('enabled: editor.undo.length','undoButton'),('enabled: editor.redo.length','redoButton')]:
    f=q/'shell/settings/CompositionStudio.qml'
    f.write_text(f.read_text().replace(key,'id: '+name+'; '+key,1))
inject('design/FluidWindow.qml','id: body','''
        property var times:[]
        FrameAnimation {
            running: !!panel.trip
            onTriggered:if(frameTime>0)body.times.push(frameTime*1000)
            onRunningChanged:if(!running&&body.times.length){console.info("MORPH",JSON.stringify(body.times));body.times=[]}
        }
''')
def check(label,ok):
    if not ok:raise AssertionError(label)
    print('PASS',label,flush=True)
def pose(k):
    all=json.loads(probe('pose'))
    return next((s for s in all if s['key']==k),{})
def hide():
    probe('hide');time.sleep(.72)
def snap(name):
    run('grim','-l','1','-g','0,0 1920x1080',out/(name+'.png'))
def sequence(name,action):
    path=out/'motion'
    path.mkdir(exist_ok=True)
    action()
    begin=clock()
    tasks=[]
    for i in range(10):
        time.sleep(max(0,begin+.103*i-clock()))
        tasks.append(sp.Popen(['grim','-s','0.625','-l','1','-g','0,0 1920x1080',str(path/f'{name}-{i}.png')]))
    assert all(t.wait(timeout=6)==0 for t in tasks)
def profile(i,e=-1,n=0,mode='regular'):
    probe('profile',i,e,n,mode);time.sleep(.34)
    assert not json.loads(probe('check'))[0]
def studio(*args):return ipc('studioTest',*args)
def value():
    time.sleep(.13)
    return json.loads(studio('state'))
def go(k):probe('go',k)
def checkTrip(src,dest,allowed=True):
    time.sleep(.11)
    p=pose(dest)
    print('Pose',p,flush=True)
    check(src+' → '+dest+(' morph' if allowed else ' independent'),p and (p.get('from')==src)==allowed)
    time.sleep(.78)
def transactions():
    for i in range(2):
        probe('same');time.sleep(.35)
        check('repeat transaction '+str(i),json.loads(probe('check'))[:3]==[False]*3)
    probe('setpage',13);time.sleep(1)
    check('clean',value()[:3]==[40,False,False])
    check('nested edits, inheritance, move, delete and profile draft',studio('exercise')=='true')
    studio('change',49);check('slider changed',value()[:3]==[49,False,True])
    studio('change',40);check('slider restored',value()[:3]==[40,False,False])
    studio('change',58);check('dirty' ,value()[:3]==[58,False,True])
    studio('undo');check('undo clean',value()[:3]==[40,False,False])
    studio('redo');check('redo dirty',value()[:3]==[58,False,True])
    ipc('pageTest','tab',4);time.sleep(.4);ipc('pageTest','tab',13);time.sleep(.5)
    check('page navigation',value()[:3]==[58,False,True])
    ipc('pageTest','back');time.sleep(.6);go('settings');time.sleep(.64)
    check('back and resume',value()[:3]==[58,False,True])
    snap('dirty')
    f=Path(probe('file'))
    assert f.is_relative_to(base) and f.is_file()
    backup=f.with_suffix('.before')
    f.rename(backup);f.mkdir()
    try:
        studio('save');time.sleep(.35)
        check('failure preserves pending draft','Falha' in probe('check') and value()[:3]==[58,False,True])
        snap('failure')
    finally:
        f.rmdir();backup.rename(f)
    studio('save');time.sleep(.4)
    print('retry',value(),probe('check'),flush=True)
    check('retry persists',value()[:3]==[58,False,False] and json.loads(f.read_text())['profiles'][-1]['bars'][0]['size']==58)
    snap('saved')
    hide()
    (out/'transactions.log').write_text(run('qs','log','-p',q,'--no-color'))
    stop();start();time.sleep(1.5)
    probe('setpage',13);time.sleep(.9)
    check('persisted restart',value()[:3]==[58,False,False])
    hide()
def navigation():
    for i in (0,3,1,2,4,6):
        profile(i)
        go('center');time.sleep(.95)
        layer_id=layer('qs-control-center')['address']
        check('active hit region',pose('center')['hits'])
        if i in (0,3):
            snap('controls'+str(i))
            sequence('profile'+str(i),lambda:go('settings'))
            snap('settings'+str(i))
            sequence('back'+str(i),lambda:ipc('pageTest','back'))
        else:
            go('settings');checkTrip('center','settings')
            ipc('pageTest','back');checkTrip('settings','center')
        check('same layer '+str(i),layer('qs-control-center')['address']==layer_id and pose('center')['hits'])
        hide()
    for edge in range(4):
        profile(1,edge,[32,40,68,52][edge])
        sequence('edge'+str(edge),lambda:go('center'))
        wait(lambda:pose('center').get('hits'),4)
        p=pose('center')
        print('Axis',p,flush=True)
        check('orientation '+str(edge),p['edge']==edge and p['joined'] and p['hits'])
        snap('edge'+str(edge));hide()
def routing():
    profile(0,mode='overlap')
    for k in ['settings','files','monitor']:
        go('launcher');time.sleep(.9)
        ipc('launchTest','choose',k)
        checkTrip('launcher',k)
        if k=='settings':check('deep link',value()[3]==1)
        if k=='files':
            probe('pin','true');go('center');time.sleep(.4)
            check('preserve pinned',pose('files').get('pinned'))
            probe('pin','false')
        hide()
    for mode in ['apart','overlapOnly','separate']:
        profile(0,mode=mode);go('launcher');time.sleep(.85)
        ipc('launchTest','choose','settings');checkTrip('launcher','settings',mode=='apart');hide()
    profile(3)
    run('notify-send','Aura','Central de notificações');time.sleep(.9)
    probe('history');checkTrip('banners','notices');hide()
    run('mpc','add','tone.flac');run('mpc','play');time.sleep(.6)
    go('media');time.sleep(.9);probe('expand');checkTrip('media','media');snap('expanded')
    hide();run('mpc','stop')
def fullscreen():
    profile(3)
    executable=Path("/usr/lib/qt6/bin/qml")
    if not executable.exists():
        print("SKIP fullscreen fixture (qml unavailable)",flush=True)
        return
    client=base/'Client.qml'
    client.write_text('import QtQuick\nWindow { title:"Aura QA"; color:"#161923"; visibility:Window.FullScreen }')
    app=sp.Popen([executable,client])
    try:
        wait(lambda:probe("fullscreen")=="true",6)
        go('center');time.sleep(.88)
        check("fullscreen popup detaches",pose("center").get("joined")==False)
        hide()
    finally:
        if app.poll() is None:app.terminate()
        app.wait(timeout=5)
    wait(lambda:probe("fullscreen")=="false",5)
def stress():
    profile(3,mode='different');go('center');time.sleep(.91)
    go('settings');time.sleep(.19)
    check('safe detach',pose('settings').get('joined')==False)
    probe('scene',0);time.sleep(.15)
    check('live composition detach',not pose('settings').get('joined'))
    for i in range(10):
        go('center' if i%2==0 else 'settings');time.sleep(.075)
    hide()
    check('close during reversal',not layer('qs-control-center'))
    probe('reduce','true');go('center');time.sleep(.3);go('settings');time.sleep(.1)
    check('reduced motion',pose('settings')['phase']==1)
    hide();probe('reduce','false')
    run('hyprctl','output','create','headless','AURA-SECOND');time.sleep(.8)
    profile(4,mode='second')
    run('hyprctl','dispatch',"hl.dsp.focus({monitor='AURA-SECOND'})");time.sleep(.32)
    go('center');time.sleep(.9);go('settings');time.sleep(.19)
    run('hyprctl','output','remove','AURA-SECOND');time.sleep(.9)
    check('disconnect during transition',not layer('qs-control-center'))
inject('shell.qml','target: "bench"','function scene(i:int):void{Composition.apply(G.preset(i))}')
try:
    start();time.sleep(1.5)
    fullscreen()
    routing()
    profile(0)
    transactions()
    navigation()
    stress()
finally:
    (out/'qs.log').write_text(run('qs','log','-p',q,'--no-color'))
    stop()
bad=[line for line in (out/'qs.log').read_text().splitlines() if 'WARN scene' in line or 'ERROR' in line]
previous=(out/'transactions.log').read_text().splitlines()
bad.extend(l for l in previous if ('WARN scene' in l or 'ERROR' in l) and not ('Write of ' in l and '/composition.json failed:' in l))
check('runtime log',not bad)
