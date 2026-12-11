"""On-demand compositor capture with FFmpeg encoding. No capture process survives the controller."""
import ctypes
import datetime
import hashlib
import json
import os
from pathlib import Path
import select
import signal
import subprocess as sp
import sys
import tempfile
import time
from capture import HERE,guard,output,run,runtime

def binary():
    src=HERE/"screen_stream.c";dest=runtime()/("stream-"+hashlib.sha256(src.read_bytes()).hexdigest()[:16])
    if dest.exists():return dest
    with tempfile.TemporaryDirectory(dir=runtime()) as temp:
        d=Path(temp);codes=[]
        for short,group,name in [("source","ext-image-capture-source","ext-image-capture-source-v1"),("capture","ext-image-copy-capture","ext-image-copy-capture-v1"),("foreign","ext-foreign-toplevel-list","ext-foreign-toplevel-list-v1")]:
            xml=Path("/usr/share/wayland-protocols/staging")/group/(name+".xml")
            run("wayland-scanner","client-header",xml,d/(short+".h"))
            code=d/(short+".c");run("wayland-scanner","private-code",xml,code);codes.append(code)
        run("cc","-O2","-I",d,src,*codes,"-lwayland-client","-o",d/"stream")
        os.replace(d/"stream",dest)
    return dest
def emit(**v):print(json.dumps(v),flush=True)
def geometry(mode,monitor):
    monitors=json.loads(output("hyprctl","-j","monitors"))
    if mode=="region":
        choice=sp.run(["slurp","-f","%x %y %w %h"],stdin=sp.DEVNULL,capture_output=True,text=True)
        if choice.returncode:return None,None
        x,y,w,h=map(int,choice.stdout.split())
    elif mode=="window":
        win=json.loads(output("hyprctl","-j","activewindow"))
        if not win.get("address"):raise ValueError("Nenhuma janela ativa")
        x,y=win["at"];w,h=win["size"]
    else:return next(m for m in monitors if m["name"]==monitor),None
    for m in monitors:
        scale=m["scale"];ox,oy=x-m["x"],y-m["y"]
        if ox>=0 and oy>=0 and (ox+w)*scale<=m["width"]+1 and (oy+h)*scale<=m["height"]+1:
            return m,[round(k*scale) for k in (w,h,ox,oy)]
    raise ValueError("Selecione uma região dentro de um monitor.")
def stop_with_parent(parent, sig):
    # The native capture and encoder also terminate if the controller is killed.
    if ctypes.CDLL(None,use_errno=True).prctl(1,int(sig),0,0,0)!=0:
        raise OSError(ctypes.get_errno(),"prctl")
    if os.getppid()!=parent:os.kill(os.getpid(),sig)

