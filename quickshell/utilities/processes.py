"""Same-UID process discovery shared by Monitor and the launcher."""
import os
from pathlib import Path
import time
from unicodedata import normalize

TICKS = os.sysconf("SC_CLK_TCK")
PAGE = os.sysconf("SC_PAGE_SIZE")
UID = os.getuid()
PROC = Path('/proc')


def read(pid):
    folder = f'{PROC}/{pid}'
    if os.stat(folder).st_uid != UID:
        raise PermissionError("Processo de outro usuário")
    with open(folder + '/stat',errors='replace') as stat:
        raw = stat.read()
    fields = raw[raw.rindex(')')+2:].split()
    return dict(pid=pid, birth=fields[19], name=raw[raw.index('(')+1:raw.rindex(')')],
                state=fields[0], parent=int(fields[1]), nice=int(fields[16]), threads=int(fields[17]),
                ticks=int(fields[11])+int(fields[12]), memory=round(int(fields[21])*PAGE/2**20, 2))


def executable(pid):
    try:
        return os.readlink(f'{PROC}/{pid}/exe')
    except OSError:
        return ''


def snapshot():
    result = {}
    for name in os.listdir(PROC):
        if name.isdecimal():
            try:
                pid = int(name)
                result[pid] = read(pid)
            except (OSError, ValueError, IndexError):
                continue
    return result


class Table:
    def __init__(self):
        self.previous = {}
        self.stamp = None
        self.rows = []

    def sample(self):
        now = time.monotonic()
        current = snapshot()
        dt = now-self.stamp if self.stamp else 0
        for pid, row in current.items():
            prev = self.previous.get(pid)
            same = prev and row['birth'] == prev['birth']
            row['cpu'] = (round(max(0,row['ticks']-prev['ticks']) * 100 / (dt*TICKS),1)
                          if same and dt>0 else None)
            path = executable(pid)
            row.update(key=f"{pid}:{row['birth']}", path=path, exe=os.path.basename(path))
        self.stamp, self.previous = now, current
        self.rows = list(current.values())
        return self.rows

    def find(self, query, limit):
        def fold(text):
            return text.casefold() if text.isascii() else ''.join(
                c for c in normalize('NFKD',text.casefold()) if not 768 <= ord(c) <= 879)
        q = fold(query.strip())
        order = 'memory' if q in ('ram','memory','memoria','mem') else 'cpu'
        ranked = q in ('cpu','ram','memory','memoria','mem')
        rows = [r for r in self.rows if ranked or q in fold(f"{r['pid']} {r['name']} {r['exe']}")]
        rows.sort(key=lambda r:(str(r['pid'])!=q,fold(r['name'])!=q,-(r[order] or 0),-r['memory'],r['pid']))
        return rows[:limit]


def processes(query, limit, stop):
    """One-shot API for non-shell consumers and the XI compatibility tests."""
    table = Table()
    table.sample()
    if stop.wait(.12):
        return []
    table.sample()
    return table.find(query, limit)


def details(pid, birth):
    import pwd
    row = read(pid)
    if row['birth'] != birth:
        raise ProcessLookupError('O processo foi encerrado')
    path = PROC / str(pid)

    def text(name):
        try:
            with (path/name).open(errors='replace') as f:
                return f.read(8192).strip()
        except OSError:
            return ''

    def number(source, key):
        for line in source.splitlines():
            if line.startswith(key+':'):
                return int(line.split()[1])

    mem = text('smaps_rollup')
    io = text('io')
    shared = [number(mem,k) for k in ('Shared_Clean','Shared_Dirty')]
    try:
        handles = len(os.listdir(path/'fd'))
    except OSError:
        handles = None
    try:
        user = pwd.getpwuid(UID).pw_name
    except KeyError:
        user = str(UID)
    try:
        threads = [f"{tid}  {text('task/'+tid+'/comm')}" for tid in os.listdir(path/'task')[:48]]
    except OSError:
        threads = []
    out = dict(key=f'{pid}:{birth}',user=user, cmd=text('cmdline').replace(chr(0),' ').strip(),
               cgroup=text('cgroup'), pss=number(mem,'Pss'), fds=handles, threads=threads,
               shared=sum(shared) if None not in shared else None,
               read=number(io,'read_bytes'), write=number(io,'write_bytes'), limits=text('limits'),
               runtime=max(0,int(time.clock_gettime(time.CLOCK_BOOTTIME)-int(birth)/TICKS)))
    if read(pid)['birth'] != birth:
        raise ProcessLookupError('Identidade alterada')
    return out
