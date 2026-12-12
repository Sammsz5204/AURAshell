"""Private session only. End-to-end IPC timings include client startup."""
from bench import *
src,out=map(Path,sys.argv[1:3])
out.mkdir(exist_ok=True)
place(src)
popup = q/'shell/launcher/LauncherPopup.qml'
if (q/'shell/launcher/LauncherEngine.qml').exists():
 popup.write_text(popup.read_text().replace('target:"benchSearch"','''target:"benchSearch"
            function timing():string{return JSON.stringify({first:engine.firstMs,done:engine.doneMs,count:engine.results.length})}
            function primary():void{page.run()}
            function change(id:string,key:string,value:string):void{LauncherConfig.change(id,key,JSON.parse(value))}
            function registerBookmark():void{LauncherConfig.save("bookmarks",[{id:"test",kind:"site",title:"Aurora",target:"https://example.org"}])}
            function chosen():string{return engine.current?.title||""}
 '''))
time.sleep(.2)
(home/'Documents').mkdir(exist_ok=True)
(home/'Documents'/'Aurora guide.md').write_text('Fixture')
for i in range(300):
 (home/'Documents'/f'Document {i}.md').touch()
data={}
def save(k,v):
 data[k]=v
 (out/'launcher.json').write_text(json.dumps(data,indent=2))
 print(k,str(v if not isinstance(v,dict) else (v.get('cpu'),v.get('pss')))[:105],flush=True)
save('startup',start())
time.sleep(5)
save('idle',sample(4))
ns='qs-launcher'
for i in range(3):
 save('open'+str(i),timed(lambda:ipc('panels','launcher'),lambda:layer(ns)))
 time.sleep(.6)
 if i==0:
  capture(ns,out/'home.png')
  save('open',sample(2))
  times=[]
  def typing():
   for word in ['f','fi','fir','fire','firef','firefo','firefox','term','kitty','aura','aura files','au']*2:
    times.append(elapsed(lambda:ipc('benchSearch','find',word)))
  save('typing',sample(action=typing));save('roundtrips',times)
  if (q/'shell/launcher/LauncherEngine.qml').exists():
   for word in ['a: kitty','m: aurora','m: céu','f: Aurora','s: movimento','c: 128*32','p: qs','e: skull','h:','w:','t: timer 5m','b:','cmd: wallpaper','aurora']:
    ipc('benchSearch','find',word)
    def result():return json.loads(ipc('benchSearch','timing'))
    wait(lambda:result()['done']>=0,10)
    save(word,[result()[k] for k in ['first','done','count']])
 ipc('panels','launcher')
 time.sleep(.75)
time.sleep(2)
save('closed',sample(4))
lines=logs()
if any('ERROR' in line or 'WARN' in line and 'built against Qt' not in line and 'qt.qpa.services: Failed to register with host portal' not in line for line in lines):
 raise RuntimeError('Review private launcher log')
if (q/'shell/launcher/LauncherEngine.qml').exists():
 ipc('panels','launcher');wait(lambda:layer(ns));time.sleep(.45)
 def call(*args):return ipc('benchSearch',*args)
 def check(word,expected):
  call("find",word)
  wait(lambda:result()['done']>=0,10)
  assert call("chosen")==expected,word
 call('registerBookmark')
 if (q/'core/Composition.qml').is_file():
  for word,expected in [('cmd: open bar studio','Bar Studio'),('cmd: switch composition','Alternar composição'),
                        ('cmd: toggle frame','Alternar moldura'),('s: bar layout','Bar Studio'),('s: screen frame','Moldura da tela')]:
   check(word,expected)
  print("PASS composition commands and settings",flush=True)
 for word,expected in [('c: 2^3^2','512'),('c: 10% * 20','2'),('c: constructor(1)',''),
                       ('b: aurora','Aurora'),('h: cargo',''),('unknown: calculator',''),
                       ('s: notificacoes','Notificações'),('e: skull','skull'),('m: céu','Céu Azul')]:
  check(word,expected)
 call('change','music','enabled','false');check('m: aurora','')
 call('change','music','enabled','true')
 call('change','music','prefix','"song"')
 for text in ['f: Doc','p: qs','f: Aurora','e: skull']:call('find',text)
 check('song: aurora','Aurora 1')
 call('primary');wait(lambda:st()['play'] and not st()['music'])
 assert 'Aurora 1' in run('mpc','current')
 print('PASS launcher actions, parsing, privacy, cancellation and MPD',flush=True)
 stop()

