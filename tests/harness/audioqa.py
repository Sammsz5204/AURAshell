from qrun import base,env
import json,time,subprocess as sp,os
from pathlib import Path
r=env['XDG_RUNTIME_DIR'];assert r.startswith('/tmp/aq-') and r != os.environ['XDG_RUNTIME_DIR']
env['PIPEWIRE_RUNTIME_DIR']=r
env['PULSE_SERVER']='unix:'+r+'/pulse/native'
p=base/'qa-env.json';cfg=json.loads(p.read_text());cfg.update({k:env[k] for k in ['PIPEWIRE_RUNTIME_DIR','PULSE_SERVER']});p.write_text(json.dumps(cfg))
d=Path(env['XDG_CONFIG_HOME'])/'wireplumber/wireplumber.conf.d';d.mkdir(parents=True,exist_ok=True)
(d/'51-private.conf').write_text('wireplumber.profiles = { main = { monitor.alsa = disabled monitor.bluez = disabled monitor.v4l2 = disabled monitor.libcamera = disabled } }\n')
for tool in ['pipewire','wireplumber','pipewire-pulse']:
 with (base/(tool+'.log')).open('w') as log:sp.Popen([tool],env=env,start_new_session=True,stdout=log,stderr=log)
 time.sleep(.35)
def cmd(*args):return sp.check_output(args,env=env,text=True).strip()
assert r in cmd('pactl','info')
print(cmd('pactl','load-module','module-null-sink','sink_name=aura_qa','sink_properties=device.description=Aura-QA'))
time.sleep(.3);print(cmd('pactl','list','short','sinks'));assert 'aura_qa' in cmd('pactl','list','short','sinks')
cmd('pactl','set-default-sink','aura_qa')
cmd('wpctl','set-volume','@DEFAULT_AUDIO_SINK@','0.5')
