"""Temporary probes on the private Wayland desktop only. Launch via tests/session.py."""
from bench import *
src,out=map(Path,sys.argv[1:3])
mode=sys.argv[3]
place(src)
assert len(json.loads(run('hyprctl','-j','monitors')))==1 and 'AURA-STAGE' in run('hyprctl','monitors')
assert not run('hyprctl','configerrors')
run('hyprctl','dismissnotify','1')
assert 'aura_qa' in run('pactl','get-default-sink')
docs=home/'Documents'
docs.mkdir(exist_ok=True)
for i in range(350):(docs/f'Frequency {i}.md').touch()
def inject(file,mark,text,before=False):
    p=q/file
    s=p.read_text()
    assert mark in s,mark
    p.write_text(s.replace(mark,text+mark if before else mark+text,1))
def call(*args):return ipc('benchSearch',*args)
def info():return json.loads(call('info'))
def find(word):return call('find',word)
def toggle():ipc('panels','launcher')
def pcm(*args):run('mpc',*args)
def ready():return 'target benchSearch' in run('qs','-p',q,'ipc','show')
def show():
    toggle()
    wait(lambda:layer("qs-launcher") and ready())
    time.sleep(.65)
def check_focus():
    if not info()['focus']:
        save('focusDiagnostic',json.loads(call('focusInfo')))
        wait(lambda:info()['focus'])
def close():
    toggle()
    wait(lambda:not layer("qs-launcher"))
def save(name,v):
    data[name]=v
    (out/'data.json').write_text(json.dumps(data,indent=2))
    print(name,str(v)[:155],flush=True)
def thread_ticks():
    pid=next(k for k,v in children().items() if v[0]=='shell')
    result={}
    for f in Path('/proc',pid,'task').iterdir():
        try:
            t=f.joinpath('stat').read_text().rsplit(')',1)[1].split()
            result[f.name]=('gui' if f.name==pid else (f/'comm').read_text().strip(),int(t[11])+int(t[12]))
        except OSError:pass
    return result
def measure(action=None,sec=1.6):
    a=thread_ticks()
    v=sample(sec,action)
    b=thread_ticks()
    threads={}
    for k,(name,x) in b.items():
        if k in a and x>a[k][1]:
            threads[name]=round(threads.get(name,0)+100*(x-a[k][1])/os.sysconf('SC_CLK_TCK')/v['seconds'],2)
    v['threads']=threads
    return v
def bridge():
    return sp.Popen([sys.executable,'-B','mediafixture.py'])
