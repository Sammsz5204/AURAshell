"""Bounded sessions, kept in memory until explicit local export."""
from collections import deque
from pathlib import Path
import time

KEYS={'cpu','memory','ramFree','temp','gpu','gtemp','gclock','vram','gtt','swap','pressure',
      'read','write','rx','tx','disk','auraCpu','auraRam','power','memBusy'}
FOLDER=Path.home()/'Documents'/'Aura Monitor'


def write_file(name,write):
    FOLDER.mkdir(parents=True,exist_ok=True)
    for n in range(100):
        path=FOLDER/(str(n)+'-'+name if n else name)
        try:
            with path.open('x',encoding='utf8',newline='') as f:
                write(f)
            return str(path)
        except FileExistsError:
            continue
    raise ValueError('Muitos arquivos com esse nome')


class Records:
    def __init__(self):
        self.sessions=deque(maxlen=2)
        self.current=None

    def start(self,keys,interval):
        keys=list(dict.fromkeys(k for k in keys if k in KEYS))
        if not keys or self.current:raise ValueError('Selecione métricas para registrar')
        self.interval=max(.5,min(10,interval/1000))
        self.start_time=self.next=time.monotonic()
        self.current=dict(keys=keys,started=time.strftime('%Y-%m-%d %H-%M-%S'),rows=deque(maxlen=3600))

    def tick(self,latest):
        now=time.monotonic()
        if self.current and now>=self.next-.025:
            self.current['rows'].append([round(now-self.start_time,3)]+[latest.get(k) for k in self.current['keys']])
            self.next=now+self.interval

    def finish(self):
        if not self.current:return
        from statistics import median
        stats={}
        for i,key in enumerate(self.current['keys'],1):
            data=[r[i] for r in self.current['rows'] if r[i] is not None]
            if data:stats[key]=[min(data),max(data),median(data),sum(data)/len(data)]
        self.current.update(stats=stats)
        self.sessions.appendleft(self.current)
        self.current=None

    def summary(self):
        return [dict(name=s['started'],stats=s['stats'],count=len(s['rows'])) for s in self.sessions]

    def export(self,index,kind):
        import csv,json
        s=self.sessions[index]
        labels=['seconds']+s['keys']
        def dump(f):
            if kind=='csv':
                writer=csv.writer(f)
                writer.writerow(labels)
                writer.writerows(s['rows'])
            else:
                json.dump(dict(columns=labels,rows=list(s['rows'])),f)
        return write_file(s['started']+('.csv' if kind=='csv' else '.json'),dump)


def layout(request):
    import json
    if request['op']=='saveLayout':
        return write_file('layout.json',lambda f:json.dump(request['layout'],f,ensure_ascii=False,indent=2))
    name=request.get('name','layout.json')
    if Path(name).name!=name or not name.endswith('.json'):
        raise ValueError('Informe somente o nome do arquivo JSON')
    path=FOLDER/name
    if not path.is_file() or path.is_symlink() or path.stat().st_size>65536:
        raise ValueError('Arquivo ausente ou inválido em ~/Documents/Aura Monitor')
    with path.open() as f:
        return json.loads(f.read(65537),parse_constant=lambda v:None)
