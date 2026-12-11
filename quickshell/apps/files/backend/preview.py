"""Local read-only previews. Only known formats reach external decoders."""
import hashlib
import json
import os
from pathlib import Path
import stat
import subprocess as sp
import tempfile
import gi
gi.require_version('GdkPixbuf','2.0')
from gi.repository import GdkPixbuf, GLib
from catalog import row

CACHE = Path(GLib.get_user_cache_dir())/'thumbnails/large'
FORMATS = 'mov,matroska,webm,avi,mp3,ogg,flac,wav,aac,asf,mpeg,mpegts,flv'
FF = ['-v','error','-protocol_whitelist','file,pipe','-format_whitelist',FORMATS]


def read_only(p):
    if not stat.S_ISREG(p.lstat().st_mode):
        raise ValueError('Prévia indisponível')
    return p


def decode(p,typ,size):
    read_only(p)
    if typ.startswith('image/') and typ!='image/svg+xml':
        if p.stat().st_size>100*1024*1024:return None
        with p.open('rb') as stream:
            magic=stream.read(12)
        if not magic.startswith((b'\x89PNG',b'\xff\xd8',b'GIF8',b'RIFF',b'BM',b'II*',b'MM\x00')):
            return None
        return GdkPixbuf.Pixbuf.new_from_file_at_scale(str(p),size,size,True).apply_embedded_orientation()
    if typ=='application/pdf':
        cmd=['pdftoppm','-singlefile','-scale-to',str(size),'-png',str(p)]
    elif typ.startswith('video/'):
        cmd=['ffmpeg','-nostdin',*FF,'-threads','1','-i',str(p),'-an','-frames:v','1','-vf',
             f'scale={size}:{size}:force_original_aspect_ratio=decrease','-f','image2pipe','-c:v','png','pipe:1']
    else:return None
    data=sp.run(cmd,timeout=9,capture_output=True,check=True).stdout
    loader=GdkPixbuf.PixbufLoader.new_with_type('png')
    loader.write(data)
    loader.close()
    return loader.get_pixbuf()


def thumbnail(path,large=False):
    p=Path(path)
    info=row(p)
    if info['dir'] or info['link']:return ''
    uri=p.as_uri()
    key=hashlib.md5(uri.encode(),usedforsecurity=False).hexdigest()+'.png'
    cache=CACHE.parent/('xx-large' if large else 'large')
    cache.mkdir(mode=0o700,parents=True,exist_ok=True)
    out=cache/key
    stamp=str(int(info['time']))
    if out.is_file() and not out.is_symlink():
        try:
            thumb=GdkPixbuf.Pixbuf.new_from_file(str(out))
            if (thumb.get_option('tEXt::Thumb::URI')==uri and thumb.get_option('tEXt::Thumb::MTime')==stamp
                and thumb.get_option('tEXt::Aura::Revision') in (None,info['revision'])):
                return out.as_uri()+'?v='+info['revision']
        except GLib.Error:pass
    pix=decode(p,info['mime'],1024 if large else 256)
    if not pix:return ''
    name=None
    try:
        with tempfile.NamedTemporaryFile(dir=cache,delete=False) as temp:
            name=temp.name
        pix.savev(name,'png',['tEXt::Thumb::URI','tEXt::Thumb::MTime','tEXt::Aura::Revision'],[uri,stamp,info['revision']])
        os.replace(name,out)
    finally:
        if name:Path(name).unlink(missing_ok=True)
    return out.as_uri()+'?v='+info['revision']


def inspect(path):
    p=Path(path)
    data=row(p)
    if data['link']:
        data['target']=os.readlink(p)
    elif stat.S_ISREG(p.lstat().st_mode):
        typ=data['mime']
        if typ.startswith(('image/','video/')) or typ=='application/pdf':
            try:data['preview']=thumbnail(path,True)
            except (OSError,GLib.Error,sp.SubprocessError):pass
        if typ.startswith(('audio/','video/')):
            try:
                args=['ffprobe',*FF,'-show_entries','format=duration:format_tags=artist,album,title','-of','json',path]
                fmt=json.loads(sp.check_output(args,timeout=5,stderr=sp.DEVNULL))['format']
                data['media']=' · '.join([str(t) for t in fmt.get('tags',{}).values()]+[str(round(float(fmt.get('duration',0))))+' s'])
            except (OSError,KeyError,ValueError,sp.SubprocessError):pass
        elif not data.get('preview'):
            with p.open('rb') as f:
                head=f.read(65536)
            if b'\0' not in head:
                data['text']=head.decode('utf-8-sig','replace')
                data['truncated']=data['size']>len(head)
    return data