data={}
popup='shell/launcher/LauncherPopup.qml'
inject('shell.qml','target: "bench"', '''
        function prefs(section:bool,spectrum:bool):void{
            LauncherConfig.save("options",Object.assign({},LauncherConfig.options,{playing:section,spectrum}))
            DesktopPrefs.set("audio","bars",29)
        }
        function watch():string{return JSON.stringify({active:MediaSession.playing,external:!!MediaSession.player,available:MediaSession.available,
            bars:LockData.bars.length,leases:LockData.spectra,observers:MediaSession.observers,open:Music.presented})}
''')
inject(popup,'target:"benchSearch"', '''
            function info():string{return JSON.stringify({opening:panel.qa,index:engine.index,rows:engine.results.length,version:engine.generation,
                focus:query.activeFocus,first:engine.firstMs,done:engine.doneMs,busy:engine.busy,offset:list.contentY,
                id:engine.current?.id||"",key:engine.sourceId,player:!!qaPlayer.item})}
            function focusInfo():string{return JSON.stringify({
                active:query.Window.window?.active, focus:query.focus, page:page.activeFocus, enabled:query.enabled,
                owner:String(query.Window.window?.activeFocusItem), showing:panel.showingSurface, armed:panel.display?.armed, retried:panel.display?.triedFocus})}
            function refocus():void{query.forceActiveFocus()}
            function down(i:int):void{page.select(i%Math.max(1,page.results.length))}
''')
inject(popup,'active: engine.active && panel.opts.playing','id: qaPlayer\n                ',True)
def state():return json.loads(probe('watch'))
def matrix():
    external=None
    try:
        for name in ['stopped','paused','mpd','spectrum','hidden','musicOpen','musicClosed','mpris','mprisHidden']:
            if name=='paused':
                pcm('add','tone.flac');pcm('play');pcm('seek','25');pcm('pause')
            if name=='mpd':pcm('play')
            if name in ['mpd','spectrum','hidden','musicOpen','musicClosed']:pcm('seek','30')
            if name=='musicOpen':
                ipc('music','mini')
                wait(lambda:st()['music'])
            if name=='musicClosed':
                probe('player','close')
                wait(lambda:not st()['music'])
            if name=='mpris':
                pcm('clear')
                external=bridge()
                wait(lambda:state()['external'] and state()['active'])
                time.sleep(1.25)
            probe("prefs",str(name not in ['hidden','mprisHidden']).lower(),str(name=='spectrum').lower())
            time.sleep(.4)
            show()
            check_focus()
            a=state()
            assert a['active']==(name not in ['stopped','paused']),a
            before=info()
            idle=measure(sec=2)
            after=info()
            times=[]
            def typing():
                for text in ['f','fi','fir','fire','firef','fire','fir','fi','f','']*2:
                    times.append(elapsed(lambda:find(text)))
            def nav():
                for n in range(18):call('down',n)
            row=dict(idle=idle,start=a,initial=before,settled=after,navigation=measure(nav),typing=measure(typing),dispatch=times)
            save(name,row)
            close()
            time.sleep(.25)
            assert not state()['leases']
    finally:
        if external:external.terminate();external.wait(4)
def run_suite():
    start();time.sleep(2)
    wait(lambda:st()['online'])
    try:
        {"matrix":matrix,"inspect":inspect,"render":render,"input":input_suite,
         "visual":visual,"stress":stress,"costs":costs,"focus":focus,"enter":focus}[mode]()
    finally:
        lines=logs()
        (out/'qs.log').write_text('\n'.join(lines))
        stop()
    assert not any('WARN scene' in x or 'ERROR' in x for x in lines)
