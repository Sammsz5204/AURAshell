"""Offline-first lyrics and bounded, on-demand album images."""
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import subprocess
import tempfile
import urllib.error
import urllib.parse
import urllib.request

from mpd_client import Client


def directory():
    config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home()/".config")
    for file in [config/"mpd/mpd.conf", Path.home()/".mpdconf", Path("/etc/mpd.conf")]:
        if not file.is_file():
            continue
        for line in file.read_text(errors="replace").splitlines():
            if line.strip().startswith("music_directory"):
                parts = shlex.split(line, comments=True)
                if len(parts) >= 2:
                    return Path(parts[1]).expanduser().resolve()
    return (Path.home()/"Music").resolve()


def parse_lyrics(text):
    offset = re.search(r"\[offset:([+-]?\d+)\]", text, re.I)
    shift = int(offset[1])/1000 if offset else 0
    timed, plain = [], []
    pattern = re.compile(r"\[(\d{1,3}):(\d\d)(?:[.:](\d{1,3}))?\]")
    for line in text.splitlines()[:4000]:
        words = pattern.sub("", line).strip()
        if not words or re.match(r"^\[(ar|al|ti|by|offset|length|re|ve):", words, re.I):
            continue
        plain.append(dict(at=-1, text=words))
        for match in pattern.finditer(line):
            at = int(match[1])*60 + int(match[2]) + float("0." + (match[3] or "0"))
            timed.append(dict(at=max(0, at-shift), text=words))
    return sorted(timed, key=lambda x: x["at"]) or plain


def store(path, data):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as temp:
        temp.write(data)
    os.replace(temp.name, path)


def digest(key):
    return hashlib.sha256(key.encode()).hexdigest()


class Assets:
    def __init__(self, cache):
        self.cache = cache
        self.root = directory()
        self.cache.mkdir(parents=True, exist_ok=True)
        self.saved = 0
        self.trim()

    def trim(self):
        files = [p for p in self.cache.iterdir() if p.suffix in (".jpg", ".lrc", ".miss")]
        size = 0
        for file in sorted(files, key=lambda p: p.stat().st_mtime, reverse=True):
            size += file.stat().st_size
            if size > 120 * 1024 * 1024:
                file.unlink(missing_ok=True)

    def local(self, uri):
        if "://" in uri or not uri:
            return None
        path = (self.root / uri).resolve()
        if path.is_relative_to(self.root) and path.is_file():
            return path
        return None

    def art(self, row):
        song = self.local(row["uri"])
        cover = None
        if song:
            for name in (song.stem, "cover", "folder", "front", "Cover", "Folder", "album"):
                for ext in (".jpg", ".png", ".jpeg", ".webp"):
                    path = song.with_name(name + ext)
                    if path.is_file() and path.resolve().is_relative_to(self.root):
                        cover = path
                        break
                if cover:
                    break
        stamp = str(cover.stat().st_mtime_ns) if cover else ""
        key = digest(str(cover) + stamp) if cover else digest(row["uri"] + row["stamp"])
        target = self.cache/(key + ".jpg")
        if target.is_file():
            return target.as_uri()
        miss = target.with_suffix(".miss")
        if miss.exists():
            return ""
        data = None
        if not cover:
            with Client() as client:
                data = client.picture(row["uri"])
            if not data:
                store(miss, b"")
                return ""
        cmd = ["ffmpeg", "-v", "error", "-nostdin", "-threads", "1", "-protocol_whitelist", "file,pipe",
               "-i", str(cover) if cover else "pipe:0", "-an", "-frames:v", "1",
               "-vf", "scale=840:840:force_original_aspect_ratio=decrease", "-threads", "1",
               "-q:v", "3", "-f", "image2pipe", "-c:v", "mjpeg", "pipe:1"]
        result = subprocess.run(cmd, input=data, capture_output=True, timeout=8)
        if not result.stdout or result.returncode:
            return ""
        store(target, result.stdout)
        self.saved += 1
        if self.saved % 40 == 0:
            self.trim()
        return target.as_uri()

    def lyrics(self, row, online):
        song = self.local(row["uri"])
        if song:
            for ext in (".lrc", ".LRC", ".txt"):
                path = song.with_suffix(ext)
                if path.is_file() and path.resolve().is_relative_to(self.root) and path.stat().st_size < 524288:
                    text = path.read_text(encoding="utf-8-sig", errors="replace")
                    return parse_lyrics(text), "Local"
        fields = dict(track_name=row["title"], artist_name=row["artist"])
        if row["album"]:
            fields["album_name"] = row["album"]
        if 1 <= row["length"] <= 3600:
            fields["duration"] = round(row["length"])
        query = urllib.parse.urlencode(fields)
        cache = self.cache/(digest(query) + ".lrc")
        if cache.exists():
            return parse_lyrics(cache.read_text()), "LRCLIB · cache"
        if not online or not row["artist"]:
            return [], "Sem letra local"
        request = urllib.request.Request("https://lrclib.net/api/get?" + query,
            headers={"User-Agent": "AURAshell Music (https://github.com/Sammsz5204/AURAshell)"})
        try:
            with urllib.request.urlopen(request, timeout=7) as response:
                record = json.loads(response.read(524288))
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return [], "Letra não encontrada"
            raise
        text = record.get("syncedLyrics") or record.get("plainLyrics")
        if not text:
            return [], "Instrumental" if record.get("instrumental") else "Letra indisponível"
        store(cache, text.encode())
        return parse_lyrics(text), "LRCLIB"
