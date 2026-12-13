"""Run with a private HOME, XDG dirs, compositor, PipeWire, MPD and D-Bus only."""
import os,sys,time,subprocess as sp,shutil,json,statistics,threading
from pathlib import Path
if not Path(__file__).resolve().with_name('.aura-test-session').is_file():
 raise SystemExit("Use tests/session.py in a temporary directory")

from time import monotonic as clock
home=Path.home()
runtime=Path(os.environ['XDG_RUNTIME_DIR'])
base=home.parent
config=Path(os.environ['XDG_CONFIG_HOME'])
q=config/'quickshell'
def verify():
 if not (base==Path(__file__).resolve().parent and home.name=='test-home' and str(runtime).startswith('/tmp/aq-') and config==base/'qa-config' and os.getenv('MPD_HOST')==str(runtime/'mpd') and str(runtime) in os.getenv('DBUS_SESSION_BUS_ADDRESS','') and os.getenv('PIPEWIRE_RUNTIME_DIR')==str(runtime) and q.resolve()==q):
  raise SystemExit('Private session required')
verify()
def run(*cmd):
 return sp.check_output(list(map(str,cmd)),text=True,timeout=15).strip()
def ipc(*args):return run('qs','-p',q,'ipc','call',*args)
def probe(*args):return ipc('bench',*args)
def st():return json.loads(probe('status'))
def layer(name):
 return next((i for m in json.loads(run('hyprctl','-j','layers')).values() for level in m['levels'].values() for i in level if i['namespace']==name),None)
def elapsed(fn):
 t=clock();fn();return round((clock()-t)*1000,2)
def wait(fn,limit=8):
 t=clock()
 while clock()-t<limit:
  if fn():return
  time.sleep(.007)
 raise TimeoutError(str(fn))
def timed(fn,check):
 return elapsed(lambda:(fn(),wait(check)))
def stop():
 sp.run(['qs','-p',q,'kill'],capture_output=True);time.sleep(.48)
def place(src):
 stop()
 if q.is_dir():shutil.rmtree(q)
 shutil.copytree(src/'quickshell',q,ignore=shutil.ignore_patterns('__pycache__'))
 for p in q.rglob('ShellShortcuts.qml'):
  p.write_text(p.read_text().replace('/tmp/qs_toggle',str(runtime/'fifo')))
 p=q/'shell.qml';s=p.read_text().rstrip();assert s.endswith('}')
 p.write_text(s[:-1]+'''
    IpcHandler {
        target: "bench"
        function status():string{
            const p=Files.current;
            return JSON.stringify({count:p.rows.length,loading:p.busy,open:Files.opened,ready:Files.ready,jobs:Files.tasks.length,
                    music:Music.presented,play:Music.play,online:Music.online,tracks:Music.count,bars:LockData.bars.length,
                    thumbs:Files.pictureCache.size,theme:DesktopPrefs.values.components.scheme,widgets:!!DesktopLayouts.editing})
        }
        function player(op:string):void{
           if(op==="close")Music.close()
           if(op==="spectrum"){Music.set("spectrum",true);Music.drawer="";Music.navigate("playing")}
           if(op==="plain"){Music.set("spectrum",false);Music.drawer="";Music.navigate("playing")}
        }
        function widgets(enabled:bool):void{
           if(enabled)DesktopLayouts.begin(DesktopLayouts.layout,"Test","")
           else DesktopLayouts.editing=null
        }
        function find(text:string):void{Files.current.query=text;Files.current.load()}
        function light(v:int):void{DesktopPrefs.set("components","scheme",v)}
        function transfer(src:string,dest:string):void{Files.job("copy",[src],dest)}
        function wallpaper(path:string):void{Appearance.transition("AURA-STAGE",path,280)}
        function finish():void{Appearance.transitionFinished()}
    }
}''')
 p=next(q.rglob('LauncherPopup.qml'))
 p.write_text(p.read_text().replace('id: page','''id: page
        IpcHandler {
            target:"benchSearch"
            function find(phrase:string):int{query.text=phrase;return page.results.length}
        }''',1))
 p=next(q.rglob('PanelFrame.qml'))
 if (q/'design/FluidWindow.qml').exists():p=q/'design/FluidWindow.qml'
 p.write_text(p.read_text().replace('id: body','''id: body
        property var deltas:[]
        FrameAnimation {
            running: panel.requestedVisible && (body.opacity<1 || Math.abs(body.reveal-1)>.003)
            onTriggered:if(frameTime>0)body.deltas.push(frameTime)
            onRunningChanged:if(!running&&body.deltas.length){console.info("BENCHFRAMES",JSON.stringify(body.deltas));body.deltas=[]}
        }''',1))
def start():return elapsed(lambda:run("qs","-p",q,"-d"))
def children():
 rows={}
 for f in Path('/proc').glob('[0-9]*/environ'):
  try:
   if ('XDG_RUNTIME_DIR='+str(runtime)).encode() not in f.read_bytes().split(b'\0'):continue
   p=f.parent;cmd=(p/'cmdline').read_bytes().split(b'\0')
   tag=(p/'comm').read_text().strip()
   if tag in ['qs','quickshell']:tag='shell'
   elif tag=='cava':pass
   elif tag=='cat':tag='fifo'
   elif any(b'clipboard-' in x for x in cmd[:1]):tag='clipboard'
   elif any(str(q).encode()+b'/' in x and x.endswith(b'.py') for x in cmd):
    path=next(Path(os.fsdecode(x)) for x in cmd if x.endswith(b'.py'))
    tag=(path.parents[1].name if path.parent.name=='backend' else path.parent.name) if path.name=='service.py' else path.stem
   else:continue
   stat=(p/'stat').read_text().split()
   pss=next((float(s.split()[1])/1024 for s in (p/'smaps_rollup').read_text().splitlines() if s.startswith("Pss:")),0)
   rows[p.name]=(tag,int(stat[13])+int(stat[14]),int(stat[23])*os.sysconf('SC_PAGESIZE')/2**20,pss)
  except (OSError,StopIteration):pass
 return rows
