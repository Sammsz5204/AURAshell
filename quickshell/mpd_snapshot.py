"""Read one MPD snapshot after an idle event; keep only the current cover."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

def seconds(value):
    total = 0
    for part in value.split(":"):
        total = total * 60 + int(part)
    return total

def cover(uri, cache):
    cache.mkdir(parents=True, exist_ok=True)
    key = hashlib.sha256(("art2:" + uri).encode()).hexdigest()
    target = cache / key
    if not target.exists():
        for command in ("albumart", "readpicture"):
            result = subprocess.run(["mpc", "--quiet", command, "--", uri], capture_output=True, timeout=3)
            if result.returncode == 0 and result.stdout:
                data = result.stdout
                break
        else:
            data = b""
        with tempfile.NamedTemporaryFile(dir=cache, delete=False) as tmp:
            tmp.write(data)
        os.replace(tmp.name, target)
        for f in cache.iterdir():
            if f != target and re.fullmatch(r"[0-9a-f]{64}", f.name):
                f.unlink(missing_ok=True)
    return target.as_uri() if target.stat().st_size else ""

def snapshot(cache):
    sep = "\x1f"
    args = ["mpc", "-f",sep.join(("[%title%]", "[%artist%]", "[%album%]", "%file%")), "status"]
    lines = subprocess.check_output(args, text=True, timeout=3, env={**os.environ,"LC_ALL":"C"}).split("\n")
    if len(lines)<2 or sep not in lines[0]:
        return {}
    title, artist, album, uri = lines[0].split(sep, 3)
    match = re.search(r"\[(playing|paused)\].*?\s(\d+(?::\d+)+)/(\d+(?::\d+)+)",lines[1])
    try:
        art = cover(uri, cache)
    except (OSError, subprocess.SubprocessError):
        art = ""
    return dict(title=title or Path(uri).stem, artist=artist, album=album, art=art,
                playing=bool(match and match[1]=="playing"), pos=seconds(match[2]) if match else 0,
                length=seconds(match[3]) if match else 0)

if __name__=="__main__":
    try:
        print(json.dumps(snapshot(Path(sys.argv[1]).resolve())))
    except (OSError, ValueError, subprocess.SubprocessError):
        print("{}")
