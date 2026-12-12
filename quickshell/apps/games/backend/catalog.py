"""Read installed Steam manifests locally. Never run commands from metadata."""
import json
import os
from pathlib import Path
import re
import shutil

PAIR = re.compile(r'"([^"\\\n]+)"\s*"((?:[^"\\\n]|\\.)*)"')
UTILITY = re.compile(r"^(?:Proton(?: |$)|Steam Linux Runtime|Steamworks Common Redistributables|Steam Runtime|SteamVR$|Steam Deck (?:Media|Runtime))",re.I)


def fields(file):
    try:
        if not file.is_file() or file.stat().st_size > 2**20:
            return []
        with file.open(encoding="utf-8",errors="replace") as handle:
            return [(k.lower(), re.sub(r'\\(["\\])',r'\1',v)) for k,v in PAIR.findall(handle.read(2**20))]
    except OSError:
        return []


def artwork(root, appid):
    cache = root / "appcache/librarycache"
    folder = cache / appid
    for name in ("library_600x900.jpg","library_600x900.png","library_hero.jpg","header.jpg"):
        for p in (folder/name,cache/(appid+"_"+name)):
            if p.is_file():
                return p.as_uri()
    # Current Steam clients also use content hashes for localized assets.
    for name in ("library_600x900","library_hero","header"):
        for p in (folder/name).glob("*"):
            if p.suffix.lower() in (".jpg",".jpeg",".png",".webp") and p.is_file():
                return p.as_uri()
    return ""


def library(root):
    root = root.resolve()
    libs = {root}
    for k,v in fields(root / "steamapps/libraryfolders.vdf"):
        if k == "path" and v.startswith("/") and "\x00" not in v:
            libs.add(Path(v))
    for lib in sorted(libs):
        apps = lib / "steamapps"
        for file in apps.glob("appmanifest_*.acf"):
            data = dict(fields(file))
            appid = data.get("appid","")
            title = data.get("name","").strip()
            sub = data.get("installdir","")
            if not re.fullmatch(r"[0-9]{1,10}",appid) or file.stem != "appmanifest_"+appid:
                continue
            if not title or UTILITY.match(title) or not sub or Path(sub).name != sub or sub==".." or "\x00" in sub:
                continue
            try:
                flags = int(data.get("stateflags","0"))
                folder = apps / "common" / sub
                if not flags & 4 or not folder.is_dir():
                    continue
                yield dict(id="steam:"+appid, title=title, source="Steam", steam=appid,
                           folder=str(folder), art=artwork(root,appid), app="steam_app_"+appid)
            except (ValueError,OSError):
                continue


def scan(home):
    data=Path(os.environ.get("XDG_DATA_HOME") or home/".local/share")
    native=[data/"Steam",home/".steam/steam",home/".steam/root"]
    flat=home/".var/app/com.valvesoftware.Steam/data/Steam"
    roots=set()
    games={}
    for path in [*native,flat]:
        try:
            root=path.resolve()
            if root in roots or not root.is_dir():
                continue
            roots.add(root)
            available=bool(shutil.which("flatpak" if path==flat else "steam"))
            for row in library(root):
                games.setdefault(row["id"],dict(row,flat=path==flat,available=available))
        except (OSError,RuntimeError):
            continue
    return list(games.values())


if __name__ == "__main__":
    print(json.dumps(scan(Path.home()),ensure_ascii=True))
