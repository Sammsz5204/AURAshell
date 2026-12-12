"""Runtime checks. All IPC endpoints added here exist in the test copy only."""
from bench import *
src,output=map(Path,sys.argv[1:3])
fixtures(src)
place(src)
def insert(p,key,code):
 s=p.read_text()
 assert key in s
 p.write_text(s.replace(key,key+'\n'+code,1))
insert(q/'shell.qml','target: "bench"','''
        function setup(index:int):void{Utilities.settings(index)}
        function enableHistory():void{DesktopPrefs.set("utilities","history",true)}
        function historyCount():int{return ClipboardHistory.rows.length}
        function monitor():string{return JSON.stringify([Metrics.sample.cpu, Metrics.sample.memory, Metrics.sample.uptime, NetworkRoute.consumers])}
        function emojiReady():bool{
            return Composition.panels.some(p=>p?.surfaceKey==="emoji" && p.showingSurface && p.viewport.activeFocus)
        }
        function emoji():void{EmojiPickerState.copy({e:"🥀"})}
        function editor():void{Utilities.editing=true}
        function hide():void{Utilities.closePanels();Utilities.page=""}
        function browse(path:string):void{Files.current.go(path)}
        function split():void{Files.split=!Files.split}
        function otherRows():int{return Files.rightPane.rows.length}
        function selected():string{Files.current.select(1);return Files.current.chosen.name}
''')
insert(q/'tools/CaptureEditor.qml','id: editor','''
    IpcHandler {
        target: "benchEdit"
        function draw():void{editor.actions=[{tool:"rect",points:[[.2,.2],[.6,.6]],color:2}];editor.render()}
        function done():bool{return !!editor.raster && !painter.running}
        function commit():void{editor.commit(false)}
    }''')
def check(t,ok=True):
 if not ok:raise AssertionError(t)
 print('PASS',t,flush=True)
def show(name):
 wait(lambda:layer(name))
 time.sleep(.35)
def hide(name):
 probe('hide')
 wait(lambda:not layer(name))
# Independent reader on the disposable Wayland seat. Reuse the MIME checks
# and protocol compilation from capture instead of requiring wl-clipboard.
def shot():
 if shutil.which('wl-paste'):
  return sp.check_output(['wl-paste','-n'],timeout=5)
 return sp.check_output([reader,'read-files'],timeout=5)
if not shutil.which('wl-paste'):
 reader_dir=base/'reader'
 reader_dir.mkdir(exist_ok=True)
 sys.path.insert(0,str(reader_dir))
 shutil.copyfile(q/'utilities/capture.py',reader_dir/'capture.py')
 source=(q/'utilities/clipboard.c').read_text().replace('(o->gnome || o->uri)','type').replace('o->gnome?"x-special/gnome-copied-files":"text/uri-list"','type')
 (reader_dir/'clipboard.c').write_text(source)
 import capture as reader_build
 reader=reader_build.native()

