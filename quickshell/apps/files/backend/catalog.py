"""Read-only, cancellable directory scans. Never descend into symbolic links."""
import datetime
import json
import mimetypes
import os
from pathlib import Path
import pwd
import grp
import sqlite3
import stat
import time
from functools import lru_cache
from urllib.parse import urlsplit, unquote
import xml.etree.ElementTree as ET
from gi.repository import GLib, Gio
from operations import revision, trashed

HOME = Path.home()
SPECIAL = ['DESKTOP','DOCUMENTS','DOWNLOAD','MUSIC','PICTURES','VIDEOS','PUBLIC_SHARE','TEMPLATES']
NAMES = ['Mesa','Documentos','Downloads','Música','Imagens','Vídeos','Público','Modelos']
DEFAULT = ['Desktop','Documents','Downloads','Music','Pictures','Videos','Public','Templates']


def places():
    result = []
    for tag, title, fallback in zip(SPECIAL,NAMES,DEFAULT):
        path = Path(GLib.get_user_special_dir(getattr(GLib.UserDirectory,'DIRECTORY_'+tag)) or HOME/fallback)
        if path!=HOME and path.is_dir():
            result.append(dict(name=title,path=str(path),tag=tag))
    return result


def local(value):
    if value.startswith('file:'):
        u = urlsplit(value)
        if u.netloc not in ('','localhost') or not u.path.startswith('/'):
            raise ValueError('Somente arquivos locais')
        return unquote(u.path, errors='strict')
    return os.path.abspath(os.path.expanduser(value))


def fmt(stamp):
    return datetime.datetime.fromtimestamp(stamp).strftime('%d/%m/%y  %H:%M')


@lru_cache(maxsize=2048)
def mime(suffix):
    return mimetypes.guess_type('f'+suffix,strict=False)[0] or Gio.content_type_guess('f'+suffix,None)[0]


@lru_cache(maxsize=256)
def owner(uid, gid):
    try:
        return pwd.getpwuid(uid).pw_name+' : '+grp.getgrgid(gid).gr_name
    except KeyError:
        return str(uid)+' : '+str(gid)


@lru_cache(maxsize=256)
def readable_date(second):
    return fmt(second)


@lru_cache(maxsize=256)
def mode_text(mode):
    return stat.filemode(mode), format(mode & 0o777, '03o')


def row(p, original=None, deleted=''):
    return describe(str(p), (original or p).name, p.lstat(), original, deleted)


def describe(path, name, s, original=None, deleted=''):
    # Keep nanosecond revisions for safety. Only the display timestamp is rounded.
    link = stat.S_ISLNK(s.st_mode)
    folder, broken = stat.S_ISDIR(s.st_mode), False
    if link:
        try:
            folder = stat.S_ISDIR(os.stat(path).st_mode)
        except OSError:
            broken = True
    suffix = os.path.splitext(name)[1]
    typ = 'inode/directory' if folder else mime(suffix.lower())
    mode, octal = mode_text(s.st_mode)
    kind = 'Pasta' if folder else suffix[1:15].upper() or 'Arquivo'
    return dict(name=name or '/', path=path, dir=folder, link=link, broken=broken,
                revision=revision(s), size=s.st_size, time=s.st_mtime, date=readable_date(int(s.st_mtime)),
                mime=typ, kind=kind, mode=mode, octal=octal, owner=owner(s.st_uid,s.st_gid),
                owned=s.st_uid==os.getuid() and not link, origin=str(original or ''),
                deleted=deleted.replace('T',' '))