if mode!='matrix':
    inject(popup,'id: panel',"""
    property var qa: ({})
    onRequestedVisibleChanged:if(requestedVisible)qa={requested:Date.now()}
""")
    inject(popup,'import QtQuick\n','import QtTest as QA\n')
    inject(popup,'id: page','''
        property var record: ({})
        property var steps: []
        property int step: 0
        property bool muteWave: false
        QA.TestEvent { id: events }
        function count(k) { record[k]=(record[k]||0)+1 }
        property var activeWindow: page.Window.window
        Connections {
            target: query
            function onActiveFocusChanged(){if(query.activeFocus&&!panel.qa.focusSignal)panel.qa.focusSignal=Date.now()}
        }
        Connections {
            target: page.activeWindow
            function onFrameSwapped(){
                if(!panel.qa.results && page.results.length)panel.qa.results=Date.now()
                if(!panel.qa.displayed && panel.pose.opacity>0 && page.opacity>0 && panel.viewport.opacity>0)
                    panel.qa.displayed=Date.now()
                if(!panel.qa.focus && query.activeFocus)panel.qa.focus=Date.now()
                if(!panel.qa.interactive && query.activeFocus && query.enabled && panel.viewport.opacity>0)
                    panel.qa.interactive=Date.now()
                const r=page.record, now=Date.now()
                if (!r.frames) return
                r.frames.push(now)
                if(r.input.length>(r.swaps[r.swaps.length-1]?.[0]||0))r.swaps.push([r.input.length,now])
            }
        }
        Connections {
            target: Music
            function onNowChanged(){page.count("metadata")}
            function onCoverChanged(){page.count("cover")}
        }
        Connections {
            target: MediaSession
            function onPositionChanged(){page.count("position")}
            function onTitleChanged(){page.count("title")}
            function onArtChanged(){page.count("url")}
        }
        Connections {
            target: LockData
            function onBarsChanged(){page.count("samples")}
        }
        Connections {
            target: panel
            function onLocationChanged(){page.count("placement")}
            function onCapsChanged(){page.count("corners")}
            function onPanelHeightChanged(){page.count("height")}
        }
        Connections {
            target: page
            function onResultsChanged(){page.count("model");if(page.results?.length&&!panel.qa.results)panel.qa.results=Date.now()}
        }
        Timer {
            id: driver
            repeat: true
            onTriggered: {
                const x=page.steps[page.step++], r=page.record
                const start=Date.now()
                if (x==="down" || x==="up" || x==="escape" || x==="menu" || x==="tab")
                    page.handle({key:({down:Qt.Key_Down,up:Qt.Key_Up,back:Qt.Key_Backspace,escape:Qt.Key_Escape,menu:Qt.Key_Menu,tab:Qt.Key_Tab})[x],modifiers:0})
                else if(x==="back")query.remove(Math.max(0,query.text.length-1),query.text.length)
                else if(x.length===1)query.insert(query.text.length,x)
                else if(x.startsWith("hover"))events.mouseMove(list,94,Number(x.slice(5)),0,0,0)
                else if(x==="scroll" || x==="reverse")events.mouseWheel(list,100,100,0,0,0,x==="scroll"?-120:120,0)
                else if(x==="context")page.context(engine.current)
                else if(x==="dismiss")page.contextual=null
                else if(x==="narrow")LauncherConfig.set("width",570)
                else if(x==="wide")LauncherConfig.set("width",780)
                else query.text=x
                r.input.push([x,start,Date.now(),engine.generation,engine.index,query.text,list.contentY,engine.firstMs,engine.doneMs])
                if(page.step===page.steps.length)stop()
            }
        }
''')
    inject(popup,'target:"benchSearch"', '''
            function qaStart(payload:string):int {
                const job=JSON.parse(payload)
                driver.stop()
                page.record={frames:[],input:[],swaps:[],t0:Date.now()}
                page.steps=job.steps
                page.step=0
                driver.interval=job.ms
                if(page.steps.length)driver.start()
                return page.steps.length
            }
            function stats():string{return JSON.stringify({data:page.record,done:!driver.running,offset:list.contentY,menu:page.menu})}
            function keyProbe():void{
                events.keyClickChar("q",0,0)
                events.keyClick(Qt.Key_Backspace,0,0)
                events.keyClick(Qt.Key_Down,0,0)
            }
            function mute(v:bool):void{page.muteWave=v}
            function activate(id:string):void{
                const r=page.results.find(x=>id==="settings"?x.data?.[0]==="frame":x.data===id)
                if(!r)throw Error("No command "+id)
                router.run(r)
            }
''')
    inject(popup,'delegate: ResultRow {','''
                            Component.onCompleted:page.count("created")
                            Component.onDestruction:page.count("destroyed")
''')
    inject(popup,'sourceComponent: LauncherPlayer {','''
                    Component.onCompleted:page.count("startPlayer")
                    Component.onDestruction:page.count("stopPlayer")
''')
    if mode in ('inspect','render'):
        inject('shell/launcher/LauncherPlayer.qml','id: player','\n    property bool qaMute: false')
        inject('shell/launcher/LauncherPlayer.qml','waveMotion: ','!player.qaMute && ')
        inject(popup,'sourceComponent: LauncherPlayer {','\n                    qaMute: page.muteWave')
    inject(popup,'id: engine','\n            onGenerationChanged:page.count("search")')
    inject(popup,'id: list','\n                        onHeightChanged:page.count("listSize")')
    inject('shell/launcher/ResultRow.qml','id: hit','\n            onEntered: row.qaHover()')
    inject('shell/launcher/ResultRow.qml','id: row','\n    signal qaHover()')
    inject(popup,'delegate: ResultRow {','\n                            onQaHover:page.count("hover")')
