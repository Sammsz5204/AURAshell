"""Private session only. The probe methods below never ship in the runtime."""
from bench import *

src,out=map(Path,sys.argv[1:3])
place(src)
shutil.copyfile(src/'VERSION',q.parent/'VERSION')
popup=q/'shell/launcher/LauncherPopup.qml'
popup.write_text(popup.read_text().replace('target:"benchSearch"','''target:"benchSearch"
            function first():string{return engine.doneMs<0?"":engine.current?.title||""}
            function accept():void{page.run()}
'''))
p=q/'apps/monitor/MonitorDesk.qml'
p.write_text(p.read_text().replace("import QtQuick\n","import Quickshell.Io\nimport QtQuick\n",1).replace('id: desk','''id: desk
    IpcHandler{
        target:"probeMonitor"
        function status():string{
            const list=desk.readings.processes||[],tbl=desk.page==="processes"?body.item?.table:null
            return JSON.stringify({page:desk.page,layout:desk.layoutName,count:desk.modules.length,
                rate:desk.prefs.rate,cost:desk.cost,paints:desk.paints,paintMs:desk.paintMs,steps:desk.revision,
                w:desk.width,h:desk.height,monitor:Monitor.output,recording:Monitor.recording,
                records:Monitor.sessions.map(s=>s.count),col:desk.modules[0].w,history:desk.history.cpu?.length||0,
                processes:list.length,matches:tbl?.count||0,target:!!Monitor.target,detail:!!desk.readings.detail,
                sensors:desk.readings.sensors?.length||0,mode:desk.prefs.tree,fast:Motion.reduced,
                first:tbl?.dict[tbl.keys[0]]?.memory,sorted:tbl?.keys.every((k,i)=>!i||tbl.dict[k].memory<=tbl.dict[tbl.keys[i-1]].memory)})
        }
        function change(key:string,value:string):void{ Monitor.set(key,JSON.parse(value)) }
        function pick(pid:int):void{ Monitor.target=desk.readings.processes.find(r=>r.pid===pid)?.key||"" }
        function filter(query:string):void{ Monitor.filter=query }
        function page(name:string):void{Monitor.go(name)}
        function exercise(action:string):void{
            if(action==="pause")desk.paused=!desk.paused
            if(action==="expand")Monitor.expanded=!Monitor.expanded
            if(action==="pin")Monitor.pinned=!Monitor.pinned
            if(action==="start")Metrics.send({op:"start",keys:desk.prefs.keys,interval:desk.prefs.recordRate})
            if(action==="stop")Metrics.send({op:"stop"})
            if(action==="export")for(const kind of ["csv","json"])Metrics.send({op:"export",kind,index:0})
            if(action==="custom"){
                desk.select("Gaming")
                desk.change({label:"GPU · Radeon",h:2,w:2,shape:1,graph:2,color:1,precision:2,rate:500})
                desk.move(1)
                desk.add(C.item("rx",9,2,1,0,"tx"))
                desk.add(C.item("temp",3,2,1))
                desk.store("Sessão",desk.modules)
            }
            if(action==="layout")Metrics.send({op:"saveLayout",layout:{version:1,name:"Local",modules:desk.modules}})
            if(action==="import")Metrics.send({op:"importLayout",name:"layout.json"})
            if(action==="hardware")desk.select("Hardware")
            if(action==="reduced")DesktopPrefs.set("motion","reduce",true)
        }
    }
''',1))
ns='aura-monitor'
stats={}
def store(k,v):
    stats[k]=v
    print(k,str(v)[:230],flush=True)
    (out/'monitor.json').write_text(json.dumps(stats,indent=2))
def call(*args):return ipc('probeMonitor',*args)
def state():return json.loads(call('status'))
def change(k,v):call('change',k,json.dumps(v))
def exercise(op):call('exercise',op)
def page(name):call('page',name)
def shot(name):capture(ns,out/(name+'.png'))
def show(name='overview'):return timed(lambda:ipc('monitor','open',name),lambda:layer(ns))
def close():
    ipc('monitor','close')
    wait(lambda:not layer(ns) and not layer('qs-launcher'))
    time.sleep(.28)
def check_log():
    lines=logs()
    bad=[s for s in lines if 'ERROR' in s or 'WARN' in s and 'built against Qt' not in s and 'qt.qpa.services: Failed to register with host portal' not in s]
    if bad:
        print(*[l[:210] for l in bad[:12]],sep='\n',flush=True)
        raise RuntimeError('Review private Monitor log')
