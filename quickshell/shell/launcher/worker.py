"""On-demand JSON-lines bridge. Only the latest request per source can publish."""
from functools import lru_cache
import json
import re
import unicodedata
import os
from pathlib import Path
import sys
import threading
from concurrent.futures import ThreadPoolExecutor

root = Path(__file__).resolve().parents[2]
sys.path.insert(0,str(root/'utilities'))
sys.path.insert(0,str(root/'apps/files/backend'))
from files import results


running = {}
output = threading.Lock()


def fold(text):
    text = unicodedata.normalize("NFD", text)
    return re.sub(r"[\u0300-\u036f]", "", text).lower()


@lru_cache(maxsize=1)
def emoji_catalog():
    # Scoped to this launcher's existing worker. The picker remains independent.
    raw = json.loads((root / "data/emoji_data.json").read_text())
    return [(r["e"], r["n"], fold(r["n"]), re.sub(r"[_:]+", " ", fold(r["k"])).strip())
            for r in raw]


def emoji_candidates(req, stop):
    # The UI applies its usual scoring, history and tie order. Keep the same
    # first 3*limit ordinary matches, plus exact, prefix and recent candidates.
    needle = req["query"]
    words = needle.split()
    recent = set(req.get("recent", [])[:24])
    limit = min(256, max(1, req["limit"]))
    rows = []
    ordinary = prefixes = 0
    for glyph, name, title, terms in emoji_catalog():
        if stop.is_set():
            return []
        if not needle:
            if len(rows) >= limit and glyph not in recent:
                continue
        elif needle != glyph:
            if not all(w in terms or w in name for w in words):
                continue
            if title.startswith(needle):
                if prefixes >= limit and title != needle:
                    continue
                prefixes += 1
            elif ordinary >= 3 * limit:
                continue
            else:
                ordinary += 1
        rows.append(dict(e=glyph, n=name, search=terms))
    return rows


def run(req, stop):
    op=req['op']
    try:
        if op=='files':
            rows=results(req,stop)
        elif op=='emoji':
            rows=emoji_candidates(req,stop)
        elif op=='thumb':
            from preview import thumbnail
            rows=[thumbnail(req['path'])]
        elif op=='entry':
            from gi.repository import GioUnix
            info=GioUnix.DesktopAppInfo.new(req['entry'].removesuffix('.desktop')+'.desktop')
            rows=[info.get_filename()] if info else []
        else:
            return
        packet=dict(rows=rows)
    except Exception:
        packet=dict(rows=[],error='Fonte indisponível')
    with output:
        if not stop.is_set():
            print(json.dumps(dict(op=op,token=req['token'],**packet)),flush=True)


if __name__=='__main__':
    os.umask(0o077)
    with ThreadPoolExecutor(max_workers=3) as pool:
        for line in sys.stdin:
            request=json.loads(line)
            op=request['op']
            for key in list(running):
                if key==op or op=='cancel':
                    flag,task=running.pop(key)
                    flag.set()
                    task.cancel()
            if op!='cancel':
                flag=threading.Event()
                running[op]=(flag,pool.submit(run,request,flag))
        for flag,task in running.values():
            flag.set()
            task.cancel()