if mode=='stress':
    # Changes to bar slot measurements can publish a fresh location object
    # independently of the launcher. Track actual bounds and slot changes too.
    inject(popup,'id: page',"""
        readonly property string qaBounds: JSON.stringify([panel.location.body,panel.location.bounds,panel.location.e,panel.location.r])
        onQaBoundsChanged: if (record) count("bounds")
        Connections {
            target: panel.host
            function onSourcesChanged(){page.count("anchors")}
        }
    """)
def stats():return json.loads(call('stats'))
def play(steps,ms):
    answer=call("qaStart",json.dumps(dict(steps=steps,ms=ms)))
    assert answer==str(len(steps)),answer
def trace(name,steps=(),ms=40,sec=0):
    play(steps,ms)
    load=measure(sec=sec or len(steps)*ms/1000+.18)
    v=stats()
    if not v['done']:
        wait(lambda:stats()['done'])
        v=stats()
    v['load']=load
    r=v["data"]
    assert "frames" in r,v
    print(name,round(load['cpu'],1),len(r['frames']),{k:v for k,v in r.items() if isinstance(v,int)},flush=True)
    save(name,v)
def song():
    pcm('clear');pcm('add','tone.flac');pcm('play');pcm('seek','30')
    wait(lambda:st()['play'])
def inspect():
    song()
    for level in ['mpd','spectrum','hidden']:
        probe('prefs',str(level!='hidden').lower(),str(level=='spectrum').lower())
        show()
        trace(level,sec=2.1)
        call('mute','true')
        time.sleep(.45)
        trace(level+'-static-wave',sec=2.1)
        call('mute','false')
        trace(level+'-keys',list('firefox')+['back']*7+['down']*6+['up']*6)
        trace(level+'-scroll',['scroll']*8+['reverse']*8+['hover'+str(60*i) for i in range(1,5)])
        find('m: frequency')
        time.sleep(.7)
        trace(level+'-music',sec=1.25)
        close()
def opening(n):
    t=time.time_ns()//1000000
    shot=dict(mapped=timed(toggle,lambda:layer("qs-launcher")),epoch=t)
    wait(ready)
    time.sleep(.56)
    v=info()
    shot.update(v["opening"])
    shot["first"]=v["first"]
    shot["focusEnd"]=v["focus"]
    if mode in ("focus","enter"):shot["retried"]=json.loads(call("focusInfo")).get("retried")
    if not v['focus']:
        shot['diag']=json.loads(call("focusInfo"))
        time.sleep(.45)
        shot['lateFocus']=info()['focus']
    return shot
def closing(shot):
    shot['close']=timed(toggle,lambda:not layer("qs-launcher"))
    time.sleep(.17)
def input_suite():
    save('closed',measure(sec=2))
    openings=[]
    for i in range(3):
        shot=opening(i)
        openings.append(shot)
        if i<2:closing(shot)
    save("openings",openings)
    save("openIdle",measure(sec=2))
    for k in ['stopped','paused','playing','spectrum','hidden']:
        if k=='paused':
            song();pcm('pause')
        if k=='playing':pcm('play')
        probe('prefs',str(k!='hidden').lower(),str(k=='spectrum').lower())
        time.sleep(.75)
        trace(k+'-typing',(list('firefox')+['back']*7)*2,35)
        trace(k+'-selection',(['down']*9+['up']*9),45)
        trace(k+'-scroll',['scroll']*12+['reverse']*12,35)
        save(k+'-focus',info()['focus'])
    probe('prefs','true','false');time.sleep(.5)
    trace("hover",['hover'+str(y) for y in (50,115,178,239,121,60)]*3)
    trace("context",['menu','escape']*5,90)
    trace("providers",['a: term','m: frequency','s: audio','f: Frequency','e: heart','p: qs','g: installed','c: 2+3','']*2,155)
    trace("size",["narrow","wide"]*2,350)
    rows={}
    for term in ["a: fire","s: audio","m: frequency","f: Frequency","e: heart","p: qs","b:","h:","t: 1m","w:","g: installed","cmd: open","c: 2+3","frequency"]:
        find(term)
        wait(lambda:info()['done']>=0)
        r=info()
        rows[term]=[r['first'],r['done'],r['rows']]
    save('sources',rows)
    find('');time.sleep(.4)
    closing(openings[-1])
    pcm('clear')
    time.sleep(.85)
    save('warmMemory',measure(sec=1.5))
    for i in range(7):
        shot=opening(i)
        find('a: fire')
        find('')
        closing(shot)
        openings.append(shot)
    save('openings',openings)
    time.sleep(1)
    save('retained',measure(sec=2))
    assert all(shot["focusEnd"] for shot in openings)
    assert all(value for key,value in data.items() if key.endswith("-focus"))