def capture_run():
    store('first_ms',show())
    time.sleep(1.4)
    for rate in [1000,500,2000]:
        change('rate',rate)
        time.sleep(1)
        a=state()
        store(str(rate),sample(6))
        b=state()
        store('paint'+str(rate),[b[k]-a[k] for k in ('paints','paintMs','steps')])
    change('rate',1000)
    exercise('pause');time.sleep(.45)
    a=state()
    store('paused',sample(4))
    assert state()['paints']==a['paints']
    exercise('pause');time.sleep(1.2)
    time.sleep(8);shot('overview')
    exercise('expand');time.sleep(.8)
    store('expanded',sample(4));shot('expanded')
    exercise('expand');time.sleep(.6)
    for key in ['cpu','memory','gpu','storage','network','system','sensors','settings']:
        page(key);time.sleep(1.6 if key in ('cpu','network') else .45)
        shot(key)
        if key=='cpu':store('detail',sample(4))
    store('channels',state()['sensors'])
    page('processes');time.sleep(1.5)
    store('processes',sample(5))
    store('rows',state()['processes'])
    change('sort','memory');time.sleep(.4);assert state()['sorted']
    shot('tasks')
    change('tree',1);shot('tree')
    change('tree',2);shot('groups')
    change('tree',0)
    with sp.Popen(['sleep','12']) as child:
        try:
            time.sleep(1.2)
            call('filter','slp')
            assert 0<state()['matches']<state()['processes']
            call('pick',child.pid);wait(lambda:state()['detail'])
            shot('inspector')
            child.terminate();child.wait()
            wait(lambda:not state()['detail'])
        finally:
            if child.poll() is None:child.terminate()
    page('bench');time.sleep(.5)
    exercise('start');wait(lambda:state()['recording'])
    store('recording',sample(5))
    exercise('stop');wait(lambda:not state()['recording'])
    change('recordRate',500)
    exercise('start');time.sleep(2.4);exercise('stop')
    wait(lambda:len(state()['records'])==2)
    store('records',state()['records'])
    exercise('export')
    folder=home/'Documents/Aura Monitor'
    wait(lambda:len(list(folder.glob('*.csv')))==1 and len(list(folder.glob('*.json')))==1)
    assert len(json.loads(next(folder.glob('*.json')).read_text())['rows'])>=3
    time.sleep(3.8);shot('records')
    page('studio');shot('studio')
    exercise('custom');wait(lambda:state()['layout']=='Sessão')
    assert state()['count']==8
    exercise('layout');wait(lambda:(folder/'layout.json').is_file())
    exercise('import');wait(lambda:state()['layout']=='Local')
    page('overview');time.sleep(3.9);shot('custom')
    exercise('hardware')
    change('width',560);change('height',454)
    wait(lambda:state()['w']==560)
    shot('compact')
    change('width',935);change('height',618)
    probe('light',1);time.sleep(.8);shot('light');probe('light',0)
    exercise('pin');time.sleep(.3);exercise('pin')
    time.sleep(.5);close()
    store('closed',sample(4))
    times=[]
    for i in range(15):
        times.append(show());time.sleep(.34);close()
        if i in (4,9,14):store('cycle'+str(i+1),sample(1))
    store('warm_ms',times)
    run('hyprctl','output','create','headless','AURA-SECOND');time.sleep(.6)
    run('hyprctl','dispatch',"hl.dsp.focus({monitor='AURA-SECOND'})");time.sleep(.4)
    show()
    assert state()['monitor']=='AURA-SECOND'
    run('hyprctl','output','remove','AURA-SECOND');wait(lambda:not layer(ns) and not layer('qs-launcher'))
    print('PASS secondary display removal',flush=True)
    time.sleep(.6)
    ipc('panels','launcher');wait(lambda:layer('qs-launcher'))
    for word in ('cmd: open monitor','cmd: monitor processes','cmd: monitor sensors','s: cpu graph','s: monitor layout','p: qs','p: memory','p: cpu'):
        ipc('benchSearch','find',word)
        wait(lambda:ipc('benchSearch','first'),4)
        store(word,ipc('benchSearch','first'))
        assert stats[word]
    capture('qs-launcher',out/'launcher.png')
    origin=layer('qs-launcher')['address']
    ipc('benchSearch','accept')
    wait(lambda:layer(ns) or (layer('qs-launcher') or {}).get('address')==origin)
    wait(lambda:'target probeMonitor' in run('qs','-p',q,'ipc','show'))
    assert state()['page']=='processes'
    wait(lambda:state()['processes']>0)
    close()
    ipc('panels','launcher');wait(lambda:layer('qs-launcher'))
    # Match the private shell by PID. Another test session or a short-lived
    # qs IPC client can disappear between selection and the detail request.
    local_pid=layer('qs-launcher')['pid']
    ipc('benchSearch','find','p: '+str(local_pid))
    wait(lambda:ipc('benchSearch','first') in ('qs','quickshell'))
    origin=layer('qs-launcher')['address']
    ipc('benchSearch','accept')
    wait(lambda:layer(ns) or (layer('qs-launcher') or {}).get('address')==origin)
    wait(lambda:'target probeMonitor' in run('qs','-p',q,'ipc','show'))
    wait(lambda:state()['detail'])
    print('PASS launcher to live process detail',flush=True)
    page('studio');exercise('reduced');assert state()['fast']
    exercise('custom')
    change('width',762);time.sleep(1.4)
    check_log()
    close();stop();start();time.sleep(2);show()
    assert state()['w']==762 and state()['fast']
    assert state()['layout']=='Sessão' and state()['count']==8
    print('PASS restart, preferences and motion',flush=True)
    check_log()
    assert ipc('lock','isLocked')=='false'
    ipc('lock','engage')
    wait(lambda:ipc('lock','isLocked')=='true')
    ipc('monitor','open','processes');time.sleep(.8)
    assert not layer(ns)
    print('PASS lock guard',flush=True)
store('startup',start());time.sleep(5)
store('idle',sample(5))
try:
    capture_run()
except BaseException:
    logs()
    raise
finally:stop()
