"""Query recent files or a bounded set of nonhidden personal folders on demand."""
import json
import os
from pathlib import Path
import sys
import time
from urllib.parse import urlsplit,unquote
import xml.etree.ElementTree as ET
import sqlite3
import threading
import unicodedata

SKIP={"node_modules","vendor","target","build","dist","credentials","secrets","passwords","private","codex"}
SECRET={".kdbx",".kdb",".pem",".key",".p12",".pfx",".gpg",".age",".env"}


def fold(s):
    return ''.join(c for c in unicodedata.normalize('NFKD',s.casefold()) if not unicodedata.combining(c))


def locations(configured):
    # Same XDG locations as Aura Files. Never default to HOME or system roots.
    if configured.strip():
        paths = [Path(d.strip()).expanduser() for d in configured.splitlines() if d.strip()]
    else:
        from gi.repository import GLib
        paths = [Path(GLib.get_user_special_dir(getattr(GLib.UserDirectory,'DIRECTORY_'+tag))
                      or Path.home()/fallback) for tag,fallback in (
                          ('DOCUMENTS','Documents'),('DESKTOP','Desktop'),('DOWNLOAD','Downloads'),
                          ('PICTURES','Pictures'),('VIDEOS','Videos'),('MUSIC','Music'))]
    return list(dict.fromkeys(p for p in paths if p.is_absolute() and p not in (Path('/'), Path.home())
                              and (p.is_relative_to(Path.home()) or p.parts[1] not in ('dev','proc','sys','etc','boot','run','tmp','usr','var'))
                              and p.is_dir() and p.resolve()==p))


def recent_paths(db):
    if db and db.is_file():
        try:
            with sqlite3.connect(db.as_uri()+'?mode=ro',uri=True,timeout=.1) as conn:
                for path, in conn.execute('SELECT path FROM visits ORDER BY last DESC LIMIT 100'):
                    yield Path(path)
        except sqlite3.Error:
            pass
    recent = Path(os.environ.get('XDG_DATA_HOME') or Path.home()/'.local/share')/'recently-used.xbel'
    try:
        if recent.is_file() and recent.stat().st_size<4_000_000:
            for row in sorted(ET.parse(recent).getroot().findall('bookmark'),
                              key=lambda r:r.get('modified',''),reverse=True)[:120]:
                u=urlsplit(row.get('href',''))
                if u.scheme=='file' and not u.netloc:
                    yield Path(unquote(u.path))
    except (OSError,ET.ParseError,ValueError):
        pass


def results(req,stop):
    allowed=locations(req.get('roots',''))
    skip=SKIP | {s.strip().casefold() for s in req.get('exclude','').replace(',','\n').splitlines() if s.strip()}
    hidden=req.get('hidden',False)
    query=fold(req['query'])
    matches={}
    limit=req.get('limit',20)

    home = Path.home()

    def permitted(p):
        # Paths above HOME can themselves be named "private" or "build".
        parts = p.relative_to(home).parts if p.is_relative_to(home) else p.parts
        return (p.suffix.lower() not in SECRET and not p.name.lower().startswith(".env") and
                all(part.casefold() not in skip and part not in ('.ssh','.gnupg','.config','.aws','.git','.local')
                    and (hidden or not part.startswith('.')) for part in parts))

    def add(p,source,star=False):
        if p in matches or query not in fold(p.name) or not permitted(p):
            return
        if not p.is_absolute() or p==Path('/') or not (star or any(p.is_relative_to(root) for root in allowed)):
            return
        try:
            if p.resolve()!=p or not os.access(p,os.R_OK | (os.X_OK if p.is_dir() else 0)) or not (p.is_file() or p.is_dir()):
                return
            matches[p]=dict(name=p.name,path=str(p),folder=p.is_dir(),source=source,
                            size=p.stat().st_size,star=star)
        except (OSError,RuntimeError):
            pass

    for name in req.get('stars',[]):add(Path(name),'Favorito',True)
    for p in allowed:add(p,'Pasta')
    if req.get('recent',True):
        for p in recent_paths(Path(req['db']) if req.get('db') else None):
            if stop.is_set():return []
            add(p,'Recente')
    if len(query)>=2:
        budget=12000
        deadline=time.monotonic()+.35
        for root in allowed:
            if not permitted(root):continue
            for base,dirs,files in os.walk(root,followlinks=False):
                if stop.is_set():return []
                dirs[:]=[d for d in dirs if permitted(Path(base)/d) and not (Path(base)/d).is_symlink()]
                for name in dirs+files:
                    budget-=1
                    if budget<=0 or len(matches)>=limit*3 or stop.is_set() or time.monotonic()>deadline:break
                    if query in fold(name):add(Path(base)/name,'Arquivo')
                if budget<=0 or len(matches)>=limit*3 or time.monotonic()>deadline:break
    return sorted(matches.values(),key=lambda r:(fold(r['name'])!=query,not fold(r['name']).startswith(query),
                                                not r['star']))[:limit]


def search(query):
    return [row['path'] for row in results(dict(query=query),threading.Event())]


if __name__=='__main__':print(json.dumps({"query":sys.argv[1],"files":search(sys.argv[1])}))
