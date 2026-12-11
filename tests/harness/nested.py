from pathlib import Path
if not Path(__file__).resolve().with_name('.aura-test-session').is_file():
 raise SystemExit("Use tests/session.py in a temporary directory")

import os,subprocess as sp,tempfile,time,json
d=Path(__file__).resolve().parent
os.umask(0o077)
r=Path(tempfile.mkdtemp(prefix='aq-',dir='/tmp'))
env={**os.environ,'HOME':str(d/'test-home'),'XDG_RUNTIME_DIR':str(r),'XDG_CONFIG_HOME':str(d/'qa-config'),'XDG_STATE_HOME':str(d/'qa-state'),'XDG_CACHE_HOME':str(d/'qa-cache'),'XDG_DATA_HOME':str(d/'qa-data'),'WAYLAND_DISPLAY':str(Path(os.environ['XDG_RUNTIME_DIR'])/os.environ['WAYLAND_DISPLAY']),'QT_QPA_PLATFORM':'wayland','AQ_NO_KMS_REQUIREMENT':'1','NO_AT_BRIDGE':'1','HYPRLAND_NO_SD_NOTIFY':'1','HYPRLAND_NO_SD_VARS':'1','PIPEWIRE_RUNTIME_DIR':str(r),'PULSE_SERVER':'unix:'+str(r)+'/pulse/native','MPD_HOST':str(r/'mpd'),'LANG':'C.UTF-8'}
for k in ['HYPRLAND_INSTANCE_SIGNATURE','DISPLAY','XDG_ACTIVATION_TOKEN','DESKTOP_STARTUP_ID','WAYLAND_SOCKET']:env.pop(k,None)
def proc(args,l,env):return sp.Popen(args,env=env,stdout=(d/l).open('w'),stderr=sp.STDOUT,start_new_session=True)
env['DBUS_SESSION_BUS_ADDRESS']='unix:path='+str(r/'bus')
bus=proc(['dbus-daemon','--session','--nofork','--address=unix:path='+str(r/'bus')],'qa-bus.log',env)
conf=d/'qa.lua'
conf.write_text('hl.monitor({output="", mode="1920x1080@100", position="auto", scale=1})\nhl.config({misc={disable_hyprland_logo=true,disable_splash_rendering=true,disable_autoreload=true},ecosystem={no_update_news=true,no_donation_nag=true},xwayland={enabled=false}})\n')
(d/'qa-env.json').write_text(json.dumps({k:env[k] for k in ('XDG_RUNTIME_DIR','XDG_CONFIG_HOME','DBUS_SESSION_BUS_ADDRESS')}))
comp=proc(['Hyprland','--config',str(conf)],'qa-hypr.log',env)
(d/'qa-pids.json').write_text(json.dumps([bus.pid,comp.pid]))
for i in range(60):
 if any(x.is_socket() for x in r.glob('wayland-*')) and list((r/'hypr').glob('*/.socket.sock')):break
 if comp.poll() is not None:raise SystemExit((d/'qa-hypr.log').read_text()[-2800:])
 time.sleep(.1)
env['WAYLAND_DISPLAY']=next(x.name for x in r.glob('wayland-*') if x.is_socket())
env['HYPRLAND_INSTANCE_SIGNATURE']=next((r/'hypr').glob('*/.socket.sock')).parent.name
keep=['HOME','XDG_RUNTIME_DIR','XDG_CONFIG_HOME','XDG_STATE_HOME','XDG_CACHE_HOME','XDG_DATA_HOME','DBUS_SESSION_BUS_ADDRESS','HYPRLAND_INSTANCE_SIGNATURE','WAYLAND_DISPLAY','QT_QPA_PLATFORM','PIPEWIRE_RUNTIME_DIR','PULSE_SERVER','MPD_HOST','LANG','NO_AT_BRIDGE']
(d/'qa-env.json').write_text(json.dumps({k:env[k] for k in keep}))
print('Compositor PID',comp.pid,sp.check_output(['hyprctl','-j','monitors'],env=env,text=True)[:330])
