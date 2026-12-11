"""Flatten a bounded list of local annotations into a new PNG."""
import json
import math
import os
from pathlib import Path
import struct
import sys
import tempfile

from capture import runtime, run, guard, output

def render(source,actions):
    guard()
    with source.open("rb") as f:
        head=f.read(24)
    if head[:8]!=b"\x89PNG\r\n\x1a\n":raise ValueError("PNG inválido")
    w,h=struct.unpack(">II",head[16:24])
    if w*h>48_000_000:raise ValueError("Imagem grande demais para editar")
    cmd=["magick","-limit","thread","2",str(source)]
    colors=["#ff5555","#ffdc58","#92f3ce","#ffffff","#111111"]
    for a in actions[:80]:
        kind=a["tool"]; color=colors[int(a.get("color",0))%len(colors)]
        points=[(max(0,min(w-1,round(x*w))),max(0,min(h-1,round(y*h)))) for x,y in a["points"][:600]]
        if not points:continue
        (x,y),(u,v)=points[0],points[-1]
        left,top=min(x,u),min(y,v);rw,rh=abs(x-u)+1,abs(y-v)+1
        box=f"{rw}x{rh}+{left}+{top}";line=max(2,min(18,round(max(w,h)/370)))
        if kind=="crop":
            cmd+=["-crop",box,"+repage"];w,h=rw,rh;continue
        if kind=="pixel":
            cmd+=["(","+clone","-crop",box,"+repage","-scale",f"{max(1,rw//18)}x{max(1,rh//18)}!","-scale",f"{rw}x{rh}!",")","-geometry",f"+{left}+{top}","-compose","over","-composite"]
            continue
        if kind=="text":
            label="\u200b"+str(a.get("text",""))[:180].replace("\\","\\\\").replace("%","%%")
            size=max(14,line*6)
            cmd+=["-fill",color,"-stroke","none","-font",output("fc-match","-f","%{file}","sans-serif"),"-pointsize",str(size),"-annotate",f"+{x}+{y+size}",label];continue
        cmd+=["-fill",color+"66" if kind=="highlight" else "none","-stroke","none" if kind=="highlight" else color,"-strokewidth",str(line)]
        if kind in ("rect","highlight"):drawing=f"rectangle {left},{top} {left+rw-1},{top+rh-1}"
        elif kind=="pen" and len(points)>1:drawing="polyline "+" ".join(f"{a},{b}" for a,b in points)
        elif kind=="arrow":
            theta=math.atan2(v-y,u-x);size=min(max(12,line*5),math.hypot(v-y,u-x)*.4)
            ends=[(round(u-size*math.cos(theta+k)),round(v-size*math.sin(theta+k))) for k in [-.55,.55]]
            drawing=f"line {x},{y} {u},{v} polyline {ends[0][0]},{ends[0][1]} {u},{v} {ends[1][0]},{ends[1][1]}"
        else:continue
        cmd+=["-draw",drawing]
    fd,name=tempfile.mkstemp(prefix="edit-",suffix=".png",dir=runtime());os.close(fd)
    try:
        run(*cmd,"-strip",name,timeout=30);guard()
        return {"path":name}
    except BaseException:Path(name).unlink(missing_ok=True);raise
if __name__=="__main__":
    try:print(json.dumps(render(Path(sys.argv[1]),json.load(sys.stdin))))
    except Exception as e:print(json.dumps({"error":str(e)}))
