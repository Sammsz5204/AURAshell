"""Run only inside the isolated desktop. No real game client or hardware changes."""
from bench import *
src,out=map(Path,sys.argv[1:3])
place(src)
# Only the disposable desktop entry can be launched here.
apps=Path(os.environ["XDG_DATA_HOME"])/"applications"
apps.mkdir(parents=True,exist_ok=True)
token=home/'entry-launched'
(apps/'aura-qa.desktop').write_text('[Desktop Entry]\nType=Application\nCategories=Game;\nName=Aura QA\nIcon=applications-games\nExec=/usr/bin/touch '+str(token)+'\n')
steam=apps.parent/'Steam'
for i,title in enumerate(['Orbit','Moonlight','Vento Sul','Partida local','Jogo de teste','Skyline']):
    folder=steam/'steamapps/common'/title
    folder.mkdir(parents=True)
    (steam/f'steamapps/appmanifest_{800+i}.acf').write_text(f'"AppState" {{ "appid" "{800+i}" "name" "{title}" "installdir" "{title}" "StateFlags" "4" }}')
    if i==0:
        art=steam/'appcache/librarycache/800'
        art.mkdir(parents=True)
        shutil.copyfile(src/'tests/harness/fixture.jpg',art/'library_600x900.jpg')
p=q/'shell.qml'
p.write_text(p.read_text().replace('target: "bench"','''target: "bench"
        function gaming():string {
            return JSON.stringify({active:Gaming.active,auto:Gaming.prefs.auto,manual:Gaming.manual,
                match:Gaming.match?.key,hub:Composition.panels.find(p=>p.showingSurface)?.surfaceKey,
                rows:GameLibrary.entries.map(v=>v.id),favorites:GameLibrary.filter("",1).length,
                savedFavorites:Gaming.store.favorites.length,recent:GameLibrary.filter("",2).length,critical:Gaming.permits("QA",true),
                reduced:Motion.reduced,notices:Notices.banners.length,visible:Gaming.permits("QA",false),
                armed:Gaming.hud,subscription:Metrics.subscription,profile:Composition.data.active,
                normal:DesktopPrefs.values.notices.dnd, quiet:Gaming.quiet})
        }
        function change(k:string,v:string):void { Gaming.set(k,JSON.parse(v)) }
        function fav():void { GameLibrary.toggle("favorites","steam:800") }
        function fakeGame():bool{return GameLibrary.launch("desktop:aura-qa")}
        function hide():void{Utilities.closePanels()}
        function preset():void{Composition.apply(G.preset(3))}
'''))
p.write_text('import "core/Geometry.js" as G\n'+p.read_text())
def state():return json.loads(probe('gaming'))
def opt(k,v):probe("change",k,json.dumps(v))
def check(label,v):
    if not v: raise AssertionError((label,state()))
    print('PASS',label,flush=True)
def shot(name):
    time.sleep(.6)
    run('grim','-g','0,0 1920x1080',out/(name+'.png'))
def hide():
    probe('hide')
    time.sleep(.7)
def open_hub():
    return timed(lambda:ipc("gaming","hub"),lambda:layer("aura-games"))
