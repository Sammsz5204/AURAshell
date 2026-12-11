"""AURAshell installation and reversible XDG link migration. Never manages packages."""
import argparse
import fcntl
import json
import os
import re
from pathlib import Path
import shutil
import subprocess as sp
import sys
import tempfile

REMOTE = "https://github.com/Sammsz5204/AURAshell.git"
NAMES = ("btop","kitty","nvim","nwg-look","scripts","swaync","quickshell","hypr")
REQUIRED = ("git","qs","hyprctl","python3","ip","lua","lua5.1","magick","kitty","wayland-scanner","cc")
OPTIONAL = ("mpd","mpc","cava","grim","slurp","hyprpicker","pdftoppm","ffprobe",
            "ffplay","ffmpeg","notify-send","xdg-open","hyprpaper","gtk-launch")
MARKERS = ("VERSION","quickshell/shell.qml","quickshell/core/Files.qml","hypr/hyprland.lua")


def xdg(name, default):
    path = Path(os.environ.get("XDG_"+name+"_HOME") or Path.home()/default)
    if not path.is_absolute():
        raise ValueError("XDG directories must be absolute")
    return path


def validate(root):
    if not all((root/p).is_file() for p in MARKERS):
        raise ValueError(f"Incomplete AURAshell source at {root}")
    for name in NAMES:
        p = root/name
        if not p.is_dir() or p.is_symlink():
            raise ValueError(f"Invalid source directory {p}")


def checkout(explicit=None, clone=False):
    root = Path(explicit).expanduser().resolve() if explicit else Path(__file__).resolve().parents[1]
    if clone or not (root/'quickshell/shell.qml').exists() and not explicit:
        root = Path.home()/'AURAshell'
        if not os.path.lexists(root):
            if not clone:
                raise ValueError(f"Clone {REMOTE} into {root} or pass --clone")
            if any((p/'.git').exists() for p in root.parents):
                raise ValueError("Refusing a nested checkout")
            sp.run(['git','clone','--',REMOTE,str(root)],check=True)
        elif root.is_symlink():
            raise ValueError("Refusing a symbolic checkout destination")
    validate(root)
    return root


def doctor():
    missing = [cmd for cmd in REQUIRED if not shutil.which(cmd)]
    optional = [cmd for cmd in OPTIONAL if not shutil.which(cmd)]
    gi = sp.run([sys.executable, '-c', 'import gi;gi.require_version("GdkPixbuf","2.0");from gi.repository import Gio, GioUnix, GdkPixbuf'],
                capture_output=True)
    if sp.run(["lua5.1","-e","require('lgi')"],capture_output=True).returncode:
        missing.append("lua51-lgi")
    if not Path("/usr/share/qt6/wayland/protocols/wlr-data-control/wlr-data-control-unstable-v1.xml").is_file():
        missing.append("wlr-data-control protocol XML")
    if gi.returncode:
        missing.append("python-gobject / gdk-pixbuf2 / GioUnix")
    if not (Path('/usr/lib/qt6/qml/M3Shapes/qmldir').is_file() or
            any((Path(p)/'M3Shapes/qmldir').is_file() for p in os.getenv('QML_IMPORT_PATH','').split(':') if p)):
        missing.append("M3Shapes (Qt 6 QML import)")
    print("Missing requirements:", ", ".join(missing) or "none")
    print("Optional commands unavailable:", ", ".join(optional) or "none")
    return missing


def plan(root, config, allow_existing=False):
    validate(root)
    rows = []
    for name in NAMES:
        dest = config/name
        source = root/name
        if dest.is_symlink() and dest.resolve() == source:
            continue
        link = os.readlink(dest) if dest.is_symlink() else None
        real = link is None and os.path.lexists(dest)
        legacy = link is not None and (dest.resolve().name == name and
                 (dest.resolve().parent/'quickshell/shell.qml').is_file() and
                 (dest.resolve().parent/'quickshell/utilities/keys.lua').is_file())
        if (real or (link and not legacy)) and not allow_existing:
            raise ValueError(f"{dest} has an unrelated owner. Review it before using --backup-existing.")
        rows.append(dict(name=name, previous=link, directory=real, source=str(source)))
    return rows


def replace_link(dest, target):
    with tempfile.TemporaryDirectory(dir=dest.parent,prefix='.aura-link-') as tmp:
        link = Path(tmp)/'entry'
        link.symlink_to(target)
        os.replace(link,dest)


def read_link(p):
    return os.readlink(p) if p.is_symlink() else None


def restore(journal, config, applied=None):
    data = json.loads(journal.read_text())
    if data['config'] != str(config) or data['version'] != 1:
        raise ValueError("Recovery belongs to another installation")
    actions = []
    for row in reversed(data['links']):
        name = row['name']
        if applied is not None and name not in applied:
            continue
        if name not in NAMES:
            raise ValueError("Unknown link")
        dest, backup = config/name, journal.parent/name
        current = read_link(dest)
        if row['directory'] and not os.path.lexists(backup):
            if current == row['source']:
                raise ValueError(f"Missing backup for {dest}")
            continue
        if not row['directory'] and current == row['previous'] and (current or not os.path.lexists(dest)):
            continue
        interrupted = row['directory'] and not os.path.lexists(dest)
        if current != row['source'] and not interrupted:
            raise ValueError(f"Refusing to replace a later change to {dest}")
        actions.append((dest,backup,row))
    for dest, backup, row in actions:
        if row['directory']:
            if dest.is_symlink():
                dest.unlink()
            os.rename(backup,dest)
        elif row['previous'] is None:
            dest.unlink()
        else:
            replace_link(dest,row['previous'])
    return len(actions)


