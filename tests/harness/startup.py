"""AURA XIV. Only manipulate the shell and state in the disposable Wayland session."""
from bench import *
import re

project, out = map(Path, sys.argv[1:3])
state = None
runs = []
verify()


def inject(name, anchor, text):
    path = q/name
    src = path.read_text()
    assert anchor in src, name
    path.write_text(src.replace(anchor, anchor + '\n' + text, 1))


def install(src, candidate=True):
    if q.exists():
        shutil.rmtree(q)
    shutil.copytree(src/'quickshell', q, ignore=shutil.ignore_patterns('__pycache__', '*.generated.*'))
    inject('shell/bar/EdgeStrip.qml', '    id: strip', '''
    Connections {
        target: plate.Window.window
        property bool reported: false
        function onFrameSwapped() {
            if (!reported && strip.lane && strip.packedLane === strip.lane) {
                reported = true
                console.info("QA bar", Date.now(), strip.screen.name)
            }
        }
    }''')
    inject('shell/launcher/LauncherPopup.qml', 'id: query', '''
                        Connections {
                            target: query
                            function onActiveFocusChanged() { if (query.activeFocus) console.info("QA focus", Date.now()) }
                        }''')
    if not candidate:
        return
    f = q/'shell.qml'
    f.write_text('import "core/Geometry.js" as G\nimport "core/DesktopLayout.js" as D\n'+f.read_text())
    inject('shell.qml', '    id: root', '''
    IpcHandler {
        target: "qaBoot"
        function profile(i:int):void {Composition.apply(G.preset(i))}
        function widgets():void {DesktopLayouts.commit([{name:"Demo",layout:D.preset(0)}],"Demo")}
        function edit(): void { Utilities.settings(15) }
        function hide(): void { Utilities.closePanels() }
        function status(): string {
            return JSON.stringify({reason:Startup.reason, loaded:Startup.desktopLoaded,
                active:Startup.running, state:Quickshell.stateDir, prefs:DesktopPrefs.values.startup,
                base:Theme.base.toString(), ink:Theme.primary.toString(), reduced:Motion.reduced,
                seed:Appearance.seed.toString(), preset:Composition.data.active, saved:!DesktopPrefs.writing})
        }
    }
    Connections {
        target: Startup
        function onRunningChanged() { console.info(Startup.running ? "QA show" : "QA finish", Date.now(), Startup.reason) }
        function onReadyChanged() { if (Startup.ready) console.info("QA ready", Date.now()) }
        function onDesktopLoadedChanged() { if (Startup.desktopLoaded) console.info("QA loaded", Date.now(), Startup.reason) }
    }''')
    inject("StartupSurface.qml","PanelWindow {","    id: display")
    inject("StartupSurface.qml","    id: display",'    Component.onDestruction: console.info("QA released", Date.now())')
    inject('StartupSurface.qml', '    StartupSplash {', '''
        Connections {
            target: indicator.Window.window
            property bool seen: false
            function onFrameSwapped() {
                if (!seen) console.info("QA splash", Date.now(),display.modelData.name,indicator.backdrop,indicator.ink)
                seen = true
            }
        }''')
    f = q/'shell/settings/StartupSettings.qml'
    f.write_text('import Quickshell.Io\n'+f.read_text())
    inject('shell/settings/StartupSettings.qml', '    id: studio', '''
    IpcHandler {
        target: "qaEdit"
        function state():string {return JSON.stringify([studio.dirty, save.enabled, studio.valid, studio.draft])}
        function set(field:string, value:string):string {
            studio.change(field, field==="sequence" ? value.split("|") : JSON.parse(value))
            return JSON.stringify(studio.draft[field])
        }
        function page(i:int):void {studio.section = i}
        function commit():void {if (save.enabled) save.clicked()}
        function defaults():void {studio.reset()}
    }''')


def configure(prefs=None, reduced=False, light=False):
    state.mkdir(parents=True, exist_ok=True)
    data = dict(version=1, groups=dict(startup=prefs or {}, motion=dict(reduce=reduced),
                                     components=dict(scheme=int(light)), utilities=dict(retention=63)))
    (state/'desktop-preferences.json').write_text(json.dumps(data))


def marks(log, start):
    text = log.read_text()
    return {k:int(t)-start for k,t in re.findall(r'QA (\w+) (\d{13})', text)}


