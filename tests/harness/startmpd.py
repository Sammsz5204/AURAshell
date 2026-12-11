from pathlib import Path
import os,subprocess as sp,time
p=Path(__file__).resolve().parent
r=Path(os.environ['XDG_RUNTIME_DIR']);assert str(r).startswith('/tmp/aq-') and os.environ['MPD_HOST']==str(r/'mpd')
config=Path(os.environ['XDG_CONFIG_HOME'])/'mpd/mpd.conf'
config.parent.mkdir(exist_ok=True)
import sys
library=p/('empty' if 'empty' in sys.argv else 'library');library.mkdir(exist_ok=True)
config.write_text(f'''music_directory "{library}"
db_file "{r}/music-db-{library.name}"
bind_to_address "{r}/mpd"
audio_output {{
 type "pipewire"
 name "Aura QA"
 mixer_type "software"
}}
''')
with (p/'mpd.log').open('w') as log:
 proc=sp.Popen(['mpd','--no-daemon','--stderr',str(config)],start_new_session=True,stdout=log,stderr=log)
(p/'mpd.pid').write_text(str(proc.pid))
for _ in range(50):
 if sp.run(['mpc','status'],capture_output=True).returncode==0:break
 time.sleep(.1)
sp.run(['mpc','update','--wait'],check=True)
sp.run(['mpc','stats'])
proc.wait()
