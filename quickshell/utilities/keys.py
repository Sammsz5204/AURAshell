"""Edit only AURA's data-only shortcut overrides, with conflict checks and recovery."""
import fcntl
import json
import os
from pathlib import Path
import re
import shutil
import subprocess as sp
import sys
import tempfile

DEFAULT=Path(__file__).with_name("defaults.tsv")
DIR=Path(os.environ.get("XDG_STATE_HOME") or Path.home()/".local/state")/"aura-utilities"
FILE=DIR/"keys.tsv"
BACKUP=DIR/"keys.previous"
MODS={"SUPER":64,"CTRL":4,"ALT":8,"SHIFT":1}
def load(path):
    return dict(line.split("\t",1) for line in path.read_text().splitlines() if "\t" in line) if path.exists() else {}
def signature(chord):
    parts=[p.strip().upper() for p in chord.split("+")]
    if parts==["-"]:return None
    mods,key=parts[:-1],parts[-1]
    if len(set(mods))!=len(mods) or any(m not in MODS for m in mods) or not re.fullmatch(r"[A-Z0-9]|F(?:[1-9]|1[0-9]|2[0-4])|PRINT|SPACE|HOME|END|INSERT|DELETE|PAUSE",key):
        raise ValueError("Combinação inválida")
    if not mods and len(key)==1:raise ValueError("Use um modificador com letras e números")
    return sum(MODS[m] for m in mods),key
def write(path,data):
    with tempfile.NamedTemporaryFile(dir=DIR,delete=False) as f:
        f.write(data);f.flush();os.fsync(f.fileno())
    os.replace(f.name,path)
def main(action,key="",chord=""):
    defaults=load(DEFAULT);before=load(FILE);current=defaults|before
    if action=="list":return current
    if action=="restore" and not BACKUP.exists():raise ValueError("Nenhum backup disponível")
    candidate=load(BACKUP) if action=="restore" else ({} if action=="reset" else before.copy())
    if action=="set":
        if key not in defaults:raise ValueError("Ação desconhecida")
        signature(chord);candidate[key]=chord
    elif action not in ("reset","restore"):raise ValueError("Operação desconhecida")
    other=[(r["modmask"],r["key"].upper()) for r in json.loads(sp.check_output(["hyprctl","-j","binds"])) if not r["submap"]]
    seen=set()
    for k,v in (defaults|candidate).items():
        sig=signature(v)
        if sig is None:continue
        if sig in seen or (v!=current[k] and sig in other and not any(signature(c)==sig for c in current.values())):
            raise ValueError("Este atalho já está em uso: "+v)
        seen.add(sig)
    prev=FILE.read_bytes() if FILE.exists() else b""
    write(BACKUP,prev);write(FILE,"".join(f"{k}\t{v}\n" for k,v in candidate.items() if k in defaults).encode())
    try:
        sp.run(["hyprctl","reload"],check=True,stdout=sp.DEVNULL,timeout=5)
    except BaseException:
        write(FILE,prev);raise
    return defaults|candidate
if __name__=="__main__":
    os.umask(0o077)
    try:
        if sys.argv[1]=="list":result=main("list")
        else:
            DIR.mkdir(parents=True,exist_ok=True)
            with (DIR/"keys.lock").open("a") as lock:
                fcntl.flock(lock,fcntl.LOCK_EX);result=main(*sys.argv[1:])
        print(json.dumps(result))
    except Exception as e:print(json.dumps({"error":str(e)}))