def visual():
    song()
    probe('prefs','true','true')
    def frames(s,cb,count=14):
        path=out/s
        path.mkdir()
        jobs=[]
        cb()
        t=clock()
        for i in range(count):
            time.sleep(max(0,t+.085*i-clock()))
            jobs.append(sp.Popen(['grim','-l','1','-s','.625','-g','0,0 1920x1080',path/f'{i:02}.png']))
        assert all(j.wait(timeout=8)==0 for j in jobs)
    frames('open',toggle)
    wait(ready)
    run('grim','-g','0,0 1920x1080',out/'home.png')
    frames('typing',lambda:play(list("firefox")+["back"]*7,64))
    frames('selection',lambda:play(["down"]*7+["up"]*6,70))
    frames('wheel',lambda:play(['scroll']*12+['reverse']*12,40))
    find('m: frequency')
    frames('art',lambda:None)
    run('grim','-g','0,0 1920x1080',out/'music.png')
    frames('actions',lambda:play(['menu','down','up','escape'],210))
    frames('sources',lambda:play(['f: Frequency','a: fire','c: 2+3','g: installed','s: screen frame'],275),20)
    wait(lambda:info()['id']=='settings/frame')
    frames('settings',lambda:call('activate','settings'))
    probe('hideAll')
    time.sleep(.7)
    for dest in ['files','monitor','games']:
        show()
        find('cmd: open '+dest)
        time.sleep(.4)
        frames(dest,lambda:call('activate',dest))
        probe('hideAll')
        time.sleep(.8)
inject('shell.qml','target: "bench"',"""
        function pinFiles():void { Files.pinned=true }
        function pinMonitor():void { Monitor.pinned=true }
        function hideAll():void { Utilities.closePanels(); Files.close(); Monitor.close() }
""")
def render():
    # Cost isolation only, with an inert static scene. The second run omits
    # the offscreen clipping pass in the throwaway private copy.
    host=q/'design/SurfaceHost.qml'
    original=host.read_text()
    song()
    for key in ('round','direct'):
        if key=='direct':
            stop()
            host.write_text(original.replace('ClippingRectangle {','Rectangle {\n            readonly property Item contentItem: this',1))
            start()
            wait(lambda:st()["play"] and layer("aura-bar"))
        probe('prefs','true','false')
        show()
        trace(key,sec=2.6)
        trace(key+'-select',['down']*8+['up']*8,55)
        trace(key+'-type',(list('firefox')+['back']*7)*2,40)
        close()

if mode=='stress':
    # Force a genuinely late, non-cooperative response through the normal
    # protocol. Neither sleep nor the hooks below enter the installed shell.
    worker=q/'shell/launcher/worker.py'
    inject('shell/launcher/worker.py',"        if op=='files':",f"""
            if req.get('query')=='slow':
                import time
                Path({str(base/'slow-started')!r}).touch()
                time.sleep(1.25)
""")
    worker.write_text(worker.read_text().replace('if not stop.is_set():',
        "if not stop.is_set() or req.get('query')=='slow':"))
    inject('shell/launcher/LauncherEngine.qml','r = JSON.parse(line);',
        '\n                    if (r.op==="files" && r.token!==engine.generation) console.log("QA_LATE_FILE")')

