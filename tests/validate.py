"""Run all non-graphical checks without installing, compiling into source, or writing to HOME."""
from pathlib import Path
import shutil
import subprocess as sp
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
def run(*args):
    sp.run(args, cwd=ROOT, check=True,timeout=90)


with tempfile.TemporaryDirectory() as folder:
    files = [p for p in ROOT.rglob('*') if p.is_file() and not p.is_symlink() and '.git' not in p.parts]
    counts = {}
    for path in files:
        kind = path.suffix
        if kind=='.py':
            compile(path.read_bytes(),str(path),'exec')
        elif kind=='.qml':
            run('/usr/lib/qt6/qmlcachegen','-o',Path(folder)/'check.qmlc',path)
        elif kind=='.sh':
            run('bash','-n',path)
        elif kind=='.lua':
            run('luac','-p',path)
        elif kind=='.java' and shutil.which('javac'):
            run('javac','-d',folder,path)
        else:
            continue
        counts[kind] = counts.get(kind,0)+1
    print("Syntax checked",counts,flush=True)
    for test in ['tests/test_games.py','tests/test_foundation.py','tests/test_launcher.py','tests/test_monitor.py','quickshell/apps/files/backend/test_operations.py']:
        run(sys.executable,'-B',test)
if shutil.which("node"):
    run("node","tests/test_composition.js")
    run("node","tests/test_gestures.js")