def sample(sec=2,action=None):
 a=children();t=clock()
 if action:action()
 else:time.sleep(sec)
 dt=clock()-t;b=children()
 rows=[(x[0],round((x[1]-a[k][1])/os.sysconf('SC_CLK_TCK')/dt*100,2),round(x[2],2),round(x[3],2)) for k,x in b.items() if k in a]
 return dict(seconds=round(dt,3),processes=rows,cpu=round(sum(x[1] for x in rows),2),rss=round(sum(x[2] for x in rows),2),pss=round(sum(x[3] for x in rows),2))
def fixtures(src):
 for name,count in [('small',32),('large',5000),('mixed',12000)]:
  directory=home/name;directory.mkdir(exist_ok=True)
  for i in range(count):
   ext=['md','txt','csv','js','py','json','html','ini'][i%8] if name=='mixed' else 'md'
   p=directory/f'Entry {i:05d}.{ext}'
   if not p.exists():p.write_text('AURA test\n')
 d=home/'media';d.mkdir(exist_ok=True)
 for i in range(18):
  p=d/f'Frame {i:02d}.jpg'
  if not p.exists():shutil.copyfile(src/'tests/harness/fixture.jpg',p)
def capture(name,path):
 time.sleep(.54);w=layer(name);run('grim','-g',f'{w["x"]},{w["y"]} {w["w"]}x{w["h"]}',path)
def logs():
 lines=run('qs','log','-p',q,'--no-color').splitlines()
 print('\n'.join(s[:170] for s in lines if 'WARN' in s or 'ERROR' in s)[-650:])
 return lines
if __name__=='__main__':
 src,output=map(Path,sys.argv[1:3]);output.mkdir(exist_ok=True)
 measurements={}
 def save(k,v):
  measurements[k]=v;(output/'results.json').write_text(json.dumps(measurements,indent=2))
  print(k,(str(v) if not isinstance(v,dict) else (v['cpu'],v['pss']))[:124],flush=True)
 monitors=json.loads(run('hyprctl','-j','monitors'))
 if len(monitors)!=1 or monitors[0]['name']!='AURA-STAGE' or abs(monitors[0]['refreshRate']-100)>1:
  raise RuntimeError("Expected only the private headless output at 100 Hz")
 place(src);fixtures(src)
 run('mpc','clear');run('mpc','add','tone.flac')
 save('startup_first_ms',start());time.sleep(1.5);print(st(),flush=True)
 save('idle',sample(4))
 save('rest',sample(4))
 for panel,ns in [('launcher','qs-launcher'),('controls','qs-control-center')]:
  times=[]
  for i in range(3):
   times.append(timed(lambda:ipc('panels',panel),lambda:layer(ns)))
   time.sleep(.43)
   if i==0:
    capture(ns,output/(panel+'.png'))
    if panel=='launcher':
     save('search_ipc_ms',[elapsed(lambda:ipc('benchSearch','find',s)) for s in ['au','aura','aura f','aura files','firefox','kitty','term','aura']])
   ipc('panels',panel);time.sleep(.49)
  save(panel+'_ms',times)
 def browse(place,count):
  return timed(lambda:ipc('files','directory',home/place),lambda:(v:=st())['count']==count and not v['loading'])
 save('files_first_ms',browse('small',32))
 capture('aura-files',output/'files.png')
 for d,n in [('large',5000),('mixed',12000)]:
  times=[]
  for _ in range(3):
   times.append(browse(d,n));browse('small',32)
  save(d+'_ms',times)
 save('thumbnail_ms',timed(lambda:ipc('files','directory',home/'media'),lambda:st()['thumbs']>=10))
 time.sleep(.5);browse('small',32)
 save('thumb_return_ms',browse('media',18))
 browse('small',32);time.sleep(.45);save('files',sample())
 source=home/'payload.bin'
 with source.open('wb') as f:f.truncate(256*1024**2)
 with __import__('tempfile').TemporaryDirectory(dir=home) as td:
  def transfer():
   probe('transfer',source,td)
   wait(lambda:(Path(td)/source.name).exists() and not st()['jobs'],15)
  save('copy',sample(action=transfer))
 source.unlink()
 ipc('files','close');time.sleep(.55)
 save('music_first_ms',timed(lambda:ipc('music','open'),lambda:st()['music']))
 time.sleep(.75);run("mpc","play");wait(lambda:st()['play'])
 probe('player','plain');time.sleep(.8);save('playing',sample(3))
 probe('player','spectrum');time.sleep(1);save('spectrum',sample(3));save('bars',st()['bars'])
 browse('small',32);time.sleep(.55);save('multiple',sample())
 ipc('files','close');probe('player','close');time.sleep(.65);save('background_play',sample(3))
 run('mpc','stop');probe('widgets','true');time.sleep(.5);save('widgets',sample());probe('widgets','false')
 time.sleep(.4)
 def wall():
  for _ in range(3):
   probe('wallpaper',home/'media/Frame 00.jpg');time.sleep(.15);probe('finish');time.sleep(.4)
 save('wall_fades',sample(action=wall))
 times=[]
 for s in logs():
  if 'BENCHFRAMES [' in s:
   times.extend([round(float(x)*1000,2) for x in json.loads(s.split('BENCHFRAMES ')[-1])[1:]])
 save('frames_ms',times)
 save('settled',sample(3))
 timings=[]
 for i in range(2):
  stop();timings.append(start());time.sleep(.8)
 save("startup_warm_ms",timings)
