"""Exercise production navigation inside tests/session.py. Keep probes out of the shell."""
from bench import *

src, out = map(Path,sys.argv[1:3])
place(src)
def inject(file,mark,text):
    path = q / file
    buf = path.read_text()
    assert mark in buf
    path.write_text(buf.replace(mark,mark+'\n'+text,1))

inject("shell.qml",'target: "bench"',"""
        function open(k:string):void{
            if(k==="clipboard") Utilities.open(k)
            else if(k==="emoji") EmojiPickerState.open()
            else Composition.hosts["AURA-STAGE"].togglePanel(k)
        }
        function profile(n:int):void{
            const p=G.preset(n)
            p.motion.curve="smooth"
            p.motion.duration=900
            if (n===0) for (const k of ["launcher","monitor","files","settings","games"]) {
                if(!p.popups[k])continue
                p.popups[k].pos=0
                p.popups[k].edge=0
                p.popups[k].style="floating"
            }
            Composition.apply(p)
        }
        function hide():void{
            Utilities.closePanels()
            EmojiPickerState.close()
            Utilities.page=""
        }
        function pose():string{
            const s=Composition.panels.filter(p=>p?.interactive && p.visible && p.showingSurface)
            return JSON.stringify(s.map(p=>{
                const state=p.snapshot(), l=p.display
                return {key:p.surfaceKey, origin:l.origin, from:p.trip?.from.key, rect:state.rect,
                    hits:l.mask.regions.some(r=>r.width>0), active:p.viewport.activeFocus,
                    cap:state.caps,ink:state.ink.a, opacity:state.opacity,phase:p.phase,focus:l.contentItem.Window.window?.activeFocusItem!==null}
            }))
        }
""")
path=q/'shell.qml'
path.write_text('import "core/Geometry.js" as G\n'+path.read_text())
inject('shell/launcher/LauncherPopup.qml','target:"benchSearch"',"""
            function choose(id:string):void{
                query.text=id==="settings" ? "s: screen frame" : "cmd: "+(id==="clipboard"?"":"open ")+id
                const result=page.results.find(x=>id==="settings"?x.data?.[0]==="frame":x.data===id)
                if (!result) throw Error("Missing action "+id)
                router.run(result)
            }
""")
inject('shell/settings/SettingsPopup.qml','id: page','IpcHandler {target:"backTest";function back():void{page.panel.navigate(false)}}')
data={}
def check(test,result):
    if not result:raise AssertionError(test)
    print('PASS',test,flush=True)
def scene(index):
    probe('profile',index)
    time.sleep(.45)
def pose():
    row=json.loads(probe("pose"))
    assert len(row)==1,row
    return row[0]
def show(key):
    probe("open",key)
    time.sleep(1.1)
    assert pose()['key']==key
def hide():
    probe('hide')
    time.sleep(.8)
def go(key):probe('open',key)
def record(a,b,action):
    prev=pose()
    assert prev['key']==a
    ns=prev["origin"]
    addr=layer(ns)['address']
    folder=out/(a+'-'+b)
    folder.mkdir()
    def shot(i):
        return sp.Popen(['grim','-l','1','-s','.625','-g','0,0 1920x1080',str(folder/f'{i:02}.png')])
    assert shot(0).wait()==0
    start_time=clock()
    action()
    latency=1000*(clock()-start_time)
    start_time=clock()
    samples=[]
    tasks=[]
    for i in range(1,12):
        time.sleep(max(0,start_time+.094*i-clock()))
        tasks.append(shot(i))
        p=pose()
        samples.append(p)
        assert p["origin"]==ns and p["key"]==b and layer(ns)['address']==addr,p
        assert p['ink']>.4 and p['opacity']>.95 and p['hits'],p
        assert min(p['rect']['w'],p['rect']['h'])>20,p
    assert all(t.wait()==0 for t in tasks)
    check(folder.name+' destination focus',pose()['active'] and pose()['focus'])
    data[folder.name]=dict(dispatch_ms=round(latency,2),poses=samples)
    (out/'motion.json').write_text(json.dumps(data,indent=2))
    wait(lambda:pose()["phase"]==1,2)
    check(folder.name+' stable native layer, opacity, mask and geometry',any(p.get("from")==a for p in samples) and pose()["phase"]==1)
def burst():
    for i in range(18):
        go(('notices','media','center')[i%3])
        time.sleep(.055)
try:
    start();time.sleep(1.5)
    assert not run("hyprctl","configerrors")
    run("hyprctl","dismissnotify","1")
    scene(0);show('launcher')
    record('launcher','settings',lambda:ipc('benchSearch','choose','settings'))
    record('settings','center',lambda:ipc('backTest','back'))
    hide();scene(3);show('center')
    for a,b in [('center','notices'),('notices','media'),('media','center')]:
        record(a,b,lambda:go(b))
    same=layer('qs-control-center')['address']
    data['burst']=sample(action=burst)
    time.sleep(1.1)
    check('rapid retarget without remap',layer('qs-control-center')['address']==same and pose()['key']=='center')
    hide();scene(0)
    for key in ['files','monitor','clipboard']+(['games'] if (q/'core/Gaming.qml').exists() else []):
        show('launcher')
        record('launcher',key,lambda:ipc('benchSearch','choose',key))
        hide()
    show('clipboard')
    record('clipboard','emoji',lambda:go('emoji'))
    hide()
    check('released layers',not json.loads(probe('pose')))
finally:
    (out/'qs.log').write_text(run('qs','log','-p',q,'--no-color'))
    stop()
check('runtime log',not any('ERROR' in l or 'WARN scene' in l for l in (out/'qs.log').read_text().splitlines()))
