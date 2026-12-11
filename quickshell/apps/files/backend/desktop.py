"""Opt-in launcher registration. Never write MIME associations."""
import argparse
import os
from pathlib import Path

ENTRY = """[Desktop Entry]
Type=Application
Name=Aura Files
Comment=Browse local files in Aura Shell
Comment[pt_BR]=Navegue pelos arquivos locais na AURA
Icon=system-file-manager
TryExec=qs
Exec=qs ipc call files open
Categories=System;FileTools;FileManager;
Keywords=Files;Folders;Arquivos;Pastas;
Terminal=false
StartupNotify=false
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['install', 'remove'])
    options = parser.parse_args()
    if os.geteuid() == 0:
        raise SystemExit('Run as the desktop user')
    root = Path(os.environ.get('XDG_DATA_HOME') or Path.home()/'.local/share')
    path = root/'applications/org.aurashell.Files.desktop'
    old = root/'applications/org.samdotfiles.AuraFiles.desktop'
    if old.is_file() and not old.is_symlink() and old.read_text(encoding='utf-8') == ENTRY:
        if options.action == 'install':
            print(old)
            return
        if not path.exists():
            path = old
    if options.action == 'install':
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open('x', encoding='utf-8') as stream:
            stream.write(ENTRY)
    elif path.is_symlink() or path.read_text(encoding='utf-8') != ENTRY:
        raise SystemExit('Preserving modified launcher')
    else:
        path.unlink()
    print(path)


if __name__ == '__main__':
    main()