def stress():
    def steady(name):
        trace(name,sec=2.25)
        r=data[name]['data']
        assert r.get('position',0)>0
        assert not r.get('placement') or r.get('anchors'),r
        for k in ('bounds','corners','height','listSize','search','model','created','destroyed',
                  'startPlayer','stopPlayer','cover','metadata','title','url'):
            assert not r.get(k), (name,k,r[k])
    song()
    probe('prefs','true','false')
    show()
    steady('steady')
    trace('scroll',['scroll']*7,60)
    assert data['scroll']['offset']>0
    trace('keys',list('firefox')+['back']*7+['down','up'],65)
    r=data['keys']['data']
    assert not r.get('placement') or r.get('anchors'),r
    assert r['search']==14 and not any(r.get(k) for k in ('startPlayer','stopPlayer','bounds','corners'))
    assert r['input'][-2][4]==1 and r['input'][-1][4]==0
    find('a: ')
    time.sleep(.4)
    check_focus()
    call('keyProbe')
    assert info()['index']==1 and info()['focus'],info()
    assert not state()['observers'] and not state()['leases'],state()
    find('')
    probe('prefs','true','true')
    wait(lambda:state()['bars']>0 and state()['leases'])
    time.sleep(.7)
    steady('bars')
    assert data['bars']['data'].get('samples',0)>0
    # Returning from a short query should not pay for a cold CAVA start.
    cava=lambda:{pid for pid,x in children().items() if x[0]=='cava'}
    before=cava()
    trace('quick-clear',['a: fire','','a: fire',''],100)
    assert before and cava()==before
    find('f: slow')
    wait(lambda:(base/'slow-started').exists())
    t=clock()
    find('c: 16*16')
    wait(lambda:info()['id']=='calc/result')
    save('superseded_ms',round((clock()-t)*1000))
    assert data['superseded_ms']<1000 and info()['focus']
    assert not state()['observers']
    wait(lambda:not state()['leases'],1.25)
    wait(lambda:'QA_LATE_FILE' in run('qs','log','-p',q,'--no-color'))
    assert info()['id']=='calc/result' and not info()['busy']
    probe('prefs','true','false')
    close()
    wait(lambda:not ready() and not state()['observers'])
    for i in range(4):
        ipc("music","mini")
        wait(lambda:st()['music'])
        time.sleep(.45)
        show()
        check_focus()
        close()
        probe("player","close")
        time.sleep(.4)
        show()
        check_focus()
        close()
    pcm('clear')
    ext=bridge()
    try:
        wait(lambda:state()['external'] and state()['active'])
        time.sleep(1.25)
        show()
        steady('external')
        close()
    finally:
        ext.terminate()
        ext.wait(4)
    ipc('gaming','toggle')
    show()
    find('g: installed')
    wait(lambda:info()['done']>=0)
    probe('light',1)
    time.sleep(.65)
    assert info()['focus'] and info()['key']=='games'
    close()
    ipc('gaming','toggle')
    ipc("files","directory",str(home))
    wait(lambda:st()['ready'] and not st()['loading'])
    probe('pinFiles')
    ipc('monitor','open','overview')
    wait(lambda:layer('aura-monitor'))
    probe('pinMonitor')
    show()
    assert layer('aura-monitor')
    target=home/'Copies'
    target.mkdir()
    assert st()['ready']
    probe('transfer',docs,target)
    trace('copy',list('fire')+['back']*4,65)
    wait(lambda:(target/docs.name).exists() and not st()['jobs'],12)
    assert len(list((target/docs.name).iterdir()))>=350 and info()['focus']
    close()
    probe('hideAll')
    save('released',state())

