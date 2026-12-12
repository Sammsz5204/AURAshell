"""Read-only process snapshots for the launcher and future Monitor views."""
import os
from pathlib import Path
import time
from unicodedata import normalize

TICKS = os.sysconf("SC_CLK_TCK")
PAGE = os.sysconf("SC_PAGE_SIZE")


def snapshot():
    result = {}
    for p in Path('/proc').glob('[0-9]*'):
        try:
            if p.stat().st_uid != os.getuid():
                continue
            raw = (p/'stat').read_text()
            fields = raw[raw.rindex(')')+2:].split()
            name = raw[raw.index('(')+1:raw.rindex(')')]
            result[int(p.name)] = (fields[19], int(fields[11])+int(fields[12]),
                                   int(fields[21])*PAGE, name, fields[0], fields[17])
        except (OSError,ValueError,IndexError):
            continue
    return result


def processes(query, limit, stop):
    before = snapshot()
    start = time.monotonic()
    if stop.wait(.12):
        return []
    after = snapshot()
    elapsed = (time.monotonic()-start)*TICKS
    rows = []
    for pid,(birth,ticks,rss,name,state,threads) in after.items():
        if stop.is_set():
            return []
        prev = before.get(pid)
        if not prev or prev[0]!=birth:
            continue
        try:
            path = os.readlink(f'/proc/{pid}/exe')
        except OSError:
            path = ''
        exe = os.path.basename(path)
        if normalize('NFKD',query.casefold()) not in normalize('NFKD',f'{pid} {name} {exe}'.casefold()):
            continue
        rows.append(dict(pid=pid,birth=birth,name=name,exe=exe,path=path,state=state,threads=threads,
                         memory=round(rss/2**20,1),cpu=round(100*(ticks-prev[1])/elapsed,1)))
    rows.sort(key=lambda r:(str(r['pid'])!=query,r['name'].casefold()!=query.casefold(),-r['cpu'],-r['memory']))
    return rows[:limit]
