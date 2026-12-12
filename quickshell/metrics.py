"""One sampler shared by all monitor bars. All values are read from the kernel."""
import json
import os
import time
from pathlib import Path

HWMON = Path("/sys/class/hwmon")


def temperature_sensor():
    for device in sorted(HWMON.glob("hwmon*")):
        try:
            name = (device / "name").read_text().strip()
        except OSError:
            continue  # Hotplug and sensors without names must not stop the bar.
        if name in {"k10temp", "coretemp", "zenpower"}:
            sensors = sorted(device.glob("temp*_input"))
            if sensors:
                return sensors[0]
    return None


import select
import sys
from apps.monitor.backend.hardware import Hardware

BASE={'basic':2000}
RATES={'basic','cores','ram','gpu','storage','net','sensors','processes','aura','system'}


def send(**packet):
    print(json.dumps(packet,separators=(',',':'),allow_nan=False),flush=True)


def shell_resources(rows):
    family={os.getppid()}
    # Include direct shell helpers, never arbitrary external applications.
    for row in rows:
        if row['parent'] in family and (row['pid']==os.getpid() or row['name'] in ('cava','qs') or
                row['name'].startswith('clipboard-') or
                (row['name'].startswith('python') and is_helper(row['pid']))):
            family.add(row['pid'])
    used=[r for r in rows if r['pid'] in family]
    return dict(auraCpu=sum(r['cpu'] for r in used) if used and all(r['cpu'] is not None for r in used) else None,
                auraRam=sum(r['memory'] for r in used) if used else None,auraCount=len(used))


def is_helper(pid):
    try:
        return b'/quickshell/' in Path(f'/proc/{pid}/cmdline').read_bytes()
    except OSError:
        return False


class Sampler:
    def __init__(self):
        self.hardware=Hardware()
        self.rates=BASE
        self.due={'basic':0}
        self.table=self.query=self.records=None
        self.latest={}
        self.target=''
        self.detail_at=0

    def request(self,r):
        op=r['op']
        if op=='subscribe':
            # Slow only the fallback. Explicit HUD, recording, and alert leases win.
            rates={'basic':8000} if r.get('economy') else BASE.copy()
            for key,ms in r.get('rates',{}).items():
                if key in RATES:
                    rates[key]=min(rates.get(key,60000),max(500,min(int(ms),60000)))
            self.due={k:self.due.get(k,0) if self.rates.get(k)==v else 0 for k,v in rates.items()}
            self.rates=rates
            if 'storage' not in rates:self.hardware.mount_stamp=0
            for k in list(self.hardware.last):
                if ('net' if k.startswith('net:') else 'storage') not in rates:
                    del self.hardware.last[k]
            self.target=r.get('target','') if 'processes' in rates else ''
            self.detail_at=0
            if self.target:self.due['processes']=0
            if not self.query and not {'processes','aura'} & rates.keys():self.table=None
        elif op=='find':
            self.query=r
            self.find_at=time.monotonic()
        elif op=='cancel':
            if self.query and self.query['token']==r['token']:self.query=None
            if not {'processes','aura'} & self.rates.keys():self.table=None
        elif op=='action':
            from apps.monitor.backend.control import perform
            perform(r)
            send(message='Solicitação enviada')
            if 'processes' in self.rates:self.due['processes']=0
        elif op in ('saveLayout','importLayout'):
            from apps.monitor.backend.records import layout
            result=layout(r)
            if op=='importLayout':send(imported=result)
            else:send(message=result)
        elif op in ('start','stop','export','sessions'):
            from apps.monitor.backend.records import Records
            if self.records is None:self.records=Records()
            if op=='start':
                self.records.start(r['keys'],r['interval'])
                self.latest.clear()
                # The recording lease is delivered with the acknowledgement.
                self.records.next+=self.records.interval
                self.due=dict.fromkeys(self.rates,0)
            if op=='stop':self.records.finish()
            if op=='export':send(message=self.records.export(int(r['index']),r['kind']))
            send(recording=bool(self.records.current),sessions=self.records.summary())

    def tick(self):
        now=time.monotonic()
        due={k for k,v in self.due.items() if v<=now+.015}
        for key in due:self.due[key]=now+self.rates[key]/1000
        # One coherent /proc/stat and meminfo sample at the fastest consumer's pace.
        if due & {'basic','cores','ram'}:
            combined=self.rates.keys() & {'basic','cores','ram'}
            due.update(combined)
            next_basic=now+min(self.rates[k] for k in combined)/1000
            for k in combined:self.due[k]=next_basic
        query=self.query and now>=self.find_at
        if not due and not query:return
        start=time.process_time()
        sample=self.hardware.collect(due,temperature_sensor)
        if query or due & {'processes','aura'}:
            from utilities.processes import Table,details
            if self.table is None:self.table=Table()
            if self.table.stamp is None or now-self.table.stamp>(.35 if query else .08):
                self.table.sample()
            if query:
                if not any(row['cpu'] is not None for row in self.table.rows) and not self.query.get('retry'):
                    self.query['retry']=True
                    self.find_at=now+.12
                else:
                    if self.query.get('retry') and not any(row['cpu'] is not None for row in self.table.rows):
                        self.table.sample()
                    send(token=self.query['token'],matches=self.table.find(self.query['query'],self.query['limit']))
                    self.query=None
            if 'aura' in due:sample.update(shell_resources(self.table.rows))
            if 'processes' in due:
                sample['processes']=self.table.rows
                if self.target and now>=self.detail_at:
                    self.detail_at=now+2
                    pid,birth=self.target.split(':',1)
                    try:sample['detail']=details(int(pid),birth)
                    except (OSError,ValueError,IndexError):sample['detail']=None
            if not self.query and not {'processes','aura'} & self.rates.keys():self.table=None
        if sample:
            if self.records and self.records.current:
                self.latest.update({k:sample[k] for k in self.records.current['keys'] if k in sample})
                self.records.tick(self.latest)
                sample['recordCount']=len(self.records.current['rows'])
            send(sample=sample,cost=round((time.process_time()-start)*1000,3))

    def delay(self):
        deadlines=list(self.due.values())
        if self.query:deadlines.append(self.find_at)
        return max(0,min(deadlines)-time.monotonic())


def main():
    os.umask(0o077)
    sampler=Sampler()
    buf=b''
    while True:
        try:
            sampler.tick()
        except (OSError,ValueError,IndexError) as e:
            send(message=str(e))
        if select.select([0],[],[],sampler.delay())[0]:
            data=os.read(0,65536)
            if not data:return
            buf+=data
            while b'\n' in buf:
                line,buf=buf.split(b'\n',1)
                try:sampler.request(json.loads(line))
                except (OSError,ValueError,KeyError,IndexError,TypeError,RecursionError) as e:
                    send(message=str(e))


if __name__=='__main__':
    main()
