import json
from pathlib import Path
import shutil
import subprocess as sp
groups={"Captura":["grim","slurp"],"Editor":["magick"],"Gravação":["ffmpeg","pactl","cc","wayland-scanner"],"Clipboard nativo":["cc","wayland-scanner"]}
lines=[]
for name,tools in groups.items():
    missing=[t for t in tools if not shutil.which(t)]
    lines.append(name+" · "+("faltando "+", ".join(missing) if missing else "disponível"))
for tool,fallback in [("wl-copy","clipboard nativo"),("hyprpicker","slurp + grim")]:
    lines.append(tool+" · "+("disponível" if shutil.which(tool) else fallback))
devices={};import sys
if shutil.which("pactl"):
    for kind in ("sink","source"):
        try:
            rows=json.loads(sp.check_output(["pactl","-f","json","list",kind+"s"],timeout=2))
            devices[kind]=[{"name":r["name"],"label":r["description"]} for r in rows if not r["name"].endswith(".monitor")]
            if len(sys.argv)==3 and sys.argv[1]==kind and any(r["name"]==sys.argv[2] for r in devices[kind]):
                sp.run(["pactl","set-default-"+kind,sys.argv[2]],check=True,timeout=2)
            devices["current"+kind]=sp.check_output(["pactl","get-default-"+kind],text=True,timeout=2).strip()
        except (ValueError,OSError,sp.SubprocessError):pass
profiles=[]
if shutil.which("powerprofilesctl"):
    try:
        import re
        profiles=re.findall(r"^\s*\*?\s*(balanced|performance|power-saver):",sp.check_output(["powerprofilesctl","list"],text=True,timeout=2),re.M)
        if len(sys.argv)==3 and sys.argv[1]=="profile" and sys.argv[2] in profiles:sp.run(["powerprofilesctl","set",sys.argv[2]],check=True,timeout=2)
        devices["currentprofile"]=sp.check_output(["powerprofilesctl","get"],text=True,timeout=2).strip()
    except (OSError,sp.SubprocessError):pass
devices["profile"]=[{"name":v,"label":v} for v in profiles]
for capacity in Path("/sys/class/power_supply").glob("*/capacity"):
    try:lines.append(capacity.parent.name+" · "+capacity.read_text().strip()+"%")
    except OSError:pass
print(json.dumps(dict(devices,summary="\n".join(lines))))
