"""A single lazy JSON-lines worker for AURA's layer-shell file panel."""
import collections
import json
import os
from pathlib import Path
import shutil
import subprocess as sp
import sys
import threading
from concurrent.futures import ThreadPoolExecutor
from gi.repository import Gio, GioUnix, GLib
import bridge
import catalog
import operations
import preview

write_lock=threading.Lock()
protocol=sys.stdout


def send(event,**args):
    with write_lock:
        try:
            print(json.dumps(dict(event=event,**args),ensure_ascii=True,separators=(',',':')),file=protocol,flush=True)
        except BrokenPipeError:
            # stdin EOF below cancels work and lets staged copies unwind.
            pass


class Worker:
    def __init__(self,state):
        state.mkdir(mode=0o700,parents=True,exist_ok=True)
        self.catalog=catalog.Catalog(state)
        self.manager=operations.Manager(send)
        self.reg=bridge.Registration(send)
        self.work=ThreadPoolExecutor(4)
        self.pictures=ThreadPoolExecutor(2)
        self.future={}
        self.monitors={}
        self.scans={}
        self.enumerations={}
        self.debounce={}
        self.media=None
        self.clipboard=None
        self.volume=Gio.VolumeMonitor.get()
        self.devices={}
        self.showing=False
        for signal in ['mount-added','mount-removed','mount-changed','volume-added','volume-removed']:
            self.volume.connect(signal,lambda *_: self.storage())

    def storage(self):
        mounted=self.volume.get_mounts()
        items=[]
        self.devices={}
        def add(obj,path,**flags):
            key=str(len(items))
            self.devices[key]=obj
            items.append(dict(key=key,name=obj.get_name(),path=path,**flags))
        for m in mounted:
            p=m.get_root().get_path()
            if p and not m.is_shadowed():
                add(m,p,unmount=m.can_unmount(),eject=m.can_eject())
        for v in self.volume.get_volumes():
            if not v.get_mount():
                add(v,'',mount=v.can_mount(),eject=v.can_eject())
        self.manager.mounts={r['path'] for r in items if r['path']}
        if self.showing:
            self.work.submit(self.describe,items)

    def describe(self,items):
        for p in ['/']+list(self.manager.mounts):
            if not any(i['path']==p for i in items):
                items.append(dict(name='Sistema',path=p))
        for r in items:
            if r['path']:
                try:
                    d=shutil.disk_usage(r['path'])
                    r.update(free=d.free,total=d.total)
                except OSError:pass
        send('devices',rows=items)

    def device(self,r):
        obj=self.devices[r['key']]
        op=r['action']
        name={'mount':'mount','eject':'eject_with_operation','unmount':'unmount_with_operation'}[op]
        if obj.get_name()!=r['name'] or not getattr(obj,'can_'+op)():
            raise ValueError('Dispositivo indisponível')
        def done(o,res,*args):
            try:
                getattr(o,name+'_finish')(res)
                self.storage()
            except GLib.Error as e:send('error',message=e.message)
        getattr(obj,name)(0,None,None,done)

    def unwatch(self,pane):
        if pane in self.scans:self.scans.pop(pane).set()
        if pane in self.enumerations:self.enumerations.pop(pane).cancel()
        if pane in self.monitors:self.monitors.pop(pane).cancel()
        if pane in self.debounce:GLib.source_remove(self.debounce.pop(pane))

    def watch(self,pane,path,hidden):
        if path.startswith('@'):return
        def changed(monitor, item, other, event):
            if not hidden and item.get_basename().startswith('.') and other is None:
                return
            # Publishing a staged transfer will produce its own rename event.
            if item.get_basename().startswith(('.aura-transfer-', '.aura-link-')) and other is None:
                return
            def refresh():
                self.debounce.pop(pane,None)
                send('refresh',pane=pane)
                return False
            if pane in self.debounce:GLib.source_remove(self.debounce[pane])
            self.debounce[pane]=GLib.timeout_add(240,refresh)
        try:
            monitor=Gio.File.new_for_path(path).monitor_directory(Gio.FileMonitorFlags.WATCH_MOVES,None)
            monitor.connect('changed',changed)
            self.monitors[pane]=monitor
        except GLib.Error:pass

    def browse(self,r):
        pane=r['pane']
        self.unwatch(pane)
        stop=self.scans[pane]=threading.Event()
        if not r.get('query') and not any(r.get('filter',{}).get(k) for k in ('ext','type','days','min','max')):
            self.watch(pane,r['path'],r['hidden'])
        def respond(event,**data):
            if not stop.is_set():send(event,pane=pane,seq=r['seq'],**data)
        def scan():
            try:self.catalog.list(r,stop,respond,self.manager.mounts)
            except Exception as e:respond('listError',message=str(e))
        self.enumerations[pane] = self.work.submit(scan)

    def cancel_picture(self, key):
        future = self.future.pop(key, None)
        if future:
            future.cancel()

    def picture(self, r):
        # Mutate the registry only on the GLib thread. An old callback may
        # arrive after a second request for the same URI and revision.
        key = r['key']
        if key in self.future:
            return
        if len(self.future) >= 96:
            oldest = next((k for k,f in self.future.items() if not f.running()), None)
            if oldest:
                self.cancel_picture(oldest)
                send('thumb',key=oldest,url='',aborted=True)
        future = self.pictures.submit(preview.thumbnail, r['path'])
        self.future[key] = future
        future.add_done_callback(lambda f: GLib.idle_add(self.publish_picture, key, f))

    def publish_picture(self, key, future):
        if self.future.get(key) is not future:
            return False
        del self.future[key]
        try:
            url = future.result()
        except Exception:
            url = ''
        send('thumb',key=key,url=url,aborted=future.cancelled())
        return False

    def stop_media(self):
        if self.media and self.media.poll() is None:
            self.media.terminate()
        self.media=None

    def task(self,r):
        try:
            op=r['op']
            path=r.get('path','')
            if op=='resolve':
                p=Path(catalog.local(path))
                if not os.path.lexists(p):raise FileNotFoundError(str(p))
                send('location',path=str(p.parent if r.get('reveal') or not p.is_dir() else p),
                     select=str(p) if r.get('reveal') or not p.is_dir() else '',pane=r['pane'],token=r.get('token'))
            elif op=='offer':
                self.clipboard=bridge.offer(r['paths'],r['cut'])
                threading.Thread(target=self.clipboard.wait,daemon=True).start()
                send('info',message='Pronto para colar' if r['cut'] else 'Seleção copiada')
            elif op=='paste':
                GLib.idle_add(self.dispatch,dict(op='job',data=bridge.paste(path)))
            elif op=='detail':
                send('detail',item=preview.inspect(path),seq=r['seq'])
            elif op in ('open','apps'):
                file=Gio.File.new_for_path(path)
                if op=='apps':
                    typ=file.query_info('standard::content-type',0,None).get_content_type()
                    apps=[dict(name=a.get_display_name(),id=a.get_id()) for a in Gio.AppInfo.get_all_for_type(typ) if a.get_id()]
                    send('apps',items=apps,path=path)
                else:
                    if r.get('app'):
                        app=GioUnix.DesktopAppInfo.new(r['app'])
                        if not app or not app.launch([file],None):
                            raise ValueError('Não foi possível abrir o aplicativo')
                    else:Gio.AppInfo.launch_default_for_uri(file.get_uri(),None)
                    self.catalog.record(path,False)
                    send('launched')
            elif op=='terminal':
                sp.Popen(['kitty','--directory',path],stdin=sp.DEVNULL,stdout=sp.DEVNULL,stderr=sp.DEVNULL,start_new_session=True)
                send('launched')
            else:raise ValueError('Pedido inválido')
        except Exception as e:
            if r.get('op') == 'resolve':
                send('error', message=str(e), token=r['token'])
            else:
                send('error', message=str(e))

    def dispatch(self,r):
        try:
            op=r['op']
            if op=='show':
                self.showing=True
                self.storage()
                send('places',home=str(Path.home()),rows=catalog.places(),audio=bool(shutil.which('ffplay')))
            elif op=='hide':
                self.showing=False
                for pane in list(self.scans):self.unwatch(pane)
                for future in list(self.future.values()):future.cancel()
                self.stop_media()
            elif op=='stop': self.unwatch(r['pane'])
            elif op=='list': self.browse(r)
            elif op=='job':self.manager.enqueue(r['data'])
            elif op=='control':
                job=self.manager.jobs.get(r['id'])
                if job:job.control(r['action'],r.get('every',False))
            elif op=='thumb':self.picture(r)
            elif op=='cancelThumb':self.cancel_picture(r['key'])
            elif op=='bus':self.reg.enable(r['enable'])
            elif op=='device':self.device(r)
            elif op=='media':
                self.stop_media()
                if r.get('path'):
                    p=preview.read_only(Path(r['path']))
                    self.media=sp.Popen(['ffplay','-nodisp','-autoexit','-t','30',*preview.FF,'-i',str(p)],
                             stdin=sp.DEVNULL,stdout=sp.DEVNULL,stderr=sp.DEVNULL)
                    def ended(proc):
                        code=proc.wait()
                        if self.media is proc:send('mediaEnd',failed=bool(code))
                    threading.Thread(target=ended,args=(self.media,),daemon=True).start()
            else:self.work.submit(self.task,r)
        except Exception as e:send('error',message=str(e))
        return False


def main():
    if os.geteuid()==0:raise SystemExit('Não execute Aura Files como root')
    os.umask(0o077)
    # Gio may inherit fd 1 into desktop applications. Keep the JSON channel
    # on a non-inheritable descriptor, like the explicit terminal launch.
    global protocol
    protocol=os.fdopen(os.dup(sys.stdout.fileno()),"w",encoding="utf-8")
    with open(os.devnull,"w") as sink:
        os.dup2(sink.fileno(),sys.stdout.fileno())
    worker=Worker(Path(sys.argv[1]))
    loop=GLib.MainLoop()
    def receive():
        for line in sys.stdin:
            try:GLib.idle_add(worker.dispatch,json.loads(line))
            except ValueError:send('error',message='Pedido inválido')
        GLib.idle_add(loop.quit)
    threading.Thread(target=receive,daemon=True).start()
    send('ready')
    loop.run()
    worker.stop_media()
    for stop in worker.scans.values():stop.set()
    for job in list(worker.manager.jobs.values()):job.control('cancel')
    worker.manager.tasks.join()
    worker.work.shutdown(cancel_futures=True)
    worker.pictures.shutdown(cancel_futures=True)


if __name__=='__main__':main()