start();time.sleep(1.6)
try:
 check('IPC unlocked',ipc('lock','isLocked')=='false' and ipc('maintenance','busy')=='false')
 check('bar visible',len(json.loads(run('hyprctl','-j','layers')))>0)
 for workspace in [3,2]:
  run('hyprctl','dispatch','hl.dsp.focus({workspace='+str(workspace)+'})')
  wait(lambda:json.loads(run('hyprctl','-j','activeworkspace'))['id']==workspace)
 check('workspace switching')
 ipc('panels','launcher');show('qs-launcher')
 check('launcher provider results',int(ipc('benchSearch','find','aura files'))>=1)
 hide('qs-launcher')
 for n in range(3):
  ipc('panels','controls');show('qs-control-center')
  if n==0:
   assert str(runtime) in run('pactl','info') and 'aura_qa' in run('pactl','get-default-sink')
   run('wpctl','set-volume','@DEFAULT_AUDIO_SINK@','0.4')
   check('audio', '0.40' in run('wpctl','get-volume','@DEFAULT_AUDIO_SINK@'))
   run('wpctl','set-volume','@DEFAULT_AUDIO_SINK@','0.5')
   print('metrics',probe('monitor'))
  hide('qs-control-center')
 time.sleep(1.3);check('panel leases released',json.loads(probe('monitor'))[3]==0)
 run('notify-send','AURA QA','Isolated desktop')
 show('aura-notice-banners')
 ipc('panels','notifications');show('aura-notifications');hide('aura-notifications')
 check('notification banner and center')
 for i in [0,1,3,4,5,7,9,10,11,12]+([13] if (q/'core/Composition.qml').is_file() else []):
  probe('setup',i);show('qs-control-center');time.sleep(.5);hide('qs-control-center')
  check('settings page '+str(i))
 probe('light',1);time.sleep(.45)
 ipc('panels','controls');show('qs-control-center');capture('qs-control-center',output/'light.png');hide('qs-control-center')
 probe('enableHistory');time.sleep(1.3)
 ipc('emoji','toggle');show('qs-emoji')
 wait(lambda:probe('emojiReady')=='true')
 probe('emoji');time.sleep(.6)
 payload=shot()
 print('Private emoji payload length',len(payload),flush=True)
 check('emoji clipboard',payload=='🥀'.encode())
 if layer('qs-emoji'):ipc('emoji','toggle')
 ipc('utilities','desktop');show('aura-capture-preview')
 status=json.loads(ipc('utilities','status'))
 image=shot()
 if not status.get('copied') or not image.startswith(b'\x89PNG'):
  print('Capture status',status,'clipboard byte count',len(image),flush=True)
 check('PNG copied before dismissal',status.get('copied') and image.startswith(b'\x89PNG'))
 probe('editor');show('aura-capture-editor')
 ipc('benchEdit','draw');wait(lambda:ipc('benchEdit','done')=='true')
 ipc('benchEdit','commit');show('aura-capture-preview')
 wait(lambda:json.loads(ipc('utilities','status'))['copied'])
 ipc('utilities','cancel');time.sleep(.3)
 check('edited PNG retained',shot()!=image and shot().startswith(b'\x89PNG'))
 ipc('utilities','clipboard');show('aura-clipboard')
 wait(lambda:int(probe('historyCount'))>=2)
 check('clipboard history');hide('aura-clipboard')
 ipc('files','directory',home/'mixed');time.sleep(.05)
 probe('find','entry');probe('browse',home/'small')
 wait(lambda:st()['count']==32 and not st()['loading']);time.sleep(.4)
 check('stale scan discarded and selection',probe('selected')=='Entry 00001.md' and st()['count']==32)
 probe('split');wait(lambda:probe('otherRows')=='32');probe('split');check('independent split listings')
 # Start a real queued copy before switching surfaces. Test only private HOME.
 run('mpc','clear');run('mpc','add','tone.flac');run('mpc','play')
 wait(lambda:st()['play'])
 dest=home/'launcher-transfer';dest.mkdir()
 probe('transfer',home/'large',dest)
 wait(lambda:st()['jobs']>0 or (dest/'large').exists())
 source=layer('aura-files')['address']
 ipc('panels','launcher')
 wait(lambda:'target benchSearch' in run('qs','-p',q,'ipc','show'))
 check('Files to Launcher keeps the native layer',layer('aura-files')['address']==source)
 print('Jobs during launcher',st()['jobs'],flush=True)
 check('concurrent calculator',int(ipc('benchSearch','find','c: 16*16'))==1)
 hide('aura-files')
 wait(lambda:(dest/'large').exists() and not st()['jobs'],25)
 check('launcher transfer',len(list((dest/'large').iterdir()))==5000)
 check('launcher playback',st()['play'])
 check('launcher clipboard',shot().startswith(b'\x89PNG'))
 ipc('files','close');time.sleep(.5)
 ipc('music','mini');time.sleep(.65)
 check('music mini',st()['music']);probe('player','close');time.sleep(.45)
 check('persistence precondition',st()['theme']==1)
 ipc('maintenance','reload');time.sleep(1.8)
 check('reload and state',st()['theme']==1)
 logs()
 stop();start();time.sleep(1)
 check('restart and state',st()['theme']==1)
 probe('light',0)
finally:
 logs()
