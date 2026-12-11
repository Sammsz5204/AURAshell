"""Sample once and release the picker before reading the Wayland output."""
import colorsys,json,signal,subprocess as sp,shutil
from capture import guard
def pick():
    guard()
    if shutil.which("hyprpicker"):
        r=sp.run(["hyprpicker","-f","hex"],stdin=sp.DEVNULL,capture_output=True,text=True)
        if r.returncode or not r.stdout.strip():return {"cancelled":True}
        rgb=bytes.fromhex(r.stdout.strip().lstrip("#"))
    else:
        r=sp.run(["slurp","-p","-f","%x,%y 1x1"],stdin=sp.DEVNULL,capture_output=True,text=True)
        if r.returncode or not r.stdout.strip():return {"cancelled":True}
        guard()
        frame=sp.check_output(["grim","-s","1","-g",r.stdout.strip(),"-"],timeout=5)
        rgb=sp.check_output(["magick","png:-","-alpha","off","-colorspace","sRGB","-depth","8","rgb:-"],input=frame,timeout=4)[:3]
    guard()
    if len(rgb)!=3:raise ValueError("Amostra de cor inválida")
    h,l,s=colorsys.rgb_to_hls(*(c/255 for c in rgb))
    return {"hex":"#"+rgb.hex().upper(),"rgb":"rgb(%d, %d, %d)"%tuple(rgb),"hsl":f"hsl({h*360:.0f}, {s*100:.0f}%, {l*100:.0f}%)"}
if __name__=="__main__":
    def stop(sig,frame):raise SystemExit(0)
    signal.signal(signal.SIGTERM,stop)
    try:print(json.dumps(pick()))
    except Exception as e:print(json.dumps({"error":str(e)}))