def launch(name, session=True, missing=False, cold=False):
    env = dict(os.environ, AURA_SESSION_START='1' if session else '0')
    if missing:
        env['MPD_HOST'] = str(runtime/'missing')
    cache = base/'qa-cache'/'startup-qml'
    if cold and cache.is_dir():
        shutil.rmtree(cache)
    env['QML_DISK_CACHE_PATH'] = str(cache)
    log = out/(name+'.log')
    with log.open('w') as stream:
        start = time.time_ns()//1000000
        p = sp.Popen(['qs','-p',q],stdout=stream,stderr=sp.STDOUT,env=env)
    return p,log,start


def close(p, log):
    stop()
    p.wait(5)
    problems = [x for x in log.read_text().splitlines() if 'WARN scene' in x or 'ERROR' in x]
    assert not problems, problems[:5]
    if log.stem != "timeout":
        assert "desktop frame timeout" not in log.read_text(), log


def status():
    return json.loads(ipc("qaBoot","status"))


def available():
    return ipc("lock","isLocked")=="false"


def settled(log, start):
    wait(lambda: 'bar' in marks(log,start))
    wait(lambda: 'show' not in marks(log,start) or 'finish' in marks(log,start))
    wait(lambda: not layer('aura-startup'))
    assert 'desktop frame timeout' not in log.read_text()
    return status()