def mode():ipc("gaming","toggle")
stats={}
client=None
try:
    start();time.sleep(2)
    assert not run("hyprctl","configerrors")
    run("hyprctl","dismissnotify","1")  # Private compositor startup notice
    check('no library scan or HUD on start',not state()['rows'] and not layer("aura-game-hud"))
    stats["hub_map_ms"]=open_hub()
    wait(lambda:len(state()['rows'])>=6)
    shot("hub")
    check('Steam and desktop discovery','steam:800' in state()['rows'] and 'desktop:aura-qa' in state()['rows'])
    probe("fav")
    opt("compact",True)
    shot("list")
    check("favorite and desktop launch",state()['favorites']==1 and probe('fakeGame')=='true')
    wait(token.exists)
    check("recent launch",state()['recent']==1)
    layer_id=layer("aura-games")["address"]
    ipc('gaming','settings')
    time.sleep(.6)
    shot("settings")
    check('Game Hub to preferences in same host',layer('aura-games')['address']==layer_id and state()['hub']=='settings')
    hide()
    ipc('panels','launcher');time.sleep(.7)
    for term in ['g: installed','g: favorites','g: orbit','cmd: toggle gaming mode','s: gaming profiles']:
        check('launcher '+term,int(ipc('benchSearch','find',term))>=1)
    hide()
    probe("preset")
    opt("auto",True);opt("bars","*")
    time.sleep(.8)
    original=state()
    stats["normal"]=sample(4)
    mode();time.sleep(.9)
    stats['gaming']=sample(4)
    ipc("maintenance","reload")
    time.sleep(2)
    check("manual mode survives reload",state()["manual"]==1 and state()["active"])
    stats["quiet_after_reload"]=sample(4)
    run('notify-send','Ordinary QA','Quiet')
    time.sleep(.25)
    check("banner suppressed",not layer('aura-notice-banners'))
    run("notify-send","-u","critical","Critical QA","Essential")
    wait(lambda:layer('aura-notice-banners'))
    check("critical banner allowed",state()["notices"]==1)
    ipc('panels','notifications')
    time.sleep(.4)
    hide()
    check('temporary overrides',state()['active'] and state()['reduced'] and not layer("aura-bar") and not layer("aura-frame") and not state()['visible'] and state()['critical'])
    opt('hud',True)
    wait(lambda:layer('aura-game-hud'))
    check("HUD leases",'gpu' in state()['subscription'])
    shot("hud")
    opt("hud",False)
    wait(lambda:not layer('aura-game-hud'))
    check("release HUD",'gpu' not in state()['subscription'])
    mode();time.sleep(.7)
    restored=state()
    check("restore on exit",bool(layer("aura-bar") and layer("aura-frame")) and all(restored[k]==original[k] for k in ["active","profile","normal","reduced","subscription"]))
    fixture=base/"InertWindow.qml"
    fixture.write_text('import QtQuick\nWindow {title:"Window fixture";visibility:Window.FullScreen;color:"#303039"}')
    client=sp.Popen(['/usr/lib/qt6/bin/qml',fixture])
    def test_window():
        return next((c for c in json.loads(run('hyprctl','-j','clients')) if c['pid']==client.pid),{})
    wait(lambda:test_window().get('fullscreen')==2)
    time.sleep(.5)
    check("unrelated fullscreen ignored",not state()['active'])
    app=test_window()['class']
    print('class',app,flush=True)
    opt("include",app)
    time.sleep(.8)
    check("fullscreen match",state()['active'])
    opt("exclude",app);time.sleep(.4)
    check("exclusion",not state()['active'])
    opt("exclude","");time.sleep(.4)
    mode()
    check("manual suppression",not state()['active'])
    ipc("gaming","follow")
    check('automatic restored',state()['active'])
    ipc('maintenance','reload')
    time.sleep(2)
    check('active after reload, saved favorites, deferred scan',state()['active'] and state()['savedFavorites']==1 and not state()['rows'])
    open_hub()
    wait(lambda:state()['favorites']==1)
    hide()
    client.terminate();client.wait(timeout=4)
    wait(lambda:not state()['active'])
    wait(lambda:layer("aura-bar") and layer("aura-frame"),5)
    check('exit restores bar and motion',bool(layer("aura-bar")) and state()['reduced']==original['reduced'])
finally:
    if client and client.poll() is None:client.terminate();client.wait(timeout=5)
    (out/'gaming.json').write_text(json.dumps(stats,indent=2))
    (out/'qs.log').write_text(run('qs','log','-p',q,'--no-color'))
    stop()
check("runtime log",not any("ERROR" in line or "WARN scene" in line for line in (out/'qs.log').read_text().splitlines()))
