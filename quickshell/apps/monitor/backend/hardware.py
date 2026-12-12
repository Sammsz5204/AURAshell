"""Linux telemetry. Rates use monotonic elapsed time, never the requested period."""
import os
from pathlib import Path
import re
import time

SYS = Path('/sys')
PROC = Path('/proc')
MIB = 2**20


def text(p):
    try:
        return p.read_text(errors='replace').strip()
    except OSError:
        return ''


def number(p, scale=1):
    try:
        return round(int(text(p))/scale,3)
    except ValueError:
        return None


def percent(used,total):
    return round(100*used/total,2) if total and used is not None else None


def cpu_sample(previous, detailed):
    now, values = {}, []
    with open('/proc/stat') as stream:
        for line in stream:
            if not line.startswith('cpu'):
                break
            name,*ticks=line.split()
            t=list(map(int,ticks[:8]))
            total, idle=sum(t), t[3]+t[4]
            now[name]=(total,idle)
            last, free=previous.get(name,(total,idle))
            values.append(percent(total-last-(idle-free),total-last))
            if not detailed:
                break
    return now,values


def memory_sample(detailed):
    mem = {}
    with open('/proc/meminfo') as stream:
        for line in stream:
            key, value = line.split(':',1)
            mem[key] = int(value.split()[0])
            if not detailed and key=='MemAvailable':
                break
    free, total = mem.get('MemAvailable'), mem.get('MemTotal')
    result={'memory':percent(total-free,total) if free is not None and total else None}
    if detailed:
        for dest, key in [('ramTotal','MemTotal'),('ramFree','MemAvailable'),('cached','Cached'),
                          ('buffers','Buffers'),('swapTotal','SwapTotal'),('swapFree','SwapFree')]:
            result[dest]=mem[key]/1024 if key in mem else None
        result['ramUsed']=(total-free)/1024 if free is not None and total else None
        result['swap']=percent(mem.get('SwapTotal',0)-mem.get('SwapFree',0),mem.get('SwapTotal'))
        pressure=re.search(r'some avg10=([\d.]+)',text(PROC/'pressure/memory'))
        result['pressure']=float(pressure[1]) if pressure else None
        zram=[]
        for p in (SYS/'block').glob('zram*'):
            fields=text(p/'mm_stat').split()
            if len(fields)>=3:
                zram.append(dict(name=p.name,raw=int(fields[0])/MIB,stored=int(fields[1])/MIB,used=int(fields[2])/MIB))
        result['zram']=zram
    return result


def space(path):
    try:
        s=os.statvfs(path)
    except OSError:
        return {}
    used=s.f_blocks-s.f_bfree
    return dict(total=s.f_blocks*s.f_frsize/MIB,used=used*s.f_frsize/MIB,
                free=s.f_bavail*s.f_frsize/MIB,percent=percent(used,used+s.f_bavail))


def volumes():
    rows=[]
    seen=set()
    for mount in text(PROC/'self/mounts').splitlines():
        device,p,kind,*_=mount.split()
        if p!='/' and (not device.startswith('/dev/') or kind in ('tmpfs','devtmpfs','autofs')):
            continue
        if device in seen:
            continue
        seen.add(device)
        p=re.sub(r'\\([0-7]{3})',lambda m:chr(int(m[1],8)),p)
        rows.append(dict(path=p,name=device,type=kind,**space(p)))
    return rows


def find_gpu():
    cards=[c/'device' for c in (SYS/'class/drm').glob('card*') if c.name[4:].isdigit() and (c/'device/vendor').exists()]
    return next((c for c in cards if text(c/'vendor')=='0x1002'),cards[0] if cards else None)


def gpu_name(gpu):
    if not gpu:
        return None
    code=text(gpu/'device')[2:].upper()
    vendor=text(gpu/'vendor')[2:].upper()
    rev=text(gpu/'revision')[2:].upper()
    if vendor=='1002':
        for line in text(Path('/usr/share/libdrm/amdgpu.ids')).splitlines():
            row=[v.strip() for v in line.split(',',2)]
            if len(row)==3 and row[:2]==[code,rev]:
                return row[2]
    return text(gpu/'product_name') or f"{(gpu/'driver').resolve().name} · {vendor}:{code}"


def static_info(gpu):
    info=text(PROC/'cpuinfo')
    physical=set()
    for part in info.split('\n\n'):
        fields=dict(line.split(':',1) for line in part.splitlines() if ':' in line)
        fields={k.strip():v.strip() for k,v in fields.items()}
        if 'core id' in fields:
            physical.add((fields.get('physical id'),fields['core id']))
    model=next((s.split(':',1)[1].strip() for s in info.splitlines() if s.startswith('model name')),None)
    dist=next((s.split('=',1)[1].strip('"') for s in text(Path('/etc/os-release')).splitlines() if s.startswith('PRETTY_NAME=')),None)
    return dict(cpu=model,cores=len(physical) or None,logical=os.cpu_count(),gpu=gpu_name(gpu),
                distro=dist,kernel=os.uname().release,session=os.getenv('XDG_SESSION_TYPE'),
                desktop=os.getenv('XDG_CURRENT_DESKTOP'),version=text(Path(__file__).resolve().parents[4]/'VERSION'))


def sensors():
    rows=[]
    units={'temp':('°C',1000),'fan':('rpm',1),'power':('W',1e6),'freq':('MHz',1e6),'in':('V',1000)}
    for p in sorted((SYS/'class/hwmon').glob('hwmon*')):
        chip=text(p/'name') or p.name
        for f in sorted(p.glob('*')):
            m=re.fullmatch('(temp|fan|freq|power|in)([0-9]+)_(input|average)',f.name)
            if not m:continue
            label=text(p/(f.name.split('_')[0]+'_label')) or f.name.split('_')[0]
            unit, scale=units[m[1]]
            rows.append((f,scale,dict(key=f'{chip}/{p.name}/{f.name}',label=label,chip=chip,unit=unit)))
    if not any(r['unit']=='°C' for _,_,r in rows):
        for p in (SYS/'class/thermal').glob('thermal_zone*'):
            rows.append((p/'temp',1000,dict(key=p.name,label=text(p/'type'),chip=p.name,unit='°C')))
    return rows


