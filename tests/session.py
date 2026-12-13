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
    parser.add_argument("--reverse-order",action="store_true",help="Start with the new checkout in the four-launch surface test")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--gestures",choices=["baseline","validate","measure","motion","latency"],help="Isolated gesture tests")
    mode.add_argument("--startup",action="store_true",help="Measure startup and test reveal in isolation")
    mode.add_argument("--regress",action="store_true",help="Run functional checks without performance workloads")
    mode.add_argument("--playback",choices=["matrix","inspect","input","visual","stress","render","costs","focus","enter"],help="Private launcher/media benchmarks")
    mode.add_argument("--launcher",action="store_true",help="Run just the launcher comparison and smoke tests")
    mode.add_argument("--monitor",action="store_true",help="Measure Monitor and exercise Studio and launcher in isolation")
    mode.add_argument("--composition",action="store_true")
    mode.add_argument("--cohesion",action="store_true")
    mode.add_argument("--fluidity",action="store_true")
    mode.add_argument("--gaming",action="store_true")
    mode.add_argument("--surfaces",action="store_true",help="Compare idle layer costs using --baseline and the current checkout")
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
            sp.run(cmd,check=True,cwd=base,timeout=310 if args.monitor or args.gestures else 210)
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
            if args.playback:
                shutil.copyfile(PROJECT/"tests/harness/fixture.jpg",base/"library/cover.jpg")
            if args.launcher:
                for n in range(1,4):
                    private('ffmpeg','-loglevel','error','-i','library/tone.flac','-c','copy',
                            '-metadata',f'title=Aurora {n}','-metadata','artist=AURA Studio',
                            '-metadata','album=Céu Azul','-metadata','genre=Ambient',f'library/tone{n}.flac')
                (base/'library/tone.flac').unlink()
                shutil.copyfile(PROJECT/'tests/harness/fixture.jpg',base/'library/cover.jpg')
            proc = sp.Popen([*py,'qrun.py',*py,'startmpd.py'],cwd=base)
            time.sleep(1.5)
            if args.gestures:
                private(*py,"gestures.py",(args.baseline or PROJECT).resolve(),output,args.gestures)
                return
            if args.startup:
                private(*py,"startup.py",PROJECT,output,*([args.baseline.resolve()] if args.baseline else []))
                return
            if args.playback:
                private(*py, "playback.py", (args.baseline or PROJECT).resolve(), output, args.playback)
                return
            if args.launcher:
                if args.baseline:
                    private(*py,'launchbench.py',args.baseline.resolve(),output/'baseline')
                    private(*py,'prep.py')
                private(*py,'launchbench.py',PROJECT,output)
                print('Results',output)
                return
            if args.surfaces:
                if not args.baseline:raise ValueError("Pass a trusted --baseline checkout")
                private(*py,"surfaces.py",args.baseline.resolve(),PROJECT,output,'BAAB' if args.reverse_order else 'ABBA')
                return
            if args.gaming:
                private(*py,"gaming.py",PROJECT,output)
                return
            if args.fluidity:
                private(*py,"fluidity.py",PROJECT,output)
                return
            if args.cohesion:
                private(*py,"cohesion.py",PROJECT,output)
                return
            if args.composition:
                private(*py,"composition.py",PROJECT,output)
                return
            if args.monitor:
                private(*py,"monitor.py",PROJECT,output)
                print("Results",output)
                return
            if args.regress:
                private(*py,'regress.py',PROJECT,output)
                print('Results',output)
                return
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
