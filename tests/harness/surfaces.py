"""Alternating baseline/candidate starts in a single disposable Wayland session."""
from bench import *
import collections
old,new,out=map(Path,sys.argv[1:4])
results={}
def memory():
    pid=next(pid for pid,sample in children().items() if sample[0]=='shell')
    buckets=collections.Counter()
    for line in Path(f'/proc/{pid}/smaps').read_text().splitlines():
        if '-' in line.split()[0]:
            entry=line.split()
            path=entry[5] if len(entry)>5 else 'anonymous'
            key='graphics' if any(word in path for word in ['radeon','renderD','dmabuf','dri/']) else 'library' if path.startswith('/usr/') else 'other' if path.startswith('/') else path
        if line.startswith("Pss:"):buckets[key]+=int(line.split()[1])
    return {k:round(v/1024,2) for k,v in buckets.most_common(10)}
def exercise(src,label):
    place(src)
    fluid=q/'design/FluidWindow.qml'
    shared=fluid.exists() and "function transformFrom(" in fluid.read_text()
    if shared:
        fluid.write_text(fluid.read_text().replace("running: panel.requestedVisible && (body.opacity<1", "running: panel.requestedVisible && (!!panel.trip || body.opacity<1"))
    path=q/'shell/bar'
    f=path/'EdgeStrip.qml' if (path/'EdgeStrip.qml').exists() else path/'Bar.qml'
    s=f.read_text()
    obj="strip" if f.name=="EdgeStrip.qml" else "bar"
    f.write_text(s.replace('    id: '+obj+'\n','    id: '+obj+'''
    property int frames:0
    Connections {
        target: '''+obj+'''.contentItem.Window.window
        function onFrameSwapped(){'''+obj+'''.frames++}
    }
    Quickshell.Io.IpcHandler {
        target:"barTest"
        function count():int{return '''+obj+'''.frames}
        function activate():void{'''+('strip.host' if obj=='strip' else 'bar')+'''.togglePanel("center")}
    }
''',1).replace('Quickshell.Io.IpcHandler','BarTest.IpcHandler').replace('import QtQuick\n','import QtQuick\nimport Quickshell.Io as BarTest\n',1))
    start()
    time.sleep(4)
    frames=int(ipc('barTest','count'))
    record=sample(4)
    record.update(maps=memory(),swaps=int(ipc('barTest','count'))-frames)
    record['control_ms']=timed(lambda:ipc('barTest','activate'),lambda:layer('qs-control-center'))
    time.sleep(.6)
    record["close_ms"]=timed(lambda:ipc('barTest','activate'),lambda:not layer("qs-control-center"))
    time.sleep(.7)
    record['after']=sample(1)
    if label=='before1':run('grim','-g','0,0 1920x64',out/'original.png')
    if label=='after1':run('grim','-g','0,0 1920x64',out/'classic.png')
    if fluid.exists():
        # Keep the settings page and number of operations identical. XIII
        # switches between two layers, XIII.V keeps one mapped during the run.
        # The IPC clock includes command startup, QML dispatch and page preparation.
        # FrameAnimation samples below describe the subsequent animated interval.
        latency=[]
        def cycles():
            ipc('panels','controls')
            time.sleep(.72)
            for i in range(5):
                latency.append(elapsed(lambda:ipc("panels","settings")))
                time.sleep(.72)
                assert layer('qs-control-center' if shared else 'aura-settings')
                latency.append(elapsed(lambda:ipc("panels","controls")))
                time.sleep(.72)
                assert layer('qs-control-center')
            ipc('panels','controls')
            time.sleep(1.25)
        record["cycling"]=sample(action=cycles)
        record["retained"]=sample(2)
        record["frames"]=[json.loads(line.split("BENCHFRAMES ")[1]) for line in logs() if "BENCHFRAMES [" in line]
        record["handoff_ms"]=latency
        if shared:
            ipc("panels","controls")
            time.sleep(.6)
            def rapid():
                for i in range(18):
                    ipc("panels","notifications" if i%2==0 else "controls")
                    time.sleep(.06)
            record["rapid"]=sample(action=rapid)
            time.sleep(.65)
            ipc("panels","controls")
            time.sleep(.8)
            assert not layer("qs-control-center")
    assert not any('WARN scene'  in l or 'ERROR' in l for l in logs())
    results[label]=record
    print(label,record['cpu'],record['pss'],record['maps'],record['swaps'],flush=True)
    (out/'idle.json').write_text(json.dumps(results,indent=2))
    stop()
order=sys.argv[4] if len(sys.argv)>4 else "ABBA"
counts={"A":0,"B":0}
for key in order:
    counts[key]+=1
    exercise(old if key=="A" else new,("before" if key=="A" else "after")+str(counts[key]))