def ipv4(name):
    import fcntl
    import socket
    try:
        with socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as s:
            data=fcntl.ioctl(s,0x8915,name.encode()[:15].ljust(40,b'\0'))
            return socket.inet_ntoa(data[20:24])
    except OSError:
        return None


class Hardware:
    def __init__(self):
        self.static=None
        self.cpu={}
        self.last={}
        self.gpu=None
        self.sensor=None
        self.discovery=0
        self.basic_disk={}
        self.mounts=[]
        self.mount_stamp=0

    def change(self,key,values,t):
        old=self.last.get(key)
        self.last[key]=(t,values)
        if not old or t<=old[0] or min(x-y for x,y in zip(values,old[1]))<0:
            return None, None
        return [x-y for x,y in zip(values,old[1])],t-old[0]

    def traffic(self,t):
        rows=[]
        for line in text(PROC/'net/dev').splitlines()[2:]:
            name,values=line.split(':',1)
            name=name.strip()
            if name=='lo':continue
            fields=values.split()
            counts=[int(fields[0]),int(fields[8])]
            delta,dt=self.change('net:'+name,counts,t)
            rows.append(dict(name=name,state=text(SYS/'class/net'/name/'operstate'),address=ipv4(name),
                             received=counts[0]/MIB,sent=counts[1]/MIB,
                             rx=delta[0]/dt/MIB if dt else None, tx=delta[1]/dt/MIB if dt else None))
        return dict(interfaces=rows,**totals(rows,'rx','tx'))

    def disks(self,t):
        rows=[]
        for line in text(PROC/'diskstats').splitlines():
            _,_,name,*v=line.split()
            if not (SYS/'block'/name).is_dir() or name.startswith(('loop','dm-','zram','ram','md','sr')):continue
            delta,dt=self.change('disk:'+name,[int(v[i]) for i in [2,6,9,3,7,0,4]],t)
            rows.append(dict(name=name,model=text(SYS/'block'/name/'device/model'),
                             read=delta[0]/2048/dt if dt else None,write=delta[1]/2048/dt if dt else None,
                             busy=min(100,delta[2]/dt/10) if dt else None,
                             latency=(delta[3]+delta[4])/(delta[5]+delta[6]) if dt and delta[5]+delta[6] else None))
        if t>=self.mount_stamp:
            self.mounts=volumes()
            self.mount_stamp=t+10
        return dict(drives=rows,volumes=self.mounts,**totals(rows,'read','write'))

    def graphics(self,read):
        result=dict.fromkeys(('gpu','gtemp','gclock','power','vram','gtt','vramUsed','vramTotal','gttUsed','gttTotal','memBusy'))
        if self.gpu:
            root=self.gpu
            for field,filename in [('gpu','gpu_busy_percent'),('memBusy','mem_busy_percent')]:
                result[field]=number(root/filename)
            for name in ('vram','gtt'):
                for kind in ('total','used'):
                    result[name+kind.title()]=number(root/f'mem_info_{name}_{kind}',MIB)
                result[name]=percent(result[name+'Used'],result[name+'Total'])
            hw=next((root/'hwmon').glob('hwmon*'),None)
            if hw:
                for key,f,scale in [('gtemp','temp1_input',1000),('gclock','freq1_input',1e6),('power','power1_average',1e6)]:
                    result[key]=read(hw/f,scale)
                if result['power'] is None:result['power']=read(hw/'power1_input',1e6)
        return result

    def collect(self,groups,temperature_sensor):
        now=time.monotonic()
        if now>=self.discovery:
            self.sensor=temperature_sensor()
            self.basic_disk=space('/')
            gpu=find_gpu()
            if self.gpu!=gpu:self.static=None
            self.gpu=gpu
            self.discovery=now+30
            self.channels=None
        cache={}
        def read(path,scale):
            real=path.resolve() if 'sensors' in groups else path
            if real not in cache:cache[real]=number(path,scale)
            return cache[real]
        out={}
        if 'basic' in groups:
            self.cpu,cores=cpu_sample(self.cpu,'cores' in groups)
            out.update(memory_sample('ram' in groups))
            if 'cores' in groups:
                out['cores']=cores[1:]
                out['clocks']=[number(SYS/f'devices/system/cpu/cpu{i}/cpufreq/scaling_cur_freq',1000) for i in range(len(cores)-1)]
                out['load']=list(os.getloadavg())
            out.update(cpu=cores[0],temp=read(self.sensor,1000) if self.sensor else None,
                       uptime=int(time.clock_gettime(time.CLOCK_BOOTTIME)//60),
                       disk=self.basic_disk.get('percent'),diskFree=self.basic_disk.get('free'))
        if 'gpu' in groups:out.update(self.graphics(read))
        if 'storage' in groups:out.update(self.disks(now))
        if 'net' in groups:out.update(self.traffic(now))
        if 'system' in groups:
            if self.static is None:self.static=static_info(self.gpu)
            out['system']=self.static
        if 'sensors' in groups:
            if self.channels is None:self.channels=sensors()
            out['sensors']=[dict(meta,value=read(path,scale)) for path,scale,meta in self.channels[:128]]
        return out


def totals(rows,*keys):
    return {k:sum(r[k] for r in rows) if rows and all(r[k] is not None for r in rows) else None for k in keys}
