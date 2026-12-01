"""Apply one library image to the panel's output using hyprpaper IPC."""
import os
from pathlib import Path
import random
import subprocess
import sys

library = Path.home() / "Pictures" / "Wallpapers"
images = [p for p in library.rglob("*") if p.is_file() and p.suffix.lower() in {".jpg", ".jpeg", ".png", ".webp", ".jxl"}]
if not images:
    print("Nenhuma imagem em ~/Pictures/Wallpapers.")
    sys.exit(1)
chosen = os.fspath(random.choice(images))
result = subprocess.run(["hyprctl", "hyprpaper", "wallpaper", f"{sys.argv[1]},{chosen},cover"], capture_output=True, text=True)
if result.returncode or "error" in result.stdout.lower():
    print("Não foi possível aplicar o papel de parede.")
    sys.exit(1)
