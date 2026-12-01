"""Cache a bounded-size blurred wallpaper for the Studio and lock surfaces."""
import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile

from appearance import image_path

def blurred(image, strength, cache):
    path = image_path(image)
    if strength not in (1, 2, 3):
        raise ValueError("Invalid blur level")
    cache.mkdir(parents=True, exist_ok=True)
    stamp = f"{path}:{path.stat().st_mtime_ns}:{strength}"
    target = cache / (hashlib.sha256(stamp.encode()).hexdigest() + ".jpg")
    if target.is_file():
        return target
    with tempfile.NamedTemporaryFile(dir=cache, suffix=".jpg", delete=False) as handle:
        temp = Path(handle.name)
    try:
        subprocess.run(["magick", "-limit", "thread", "1", "-define", "jpeg:size=1440x1440",
                        str(path) + "[0]", "-auto-orient", "-thumbnail", "1280x1280>",
                        "-blur", f"0x{strength*4}", "-quality", "88", str(temp)],
                       check=True, timeout=18, stderr=subprocess.DEVNULL)
        os.replace(temp, target)
        # Older entries can be regenerated from the original wallpaper.
        entries = []
        for entry in cache.glob("*.jpg"):
            if len(entry.stem) == 64:
                try:
                    entries.append((entry.stat().st_mtime_ns, entry))
                except FileNotFoundError:
                    continue
        for _, old in sorted(entries, reverse=True)[16:]:
            if old != target:
                old.unlink(missing_ok=True)
    finally:
        temp.unlink(missing_ok=True)
    return target

if __name__ == "__main__":
    try:
        print(blurred(sys.argv[1], int(sys.argv[2]), Path(sys.argv[3])))
    except (OSError, ValueError, subprocess.SubprocessError):
        sys.exit(1)