if mode=='costs':
    inject('shell/settings/SettingsPopup.qml','id: page','\n        IpcHandler {target:"qaSettings";function present():bool{return page.visible}}')
    applications=base/'qa-data/applications'
    applications.mkdir(exist_ok=True)
    for i in range(600):
        (applications/f'studio{i}.desktop').write_text(
            f'[Desktop Entry]\nType=Application\nName=Studio {i}\nExec=/usr/bin/true\nIcon=folder\nCategories=Utility;\n')
    engine='shell/launcher/LauncherEngine.qml'
    inject(engine,'id: engine','''
    property var costs: ({})
    function add(name,v) {
        const a=costs[name] || (costs[name]=[])
        a.push(v)
    }
    ''')
    for name in ('local','rank'):
        mark='function '+name+'(p,'+('rows,' if name=='rank' else '')+'ctx) {'
        inject('shell/launcher/Providers.js',mark,'''
    const t=Date.now()
    try { return measured'''+name+'''(...arguments) }
    finally { ctx.add("'''+name+'''-"+p.id,Date.now()-t) }
}
'''+mark.replace('function ','function measured'))
    inject(engine,'function publish() {','''
        const t=Date.now()
        try { publishBody() } finally { add("publish", Date.now()-t) }
    }
    function publishBody() {''')
    inject(engine,'function send(req) {','\n        add("sent-"+req.op,Date.now())')
    inject(engine,'r = JSON.parse(line);','''
                    engine.add("received-"+r.op,Date.now())
                    engine.add("length-"+r.op,line.length)
                    if (r.ms!==undefined) engine.add("worker-"+r.op,r.ms)''')
    inject('shell/launcher/worker.py','def run(req, stop):','\n    import time\n    began=time.monotonic()')
    inject('shell/launcher/worker.py',"dict(op=op,token=req['token'],",'ms=round(1000*(time.monotonic()-began),2),')
    inject(popup,'target:"benchSearch"','''
            function costs():string{return JSON.stringify({apps:engine.apps.length,samples:engine.costs})}
    ''')
def costs():
    song()
    show()
    trace("load",['a: studio','a: studio 4','a: studio 49','a: studio','studio','studio 4','studio 49','']*4,100)
    for query in ('f: Frequency','f: Frequency 1','f: Frequency 32','f: Frequency 3','f: Frequency 2'):
        find(query)
        wait(lambda:info()['done']>=0)
    result=json.loads(call('costs'))
    save('costs',result)
    assert result['apps']>=600 and len(result['samples']['worker-files'])>=5
    find('s: screen frame')
    wait(lambda:info()['id']=='settings/frame')
    save("settings_ms",timed(lambda:call('activate','settings'),lambda:'target qaSettings' in run('qs','-p',q,'ipc','show')))
    probe('hideAll')

if mode=='enter':
    # Qt sometimes activates the only window even with no keyboard request.
    # Withhold that early signal and the field until the real retry runs.
    # Afterward both window activation and field focus must be genuine.
    inject('design/SurfaceHost.qml','WlrLayershell.keyboardFocus: ','triedFocus && ')
    inject('design/SurfaceHost.qml','property bool triedFocus: false',"""
    property bool testReleased: false
    Timer {
        interval: 70
        running: layer.triedFocus && !reoffer.running && !layer.testReleased
        onTriggered: layer.testReleased = true
    }
    """)
    inject('design/SurfaceHost.qml','readonly property bool entered: ','testReleased && ')
    inject(popup,'id: query','\n                        enabled: !!panel.display?.testReleased')

def focus():
    shots=[]
    for i in range(4 if mode=="enter" else 16):
        shot=opening(i)
        if not shot['focusEnd'] and mode=='focus':
            print("MISS",i,shot,flush=True)
            call('refocus')
            time.sleep(.15)
            shot['after']=json.loads(call('focusInfo'))
            print('RETRY',shot['after'],flush=True)
        shots.append(shot)
        find('a: fire')
        find('')
        closing(shot)
    save('openings',shots)
    assert all(v['focusEnd'] for v in shots)
    if mode=='enter':assert all(v['retried'] for v in shots)
run_suite()
