from pathlib import Path
import os,sys,json,time,signal,subprocess as sp
from qrun import base,env
r=env['XDG_RUNTIME_DIR'];assert r.startswith('/tmp/aq-') and r!=os.environ['XDG_RUNTIME_DIR']
fixture=Path(env['XDG_CONFIG_HOME'])/'quickshell'
sp.run(['qs','kill','-p',str(fixture)],env=env,capture_output=True)
# Only processes with the private runtime directory, including its portals and disposable clients.
def owned():
 pids=[]
 for f in Path('/proc').glob('[0-9]*/environ'):
  try:
   if ('XDG_RUNTIME_DIR='+r).encode() in f.read_bytes().split(b'\0'):
    pid=int(f.parent.name)
    if pid!=os.getpid():pids.append(pid)
  except OSError:pass
 return pids
pidfile=base/'qa-pids.json';compositor=json.loads(pidfile.read_text())[1] if pidfile.is_file() else None
before=owned();print('QA processes before cleanup',len(before))
for pid in sorted(before,key=lambda p:p==compositor):
 try:os.kill(pid,signal.SIGTERM)
 except ProcessLookupError:pass
time.sleep(.6)
remaining=owned()
for pid in remaining:
 try:os.kill(pid,signal.SIGKILL)
 except ProcessLookupError:pass
time.sleep(.2);print('Remaining private-session processes',owned())

if not owned() and Path(r).parent==Path('/tmp') and Path(r).resolve()==Path(r) and Path(r).owner()==base.owner():
 import shutil
 shutil.rmtree(r)
