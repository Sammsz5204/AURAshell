"""Local, bounded text/PNG history. Clipboard data never leaves this process or local disk."""
import contextlib
import hashlib
import json
import os
from pathlib import Path
import sqlite3
import struct
import subprocess as sp
import sys
import tempfile
import time
from capture import HERE, copy, native, unlocked

MAX_ITEM=12*1024*1024
MAX_BYTES=32*1024*1024

@contextlib.contextmanager
def database(directory):
    directory.mkdir(parents=True,exist_ok=True,mode=0o700)
    db=sqlite3.connect(directory/"history.sqlite",timeout=5)
    try:
        db.execute("pragma secure_delete=ON")
        db.execute("create table if not exists entry (id text primary key, mime text, data blob, label text, stamp integer, pinned integer default 0)")
        with db:yield db
    finally:db.close()

def erase(db,directory,key):
    db.execute("delete from entry where id=?",(key,))
    (directory/(key+".png")).unlink(missing_ok=True)

def trim(db,directory,limit):
    while True:
        n,size=db.execute("select count(*),coalesce(sum(length(data)),0) from entry").fetchone()
        if n<=limit and size<=MAX_BYTES:return
        row=db.execute("select id from entry order by pinned,stamp limit 1").fetchone()
        if not row:return
        erase(db,directory,row[0])

def store(directory,mime,limit,exclusions):
    if not unlocked():return
    excluded={v.strip().casefold() for v in exclusions.split(",") if v.strip()}
    if excluded:
        try:
            app=json.loads(sp.check_output(["hyprctl","-j","activewindow"],text=True,timeout=2))
            if any(str(app.get(k,"")).casefold() in excluded for k in ("class","initialClass")):return
        except (OSError,ValueError,sp.SubprocessError):return
    image=mime=="image/png"
    bound=MAX_ITEM if image else 128*1024
    data=sys.stdin.buffer.read(bound+1)
    if not data or len(data)>bound or not unlocked():return
    if image:
        if data[:8]!=b"\x89PNG\r\n\x1a\n" or len(data)<33:return
        w,h=struct.unpack(">II",data[16:24])
        if not w or not h or w*h>32_000_000:return
        label=f"PNG · {w} × {h}"
    else:
        try:label=data.decode("utf8").strip()[:4000]
        except UnicodeError:return
        if not label or b"\x00" in data:return
        mime="text/plain"
    key=hashlib.sha256(mime.encode()+data).hexdigest()
    with database(directory) as db:
        db.execute("insert into entry(id,mime,data,label,stamp) values(?,?,?,?,?) on conflict(id) do update set stamp=excluded.stamp",(key,mime,data,label,time.time_ns()))
        trim(db,directory,limit)
        thumb=directory/(key+".png")
        if image and not thumb.exists() and db.execute("select 1 from entry where id=?",(key,)).fetchone():
            result=sp.run(["magick","-limit","memory","64MiB","-limit","map","96MiB","-limit","disk","0","png:-[0]","-thumbnail","144x90>","-strip","png:"+str(thumb)],input=data,stderr=sp.DEVNULL,timeout=5)
            if result.returncode:thumb.unlink(missing_ok=True)
    print("changed",flush=True)

def main(mode,folder,*args):
    directory=Path(folder)
    if mode=="watch":
        os.execv(native(),[str(native()),"watch",str(HERE/"history.py"),folder,*args])
    if mode=="store":return store(directory,args[0],int(args[1]),args[2])
    if not unlocked():return []
    with database(directory) as db:
        if mode=="clear":
            for key, in db.execute("select id from entry").fetchall():erase(db,directory,key)
            return []
        if mode=="list":
            trim(db,directory,int(args[0]))
            return [dict(key=k,label=l[:250],image=m=="image/png",pinned=bool(pin),thumb=str(directory/(k+".png")) if m=="image/png" and (directory/(k+".png")).exists() else "") for k,l,m,pin in db.execute("select id,label,mime,pinned from entry order by pinned desc,stamp desc")]
        key=args[0]
        if len(key)!=64 or any(c not in "0123456789abcdef" for c in key):raise ValueError("Entrada inválida")
        if mode=="delete":erase(db,directory,key)
        elif mode=="pin":db.execute("update entry set pinned=1-pinned where id=?",(key,))
        elif mode=="copy":
            row=db.execute("select mime,data from entry where id=?",(key,)).fetchone()
            if row:
                with tempfile.NamedTemporaryFile(dir=os.environ["XDG_RUNTIME_DIR"]) as f:
                    f.write(row[1]);f.flush();copy(Path(f.name),row[0]);return {"copied":True}
        return []
if __name__=="__main__":
    os.umask(0o077)
    try:
        result=main(*sys.argv[1:])
        if result is not None:print(json.dumps(result))
    except (OSError,RuntimeError,ValueError,sqlite3.Error,sp.SubprocessError) as exc:
        print(json.dumps({"error":str(exc)}))
