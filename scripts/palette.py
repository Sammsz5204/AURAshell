"""Derive the legacy terminal, Hyprland and shell palette only after a real edit."""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess as sp
import tempfile


def wallpaper(config):
    paths = re.findall(r'^\s*path\s*=\s*(.+?)\s*$', config, re.M)
    if not paths:
        paths = re.findall(r'^\s*preload\s*=\s*(.+?)\s*$', config, re.M)
    if not paths:
        raise ValueError('No wallpaper configured')
    image = Path(paths[0].strip('"')).expanduser().resolve(strict=True)
    if not image.is_file():
        raise ValueError('Not a wallpaper file')
    return image


def publish(dest, data):
    if dest.is_symlink():
        raise ValueError('Unexpected output link')
    if dest.is_file() and dest.read_bytes() == data:
        return False
    with tempfile.NamedTemporaryFile(dir=dest.parent, delete=False) as out:
        tmp = Path(out.name)
        out.write(data)
    try:
        os.replace(tmp, dest)
    finally:
        tmp.unlink(missing_ok=True)
    return True


def generate(config, image):
    with tempfile.TemporaryDirectory() as temp:
        lua, lock, kitty, qml = (Path(temp)/n for n in ['colors.lua','lock','kitty','Colors.qml'])
        # Keep the old Lua color roles but pass image paths as arguments, never shell text.
        colors = sp.check_output(['magick',str(image),'-resize','50x50','-colors','6',
                                '-unique-colors','-format','%c','histogram:info:'],timeout=18)
        if not re.search(rb'#[a-fA-F0-9]{6}',colors):
            raise ValueError('Could not extract colors')
        sp.run(['lua',Path(__file__).with_name('extrair_cores.lua'),'-',lua,'-',lock,kitty,'-',qml],
               input=colors,check=True,timeout=5,stdout=sp.DEVNULL)
        palette = dict(re.findall(r'property color (\w+): "(#[a-fA-F0-9]{6})"',qml.read_text()))
        if len(palette) != 12:
            raise ValueError('Incomplete palette')
        changed = publish(config/'hypr/colors.generated.lua',lua.read_bytes())
        publish(config/'hypr/colors.generated.conf',lock.read_bytes())
        terminal = publish(config/'kitty/colors.generated.conf',kitty.read_bytes())
        publish(config/'quickshell/palette.generated.json',json.dumps(palette,sort_keys=True).encode())
        return changed, terminal


def main():
    config = Path(os.environ.get('XDG_CONFIG_HOME') or Path.home()/'.config')
    image = wallpaper((config/'hypr/hyprpaper.conf').read_text())
    changed, terminal = generate(config,image)
    if changed and os.environ.get('HYPRLAND_INSTANCE_SIGNATURE'):
        sp.run(['hyprctl','reload'],timeout=6,check=True)
    if terminal and shutil.which('kitty'):
        sp.run(['kitty','@','set-colors','-a','-c',config/'kitty/colors.generated.conf'],
               stdout=sp.DEVNULL,stderr=sp.DEVNULL,timeout=6)


if __name__ == '__main__':
    main()
