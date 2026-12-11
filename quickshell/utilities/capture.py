"""AURA's local capture worker. Clipboard ownership outlives the preview."""
import datetime as dt
import fcntl
import hashlib
import json
import os
from pathlib import Path
import select
import signal
import shutil
import subprocess as sp
import sys
import tempfile
import time

HERE=Path(__file__).resolve().parent
def run(*cmd,**kw):
    return sp.run(cmd,check=True,**kw)
def output(*cmd):
    return sp.check_output(cmd,text=True,timeout=4).strip()
def unlocked():
    try:return json.loads(output("hyprctl","-j","locked"))["locked"] is False
    except (ValueError,KeyError,OSError,sp.SubprocessError):return False
def guard():
    if not unlocked():raise RuntimeError("Captura bloqueada nesta sessão.")
def runtime():
    p=Path(os.environ["XDG_RUNTIME_DIR"])/"aura-utilities"
    p.mkdir(mode=0o700,exist_ok=True)
    return p
def native():
    xml=Path("/usr/share/qt6/wayland/protocols/wlr-data-control/wlr-data-control-unstable-v1.xml")
    source=HERE/"clipboard.c"
    binary=runtime()/("clipboard-"+hashlib.sha256(source.read_bytes()).hexdigest()[:16])
    with (runtime()/"build.lock").open("w") as lock:
        fcntl.flock(lock,fcntl.LOCK_EX)
        if not binary.exists():
            with tempfile.TemporaryDirectory(dir=runtime()) as folder:
                p=Path(folder)
                run("wayland-scanner","client-header",xml,p/"data-control.h")
                run("wayland-scanner","private-code",xml,p/"protocol.c")
                run("cc","-O2","-I",p,source,p/"protocol.c","-lwayland-client","-o",p/"clipboard")
                os.replace(p/"clipboard",binary)
    return binary
def copy(path,mime="image/png"):
    if shutil.which("wl-copy"):
        with path.open("rb") as src:run("wl-copy","--type",mime,stdin=src,stdout=sp.DEVNULL,stderr=sp.DEVNULL,timeout=6)
    else:
        proc=sp.Popen([native(),"copy",mime,path],stdin=sp.DEVNULL,stdout=sp.PIPE,stderr=sp.DEVNULL,start_new_session=True)
        try:
            if not select.select([proc.stdout],[],[],6)[0] or proc.stdout.readline()!=b"ready\n":
                raise RuntimeError("Falha ao copiar para a área de transferência.")
        except BaseException:
            proc.terminate();proc.wait();raise
        finally:proc.stdout.close()
def save(path,prefs):
    directory=Path(prefs.get("directory") or Path.home()/"Pictures"/"Screenshots").expanduser()
    if not directory.is_absolute():raise ValueError("Escolha uma pasta absoluta.")
    directory.mkdir(parents=True,exist_ok=True)
    name=dt.datetime.now().strftime(prefs.get("filename") or "%Y-%m-%d_%H-%M-%S")
    name=Path(name).name.removesuffix(".png")[:150] or "Screenshot"
    for i in range(10000):
        dest=directory/(name+(f"-{i}" if i else "")+".png")
        try:f=dest.open("xb")
        except FileExistsError:continue
        try:
            with f,path.open("rb") as src:shutil.copyfileobj(src,f)
        except BaseException:dest.unlink(missing_ok=True);raise
        return str(dest)
    raise ValueError("Muitos arquivos com o mesmo nome.")
def capture(mode,monitor,prefs):
    guard()
    time.sleep(max(0,min(60,int(prefs.get("delay",0)))))
    guard()
    for pattern in ("edit-*.png","capture-*.png"):
        for old in runtime().glob(pattern):
            if old.exists() and time.time()-old.stat().st_mtime>86400:old.unlink(missing_ok=True)
    cmd=["grim","-l","2"]
    if prefs.get("cursor"):cmd+=["-c"]
    if mode=="region":
        pick=sp.run(["slurp"],stdin=sp.DEVNULL,capture_output=True,text=True)
        if pick.returncode or not pick.stdout.strip():return {"cancelled":True}
        cmd+=["-g",pick.stdout.strip()]
    elif mode=="window":
        win=json.loads(output("hyprctl","-j","activewindow"))
        if not win.get("address"):raise ValueError("Nenhuma janela ativa.")
        (x,y),(w,h)=win["at"],win["size"]
        cmd+=["-g",f"{x},{y} {w}x{h}"]
    elif mode=="monitor":cmd+=["-o",monitor]
    elif mode!="desktop":raise ValueError("Modo de captura inválido.")
    guard()
    fd,name=tempfile.mkstemp(prefix="capture-",suffix=".png",dir=runtime());os.close(fd)
    path=Path(name)
    try:
        run(*cmd,path,timeout=15);guard()
        copied=prefs.get("autoCopy",True)
        result={"path":str(path),"copied":False,"saved":""}
        if copied:
            try:copy(path);result["copied"]=True
            except (OSError,RuntimeError,sp.SubprocessError):
                result["warning"]="Falha ao copiar. Tente Copiar novamente ou salve o PNG."
        if prefs.get("autoSave"):
            try:result["saved"]=save(path,prefs)
            except (ValueError,OSError) as e:result["warning"]=str(e)
        if prefs.get("sound") and shutil.which("paplay"):
            sp.Popen(["paplay","/usr/share/sounds/freedesktop/stereo/camera-shutter.oga"],stdout=sp.DEVNULL,stderr=sp.DEVNULL,start_new_session=True)
        return result
    except BaseException:path.unlink(missing_ok=True);raise
def main(args):
    action=args[0]
    if action=="capture":return capture(args[1],args[2],json.loads(args[3]))
    if action=="clean":
        p=Path(args[1])
        if p.parent==runtime() and p.name.startswith(("capture-","edit-")):p.unlink(missing_ok=True)
        return {}
    guard()
    if action=="copy":copy(Path(args[1]));return {"copied":True}
    if action=="save":return {"saved":save(Path(args[1]),json.loads(args[2]))}
    raise ValueError("Ação desconhecida")
if __name__=="__main__":
    def stop(signum, frame):raise SystemExit(0)
    signal.signal(signal.SIGTERM,stop)
    os.umask(0o077)
    try:print(json.dumps(main(sys.argv[1:])))
    except (RuntimeError,OSError,ValueError,sp.SubprocessError) as exc:print(json.dumps({"error":str(exc)}))