class End(Exception):pass
def record(mode,name,prefs):
    def stop(sig,frame):raise End()
    signal.signal(signal.SIGTERM,stop);signal.signal(signal.SIGINT,stop)
    stop_with_parent(os.getppid(),signal.SIGTERM)
    owner=os.getpid()
    children=[];part=None;encoder=None;started=False
    try:
        guard();m,crop=geometry(mode,name)
        if m is None:return
        if m["transform"]!=0:raise ValueError("Gravação requer um monitor sem rotação.")
        guard();profile=int(prefs.get("recordPreset",0))
        height,fps,rate=[(720,30,3000),(1080,60,5500),(1080,60,9000),(int(prefs.get("videoHeight",720)),int(prefs.get("fps",30)),int(prefs.get("bitrate",3500)))][profile]
        stream=sp.Popen([binary(),m["name"],str(fps)],stdout=sp.PIPE,stderr=sp.PIPE,preexec_fn=lambda:stop_with_parent(owner,signal.SIGTERM));children.append(stream)
        if not select.select([stream.stderr],[],[],5)[0]:raise ValueError("O compositor não ofereceu captura de vídeo.")
        dims=stream.stderr.readline().decode().strip().split()
        if len(dims)!=2 or not all(v.isdigit() for v in dims):raise ValueError("Formato de captura do compositor indisponível.")
        w,h=map(int,dims);height=min(height,crop[1] if crop else h)
        filters=([f"crop={crop[0]}:{crop[1]}:{crop[2]}:{crop[3]}"] if crop else [])+[f"scale=-2:{max(2,height//2*2)}"]
        cmd=["ffmpeg","-hide_banner","-loglevel","error","-y"]
        node=next(iter(sorted(Path("/dev/dri").glob("renderD*"))),None)
        va=bool(node) and sp.run(["ffmpeg","-loglevel","error","-vaapi_device",str(node),"-f","lavfi","-i","color=s=128x128","-vf","format=nv12,hwupload","-frames:v","1","-c:v","h264_vaapi","-f","null","-"],stdout=sp.DEVNULL,stderr=sp.DEVNULL).returncode==0
        if va:cmd+=["-vaapi_device",str(node)]
        cmd+=["-f","rawvideo","-pix_fmt","bgra","-video_size",f"{w}x{h}","-framerate",str(fps),"-i","pipe:0"]
        audio=[]
        if prefs.get("systemAudio"):audio.append(output("pactl","get-default-sink")+".monitor")
        if prefs.get("microphone"):
            source=output("pactl","get-default-source")
            if not source or source.startswith("@"):raise ValueError("Nenhum microfone disponível.")
            audio.append(source)
        for device in audio:cmd+=["-f","pulse","-i",device]
        if len(audio)==2:cmd+=["-filter_complex","[1:a][2:a]amix=inputs=2[a]","-map","0:v","-map","[a]"]
        if audio:cmd+=["-c:a","aac","-b:a","128k"]
        cmd+=["-vf",",".join(filters+(["format=nv12","hwupload"] if va else ["format=yuv420p"])),"-c:v","h264_vaapi" if va else "libx264","-b:v",str(rate)+"k"]
        if not va:cmd+=["-preset","veryfast"]
        directory=Path(prefs.get("videoDirectory") or Path.home()/"Videos"/"AURA").expanduser()
        if not directory.is_absolute():raise ValueError("Pasta de vídeo inválida.")
        directory.mkdir(parents=True,exist_ok=True)
        fd,name=tempfile.mkstemp(prefix=".aura-",suffix=".mkv",dir=directory);os.close(fd);part=Path(name)
        guard();encoder=sp.Popen(cmd+[str(part)],stdin=stream.stdout,stdout=sp.DEVNULL,stderr=sp.PIPE,preexec_fn=lambda:stop_with_parent(owner,signal.SIGINT));stream.stdout.close()
        time.sleep(.35)
        if encoder.poll() is not None:raise ValueError("Falha ao iniciar o codificador: "+encoder.stderr.read().decode()[:180])
        started=True;emit(recording=True,encoder="VA-API" if va else "CPU")
        while encoder.poll() is None and stream.poll() is None:time.sleep(.35)
        if encoder.poll() not in (0,None):raise ValueError("Gravação interrompida pelo codificador.")
    except End:pass
    finally:
        signal.signal(signal.SIGTERM,signal.SIG_IGN)
        for child in children:
            child.terminate();child.wait(timeout=3)
        if encoder:
            try:encoder.wait(timeout=3)
            except sp.TimeoutExpired:encoder.send_signal(signal.SIGINT);encoder.wait(timeout=5)
        if part and part.exists():
            if started and part.stat().st_size>1024 and encoder and encoder.returncode in (0,255):
                stamp=datetime.datetime.now().strftime("%Y-%m-%d_%H-%M-%S")
                final=part.with_name(f"AURA-{stamp}-{part.stem[-6:]}.mkv");os.replace(part,final);emit(saved=str(final))
            else:part.unlink(missing_ok=True)
if __name__=="__main__":
    os.umask(0o077)
    try:record(sys.argv[1],sys.argv[2],json.loads(sys.argv[3]))
    except Exception as e:emit(error=str(e))