def bench(name, enabled, cold=False):
    configure(dict(enabled=enabled))
    p, log, start = launch(name,cold=cold)
    proc = Path('/proc')/str(p.pid)
    samples = []
    while time.time_ns()//1000000-start < 9000:
        stat = (proc/'stat').read_text().split()
        cpu = (int(stat[13])+int(stat[14]))*1000/os.sysconf('SC_CLK_TCK')
        pss = int(re.search(r'Pss:\s+(\d+)',(proc/'smaps_rollup').read_text())[1])/1024
        samples.append((time.time_ns()//1000000-start,cpu,pss))
        event = marks(log,start)
        if 'bar' in event and samples[-1][0] > event['bar'] + 1250:
            break
        time.sleep(.02)
    assert 'bar' in event, name
    assert ('splash' in event) == enabled, event
    assert 'desktop frame timeout' not in log.read_text()
    assert not layer('aura-startup')
    if enabled:
        assert event['splash'] < event['ready'] <= event['finish'] <= event['released'], event
    end = event.get('finish',event['bar'])
    nearest = lambda t: min(samples,key=lambda s:abs(s[0]-t))
    result = dict(name=name, **event, cpu_to_bar_ms=nearest(event['bar'])[1],
                  cpu_to_end_ms=nearest(end)[1],peak_mib=round(max(s[2] for s in samples),1),
                  retained_mib=round(samples[-1][2],1), samples=len(samples))
    print(result, flush=True)
    runs.append(result)
    (out/'measurements.json').write_text(json.dumps(runs,indent=2))
    close(p,log)


def interaction(name, enabled):
    configure(dict(enabled=enabled))
    p, log, start = launch(name)
    wait(lambda:'bar' in marks(log,start))
    ipc('panels','launcher')
    wait(lambda:'focus' in marks(log,start))
    wait(lambda:layer('qs-launcher'))
    wait(lambda:not layer('aura-startup'))
    result = dict(name=name,**marks(log,start))
    assert ('splash' in result) == enabled
    print(result,flush=True)
    runs.append(result)
    (out/'measurements.json').write_text(json.dumps(runs,indent=2))
    close(p,log)


def settings():
    global state
    p,log,start = launch('settings',session=False)
    data = settled(log,start)
    assert data['reason']=='restart' and 'splash' in marks(log,start)
    state = Path(data['state'])
    assert state.is_relative_to(base/'qa-state') and state.resolve()==state
    run("hyprctl","dismissnotify")
    ipc('qaBoot','edit')
    wait(lambda:layer('qs-control-center'))
    time.sleep(.65)
    def edit(*args):return ipc('qaEdit',*args)
    def read():return json.loads(edit('state'))
    assert read()[:3]==[False,False,True]
    capture('qs-control-center',out/'general.png')
    edit('page',1)
    edit('set','indicatorSize','186')
    edit("set","sequence","Heart|Pill|Flower|Gem")
    assert read()[3]["sequence"] == ["Heart","Pill","Flower","Gem"]
    assert read()[:3]==[True,True,True]
    capture('qs-control-center',out/'indicator.png')
    edit('page',2)
    edit('set','indicatorRole','3')
    edit('set','indicatorHex','"#bb"')
    assert read()[:3]==[True,False,False]
    edit('set','indicatorHex','"#f1b592"')
    capture('qs-control-center',out/'colors.png')
    ipc('qaBoot','hide')
    wait(lambda:not layer('qs-control-center'))
    time.sleep(.6)
    run("hyprctl","dismissnotify")
    ipc('qaBoot','edit')
    wait(lambda:layer('qs-control-center'))
    time.sleep(.5)
    assert read()[3]['indicatorSize']==186 and read()[1]
    edit('commit')
    wait(lambda:status()['saved'])
    assert not read()[1]
    ipc('qaBoot','hide')
    time.sleep(.55)
    t = clock()
    ipc('maintenance','reload')
    wait(lambda:log.read_text().count('QA loaded')==2)
    wait(lambda:log.read_text().count('QA bar')==2)
    wait(available)
    print('reload IPC ms', round((clock()-t)*1000),flush=True)
    assert status()['reason']=='reload' and log.read_text().count('QA show')==1
    assert status()['prefs']['indicatorHex']=='#f1b592'
    close(p,log)
    p,log,start = launch('restored')
    assert settled(log,start)['prefs']['indicatorSize']==186
    assert status()['prefs']['sequence'][0]=='Heart'
    assert '#f1b592' in log.read_text()
    run("hyprctl","dismissnotify")
    ipc('qaBoot','edit')
    wait(lambda:layer('qs-control-center'))
    time.sleep(.5)
    edit('defaults')
    assert read()[1] and read()[3]==data['prefs']
    edit('commit')
    wait(lambda:status()['saved'])
    assert status()['prefs']==data['prefs']
    ipc('qaBoot','hide')
    time.sleep(.4)
    close(p,log)
    print('PASS manual, draft, save, reload, restart, reset',flush=True)


def cases():
    for name, event, prefs, reduced, expected in [
        ('skip-session',True,dict(session=False),False,False),
        ('skip-restart',False,dict(restart=False),False,False),
        ('static',True,{},True,True),
        ('skip-reduced',True,dict(skipReduced=True),True,False),
        ('missing-mpd',True,dict(reveal=False),False,True),
        ('light',True,dict(reload=True),False,True),
    ]:
        configure(prefs,reduced,light=name=='light')
        p,log,start = launch(name,session=event,missing=name=='missing-mpd')
        data = settled(log,start)
        eventlog = marks(log,start)
        assert ('splash' in eventlog)==expected and data['reduced']==reduced, (name,eventlog,data)
        if name in ('static','missing-mpd'):
            assert eventlog['finish']-eventlog['ready']<100
        if name=='light':
            assert data['base'] in log.read_text() and data['ink'] in log.read_text(),data
            # The live file watcher, independently of the manual IPC reload above.
            file = q/'shell.qml'
            file.write_text(file.read_text()+'\n')
            wait(lambda:log.read_text().count('QA finish')==2)
            wait(available)
            assert status()['reason']=='reload' and 'desktop frame timeout' not in log.read_text()
            ipc('qaBoot','profile',3)
            time.sleep(.32)
        close(p,log)
        print('PASS',name,flush=True)
    configure()
    run('hyprctl','output','create','headless','AURA-SECOND')
    time.sleep(.48)
    p,log,start = launch('integrated')
    data = settled(log,start)
    assert data['preset']=='Integrated' and layer('aura-frame'),data
    assert len(set(re.findall(r'QA splash \d+ (\S+)',log.read_text())))==2
    ipc('qaBoot','profile',4)
    time.sleep(.32)
    close(p,log)
    run('hyprctl','output','remove','AURA-SECOND')
    time.sleep(.42)
    p,log,start = launch('vertical')
    assert settled(log,start)['preset']=='Vertical'
    assert layer('aura-bar')['h']>layer('aura-bar')['w']
    ipc('qaBoot','profile',0)
    ipc('qaBoot','widgets')
    time.sleep(.42)
    close(p,log)
    print('PASS integrated, two screens, vertical',flush=True)


def record():
    configure()
    # Use the synthetic test image and a matching cached color in the private session.
    wallpaper = project/'tests/harness/fixture.jpg'
    conf = base/'test-wall.conf'
    conf.write_text(f'splash = false\nwallpaper {{\n monitor = AURA-STAGE\n path = {wallpaper}\n fit_mode = cover\n}}\n')
    paper = sp.Popen(['hyprpaper','-c',conf],stdout=(out/'paper.log').open('w'),stderr=sp.STDOUT)
    time.sleep(.7)
    (q/'palette.generated.json').write_text(json.dumps(dict(accent="#9dc4f0",bg="#171d21")))
    (state/'appearance.json').write_text(json.dumps(dict(seed="#71b5a5",base="#9dc4f0/#171d21")))
    run("hyprctl","dismissnotify")
    folder = out/'frames'
    folder.mkdir()
    run('hyprctl','eval','hl.config({cursor={inactive_timeout=1}})')
    time.sleep(1.1)
    p,log,start=launch('record')
    begin=clock()
    # Serial reads avoid building a queue of encoders while boot is still in flight.
    stamps = []
    finished = None
    while clock()-begin < 9:
        path = folder/f'{len(stamps):03}.ppm'
        t = clock()
        sp.run(['grim','-t','ppm','-s','.5','-o','AURA-STAGE',path],check=True,timeout=4)
        stamps.append((t+clock())*.5-begin)
        if finished is None and 'finish' in marks(log,start):
            finished = clock()
        if finished and clock()-finished > .55:
            break
        time.sleep(max(0,t+.04-clock()))
    (out/'timestamps.json').write_text(json.dumps(stamps))
    data=settled(log,start)
    assert data['seed']=='#71b5a5' and data['ink'] in log.read_text(),data
    assert layer('aura-desktop-widgets') and not layer('qs-volume')
    assert paper.poll() is None
    assert str(runtime) in run('pactl','info') and 'aura_qa' in run('pactl','get-default-sink')
    run('wpctl','set-volume','@DEFAULT_AUDIO_SINK@','0.4')
    wait(lambda:layer('qs-volume'))
    run('wpctl','set-volume','@DEFAULT_AUDIO_SINK@','0.5')
    close(p,log)
    paper.terminate()
    paper.wait(4)
    print('PASS record, palette, widgets, volume OSD',flush=True)


def faults():
    # In the test copy only, withhold a real bar completion for a slow/faulty service.
    f=q/'core/Startup.qml'
    s=f.read_text()
    f.write_text(s.replace('    id: boot','''    id: boot
    property bool released: false
    Timer { interval: 1750; running: true; onTriggered: boot.released=true }''').replace(
        'waiting && desktopLoaded','waiting && released && desktopLoaded'))
    p,log,start=launch('slow')
    settled(log,start)
    times=marks(log,start)
    assert times['ready']-times['show'] >= 1600,times
    close(p,log)
    f.write_text(s.replace('waiting && desktopLoaded','waiting && false && desktopLoaded'))
    p,log,start=launch('timeout')
    wait(lambda:'finish' in marks(log,start),10)
    times=marks(log,start)
    assert 4850<=times['finish']-times['show']<=6500 and 'desktop frame timeout' in log.read_text(),times
    wait(lambda:not layer('aura-startup'))
    assert available()
    close(p,log)
    print('PASS slow and failed readiness',flush=True)


def compare():
    if len(sys.argv)>3:
        install(Path(sys.argv[3]),False)
        for name in ['old-cold','old-warm','old-warm2']:
            bench(name,False,name=='old-cold')
        interaction('old-focus',False)
        p,log,start=launch('old-reload')
        wait(lambda:'bar' in marks(log,start))
        time.sleep(.5)
        t=clock()
        ipc('maintenance','reload')
        wait(lambda:log.read_text().count('QA bar')==2)
        wait(available)
        print('previous reload IPC ms',round((clock()-t)*1000),flush=True)
        close(p,log)
        install(project)
    for i,mode in enumerate(['off','on','on','off','off','on']):
        bench(mode+str(i),mode=='on',i<2)
    interaction('on-focus',True)
    interaction('off-focus',False)


rule = re.search(r'hl\.layer_rule\(\{\s*name = "aura-startup".*?\}\)',(project/'hypr/hyprland.lua').read_text(),re.S)[0]
run('hyprctl','eval',rule)
assert not run('hyprctl','configerrors')
install(project)
settings()
compare()
cases()
record()
faults()
