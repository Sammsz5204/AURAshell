"""Exercise the shell inside a private, temporary Hyprland desktop."""
from pathlib import Path
import argparse
import os
import shutil
import subprocess as sp
import sys
import tempfile
import time

PROJECT = Path(__file__).resolve().parents[1]


def main():
    if os.geteuid() == 0 or not os.getenv('WAYLAND_DISPLAY'):
        raise SystemExit("Run as a desktop user on Wayland")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, nargs="?", default=PROJECT/'tests/results'/str(time.time_ns()))
    parser.add_argument("--baseline", type=Path, help="Trusted local AURA X checkout for a paired run")
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True,exist_ok=False)
    with tempfile.TemporaryDirectory(prefix='aura-session-') as temporary:
        base = Path(temporary)
        shutil.copytree(PROJECT/'tests/harness',base,dirs_exist_ok=True)
        for directory in ('test-home','qa-config','qa-state','qa-data','qa-cache','library'):
            (base/directory).mkdir()
        (base/'.aura-test-session').touch()
        py = [sys.executable,'-B']
        def host(*cmd):
            sp.run(cmd,check=True,cwd=base,timeout=210)
        def private(*cmd):
            host(*py,'qrun.py',*cmd)
        proc = None
        try:
            host(*py,'nested.py')
            private('hyprctl','output','create','headless','AURA-STAGE')
            time.sleep(.5)
            private('hyprctl','eval','hl.monitor({output="WAYLAND-1",disabled=true})')
            private('dbus-update-activation-environment','WAYLAND_DISPLAY','XDG_RUNTIME_DIR',
                    'XDG_CONFIG_HOME','XDG_CACHE_HOME','XDG_DATA_HOME','XDG_STATE_HOME','HOME',
                    'HYPRLAND_INSTANCE_SIGNATURE','PIPEWIRE_RUNTIME_DIR','PULSE_SERVER')
            host(*py,'audioqa.py')
            private('ffmpeg','-loglevel','error','-f','lavfi','-i','sine=frequency=440:duration=110',
                    '-metadata','title=Frequency','-metadata','artist=Studio','-metadata','album=Field Notes','library/tone.flac')
            proc = sp.Popen([*py,'qrun.py',*py,'startmpd.py'],cwd=base)
            time.sleep(1.5)
            if args.baseline:
                private(*py,'bench.py',args.baseline.resolve(),output/'baseline')
                private(*py,'prep.py')
            private(*py,'bench.py',PROJECT,output)
            private(*py,'prep.py')
            private(*py,'regress.py',PROJECT,output)
        finally:
            if (base/'qa-env.json').is_file():
                host(*py,'cleanup.py')
            if proc:
                proc.wait(timeout=6)
    print('Results',output)


if __name__=='__main__':
    main()