def initial_files(root,config):
    for target,fallback in [('hypr/colors.generated.conf','hypr/colors.conf'),
                            ('hypr/colors.generated.lua','hypr/colors.lua'),
                            ('kitty/colors.generated.conf','kitty/colors.conf'),
                            ('quickshell/gtk-palette.generated.css','quickshell/gtk-palette.css'),
                            ('quickshell/palette.generated.json',None)]:
        output = root/target
        if output.is_symlink():
            raise ValueError(f'Unexpected generated link {target}')
        if output.exists():
            continue
        seed = b'{}'
        old = config/'quickshell/Colors.qml'
        if not fallback and old.is_file() and (old.parent/'shell.qml').is_file():
            # Read the X palette as data. Never evaluate a previous QML file.
            roles = dict(re.findall(r'property color (\w+): "(#[0-9a-fA-F]{6})"', old.read_text()))
            seed = json.dumps(roles,sort_keys=True).encode()
        if fallback:
            live = config/fallback
            source = root/fallback
            if live.is_file() and (live.parent.resolve().parent/'quickshell/utilities/keys.lua').is_file():
                source = live
            seed = source.read_bytes()
        with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
            staged = Path(tmp)/'seed'
            staged.write_bytes(seed)
            os.link(staged, output)


def install(root,config,backups,allow_existing=False):
    rows = plan(root,config,allow_existing)
    initial_files(root,config)
    if not rows:
        return None
    config.mkdir(parents=True,exist_ok=True)
    backups.mkdir(parents=True,exist_ok=True)
    directory = Path(tempfile.mkdtemp(prefix='links-',dir=backups))
    journal = directory/'links.json'
    with journal.open('x') as stream:
        json.dump(dict(version=1,config=str(config),links=rows),stream,indent=2)
        stream.flush()
        os.fsync(stream.fileno())
    print("Recovery journal:",journal,flush=True)
    applied = set()
    try:
        for row in rows:
            dest = config/row['name']
            if row['directory']:
                if dest.is_symlink():
                    raise ValueError(f"Target changed during migration: {dest}")
                os.rename(dest,directory/row['name'])
                applied.add(row['name'])
            elif read_link(dest)!=row['previous'] or (row['previous'] is None and os.path.lexists(dest)):
                raise ValueError(f"Target changed during migration: {dest}")
            replace_link(dest,row['source'])
            applied.add(row['name'])
        if plan(root,config):
            raise ValueError("Link verification failed")
    except BaseException:
        restore(journal,config,applied)
        raise
    return journal


def fonts(root):
    output=xdg('DATA','.local/share')/'fonts'
    output.mkdir(parents=True,exist_ok=True)
    for path in (root/'hypr/Fonts').rglob('*'):
        if path.suffix.lower() in ('.ttf','.otf') and not os.path.lexists(output/path.name):
            with (output/path.name).open('xb') as dest, path.open('rb') as src:
                shutil.copyfileobj(src,dest)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dir',type=Path,help='Existing checkout. Defaults to this installer’s repository.')
    parser.add_argument('--clone',action='store_true',help='Only clone into ~/AURAshell if absent')
    parser.add_argument('--check-update',action='store_true')
    parser.add_argument('--apply','--yes','-y',action='store_true',help='Apply the displayed link plan')
    parser.add_argument('--rollback',type=Path,metavar='JOURNAL')
    parser.add_argument('--backup-existing',action='store_true',help='Also back up and replace unrelated targets')
    parser.add_argument('--fonts',action='store_true',help='Copy missing bundled fonts only')
    parser.add_argument('--check','--dry-run',action='store_true')
    for key in ['packages','clone','m3shapes','fonts']:
        parser.add_argument('--skip-'+key,action='store_true',help=argparse.SUPPRESS)
    args=parser.parse_args()
    if os.geteuid()==0:
        parser.error("Run as the desktop user")
    os.umask(0o077)
    config=xdg('CONFIG','.config')
    state=xdg('STATE','.local/state')/'aurashell'
    if args.clone and (args.dir or args.skip_clone or args.check or args.rollback):
        parser.error("Use --clone only with the default destination")
    if not args.rollback:
        root=checkout(args.dir,args.clone)
        print("AURAshell", (root/'VERSION').read_text().strip(), root)
        if args.check_update:
            local=sp.check_output(['git','-C',root,'rev-parse','HEAD'],text=True).strip()
            remote=sp.check_output(['git','ls-remote',REMOTE,'HEAD'],text=True,timeout=25).split()[0]
            print("Local:",local,"Upstream:",remote)
        missing=doctor()
        rows=plan(root,config,args.backup_existing)
        print(len(rows),"links pending",", ".join(r['name'] for r in rows))
        if missing:
            raise ValueError("Install the missing runtime requirements manually")
    if args.check or not args.apply:
        if args.rollback:print("Recovery plan:",args.rollback)
        print("No links changed. Use --apply to proceed.")
        return
    state.mkdir(parents=True,exist_ok=True)
    with (state/'install.lock').open('a') as f:
        fcntl.flock(f,fcntl.LOCK_EX)
        if args.rollback:
            print(restore(args.rollback.resolve(),config),"links restored")
        else:
            install(root,config,state/'backups',args.backup_existing)
            if args.fonts and not args.skip_fonts:fonts(root)
            print("Verified",len(NAMES),"links. Existing user state and file associations retained.")


if __name__=='__main__':
    try:main()
    except (ValueError,OSError,sp.SubprocessError) as e:
        raise SystemExit(f"AURAshell: {e}")