class Catalog:
    def __init__(self, directory):
        self.db = directory/'activity.sqlite'
        with self.connect() as db:
            db.execute('CREATE TABLE IF NOT EXISTS visits(path TEXT PRIMARY KEY, folder INTEGER, hits INTEGER, last REAL)')

    def connect(self):
        return sqlite3.connect(self.db,timeout=3)

    def record(self, p, folder):
        with self.connect() as db:
            db.execute('INSERT INTO visits VALUES(?,?,1,?) ON CONFLICT(path) DO UPDATE SET folder=excluded.folder,hits=hits+1,last=excluded.last',
                       (str(p),folder,time.time()))
            db.execute('DELETE FROM visits WHERE path IN (SELECT path FROM visits ORDER BY last DESC LIMIT -1 OFFSET 400)')

    def home(self,req):
        recent = {}
        with self.connect() as db:
            visited = list(db.execute('SELECT path, last FROM visits WHERE folder=1 ORDER BY hits DESC,last DESC LIMIT 20'))
            recent.update(db.execute('SELECT path, last FROM visits WHERE folder=0 ORDER BY last DESC LIMIT 60'))
        common = [Path(r['path']) for r in places()]
        modified = {}
        xbel = Path(GLib.get_user_data_dir())/'recently-used.xbel'
        try:
            if xbel.stat().st_size<4_000_000:
                for r in ET.parse(xbel).getroot().findall('bookmark'):
                    href = r.get('href','')
                    if not href.startswith('file:///'):
                        continue
                    p = Path(local(href))
                    if not p.is_relative_to(HOME) or any(c.startswith('.') for c in p.parts):
                        continue
                    when = r.get('visited') or r.get('modified')
                    if when:
                        stamp = datetime.datetime.fromisoformat(when).timestamp()
                        recent[str(p)] = max(recent.get(str(p),0),stamp)
        except (OSError,ValueError,ET.ParseError):
            pass
        for root in common:
            try:
                with os.scandir(root) as items:
                    for i,e in enumerate(items):
                        if i>=1200: break
                        if not e.name.startswith('.') and e.is_file(follow_symlinks=False):
                            modified[e.path]=e.stat(follow_symlinks=False).st_mtime
            except OSError:
                continue
        def items(paths, opened=False, cap=16):
            data = []
            for path in dict.fromkeys(paths):
                try:
                    p = Path(path)
                    if not req.get('hidden') and any(k.startswith('.') for k in p.parts):
                        continue
                    info=row(p)
                    if opened and info['dir']:continue
                    if opened:
                        info['opened']=fmt(recent[str(p)])
                    data.append(info)
                except (OSError,ValueError):
                    continue
                if len(data)>=cap: break
            return data
        return dict(suggested=items([p for p,t in visited if p not in req['stars']],cap=8),
                    favorites=items(req['stars']),common=items(common),
                    recent=items(sorted(recent,key=recent.get,reverse=True)[:100],True),
                    modified=items([p for p in sorted(modified,key=modified.get,reverse=True) if p not in recent][:30]),
                    devices=items(req['mounts']))

    def list(self,req,stop,send,mounts):
        path=req['path']
        if path=='@home':
            send('home',sections=self.home(req))
            return
        rows=[]
        errors=0
        if path=='@trash':
            for p,origin,date,meta in trashed(mounts):
                try: rows.append(row(p,origin,date))
                except OSError:errors+=1
        elif path=='@recent':
            with self.connect() as db:
                for (value,) in db.execute('SELECT path FROM visits WHERE folder=1 ORDER BY last DESC'):
                    try: rows.append(row(Path(value)))
                    except OSError:continue
        else:
            query=req.get('query','').casefold()
            f=req.get('filter',{})
            exts={x.strip().lstrip('.').lower() for x in f.get('ext','').split(',') if x.strip()}
            threshold=time.time()-int(f.get('days',0) or 0)*86400
            searching=bool(query or any(f.get(k) for k in ['ext','type','days','min','max']))
            start=[Path(local(p)) for p in (req.get('roots') or [path])]
            stack=list(dict.fromkeys(start))
            seen=set()
            last=time.monotonic()
            pending=[]
            while stack:
                folder=stack.pop()
                if stop.is_set():return
                if folder in seen:continue
                seen.add(folder)
                try:
                    with os.scandir(folder) as entries:
                        for e in entries:
                            if stop.is_set():return
                            if e.name.startswith('.aura-transfer-') or (not req['hidden'] and e.name.startswith('.')):continue
                            try:
                                if searching and f.get('recursive') and e.is_dir(follow_symlinks=False) and not os.path.ismount(e.path):
                                    stack.append(Path(e.path))
                                if query and query not in e.name.casefold():continue
                                if exts and os.path.splitext(e.name)[1][1:].lower() not in exts:continue
                                obj=describe(e.path, e.name, e.stat(follow_symlinks=False))
                                if f.get('type') and not obj['mime'].startswith(f['type']):continue
                                if int(f.get('days',0) or 0)>0 and obj['time']<threshold:continue
                                if f.get('min') and obj['size']<float(f['min'])*1024:continue
                                if f.get('max') and obj['size']>float(f['max'])*1024:continue
                                rows.append(obj)
                                if searching and len(rows) <= 512:
                                    pending.append(obj)
                                    if len(pending)>=128 or time.monotonic()-last>.15:
                                        send('partial',rows=pending)
                                        pending=[]
                                        last=time.monotonic()
                            except OSError:
                                errors+=1
                except OSError:
                    if folder in start:raise
                    errors+=1
            if not searching and req.get('visit'):
                self.record(path,True)
        if stop.is_set():return
        field=req.get('sort','name')
        rows.sort(key=lambda r: (r[field].casefold() if isinstance(r[field],str) else r[field],r['name'].casefold()),reverse=req.get('desc',False))
        rows.sort(key=lambda r:not r['dir'])
        for offset in range(0,len(rows),320):
            if stop.is_set():return
            send('batch',rows=rows[offset:offset+320])
        send('listed',total=len(rows),errors=errors)
