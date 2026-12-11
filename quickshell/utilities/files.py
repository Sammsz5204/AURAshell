"""Query recent files or a bounded set of nonhidden personal folders on demand."""
import json
import os
from pathlib import Path
import sys
import time
from urllib.parse import urlsplit,unquote
import xml.etree.ElementTree as ET
import subprocess as sp
import shutil

def roots():
    home=Path.home();dirs=[]
    for name,default in [("DOCUMENTS","Documents"),("DESKTOP","Desktop"),("DOWNLOAD","Downloads"),("PICTURES","Pictures"),("VIDEOS","Videos"),("MUSIC","Music")]:
        path=home/default
        if (Path(os.environ.get("XDG_CONFIG_HOME") or home/".config")/"user-dirs.dirs").is_file() and shutil.which("xdg-user-dir"):
            try:path=Path(sp.check_output(["xdg-user-dir",name],text=True,timeout=.5).strip())
            except (OSError,sp.SubprocessError):pass
        if path.is_relative_to(home) and path!=home and path.is_dir() and path.resolve()==path and path not in dirs:dirs.append(path)
    return dirs
def search(query):
    allowed=roots();query=query.casefold()
    def safe(f):
        return any(f.is_relative_to(r) for r in allowed) and all(not x.startswith(".") and x.casefold() not in SKIP for x in f.parts) and f.suffix.lower() not in SECRET and f.is_file() and f.resolve()==f
    hits=[];recent=Path(os.environ.get("XDG_DATA_HOME") or Path.home()/".local/share")/"recently-used.xbel"
    if recent.is_file() and recent.stat().st_size<4_000_000:
        try:
            for row in sorted(ET.parse(recent).getroot().findall("bookmark"),key=lambda r:r.get("modified",""),reverse=True):
                u=urlsplit(row.get("href",""));f=Path(unquote(u.path))
                if u.scheme=="file" and not u.netloc and query in f.name.casefold() and safe(f) and f not in hits:hits.append(f)
                if len(hits)>=20:break
        except (ET.ParseError,OSError):pass
    if len(query)>=2:
        end=time.monotonic()+.35;budget=12000
        for root in allowed:
            for base,dirs,files in os.walk(root):
                dirs[:]=[n for n in dirs if not n.startswith(".") and n.casefold() not in SKIP and not (Path(base)/n).is_symlink()]
                budget-=len(files)+len(dirs)+1
                for n in files:
                    if query in n.casefold() and len(hits)<20:
                        f=Path(base)/n
                        if safe(f) and f not in hits:hits.append(f)
                if budget<=0 or time.monotonic()>end or len(hits)>=20:return list(map(str,hits))
    return list(map(str,hits))
SKIP={"node_modules","vendor","target","build","dist","credentials","secrets","passwords","private","codex"}
SECRET={".kdbx",".kdb",".pem",".key",".p12",".pfx",".gpg",".age",".env"}
if __name__=="__main__":print(json.dumps({"query":sys.argv[1],"files":search(sys.argv[1])}))
