"""Wallpaper library, persisted appearance choices and local release information."""
import argparse
import colorsys
import fcntl
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import time

LIBRARY = Path.home() / "Pictures/Wallpapers"
EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp", ".jxl", ".avif"}
ROOT = Path(__file__).resolve().parent.parent


def output(args, timeout=5):
    return subprocess.check_output(args, text=True, stderr=subprocess.DEVNULL, timeout=timeout).strip()


def current(output_name):
    try:
        for line in output(["hyprctl", "hyprpaper", "listactive"]).splitlines():
            monitor, _, path = line.partition(": ")
            if monitor == output_name:
                return path
    except (OSError, subprocess.SubprocessError):
        pass
    return ""


def library():
    return sorted((p for p in LIBRARY.rglob("*") if p.suffix.lower() in EXTENSIONS and p.is_file()), key=lambda p: str(p).casefold())


def image_path(path):
    p = Path(path).expanduser().resolve()
    if not p.is_file() or p.suffix.lower() not in EXTENSIONS:
        raise ValueError("Imagem indisponível.")
    return p


def swatches(path):
    # Quantize only the selected image, off the render thread. Keep saturated hues
    # that are perceptibly distinct, in order of their coverage of the picture.
    p = image_path(path)
    histogram = output(["magick", "-limit", "thread", "1", "-define", "jpeg:size=144x144", str(p) + "[0]", "-thumbnail", "72x72", "-alpha", "off",
                        "-colorspace", "sRGB", "-colors", "12", "-depth", "8",
                        "-format", "%c", "histogram:info:"], timeout=12)
    entries = sorted(((int(n), color) for n, color in re.findall(r"(\d+):[^\n]*?#([\da-fA-F]{6})", histogram)), reverse=True)
    choices = []
    for _, color in entries:
        rgb = tuple(int(color[i:i+2], 16)/255 for i in (0, 2, 4))
        hue, light, saturation = colorsys.rgb_to_hls(*rgb)
        if saturation < .12 or not .09 < light < .94:
            continue
        if all(min(abs(hue-old), 1-abs(hue-old)) > .075 for old in choices):
            choices.append(hue)
        if len(choices) == 3:
            break
    seed = choices[0] if choices else .66
    for offset in (.16, -.16, .32):
        if len(choices) == 3:
            break
        hue = (seed + offset) % 1
        if all(min(abs(hue-old), 1-abs(hue-old)) > .075 for old in choices):
            choices.append(hue)
    return ["#" + "".join(f"{round(x*255):02x}" for x in colorsys.hls_to_rgb(h, .65, .55)) for h in choices]


def read_state(file):
    try:
        with file.open() as stream:
            obj = json.load(stream)
            if not isinstance(obj, dict) or not isinstance(obj.get("walls", {}), dict):
                raise ValueError("Arquivo de aparência inválido.")
            return obj
    except FileNotFoundError:
        return {}


def wallpaper(monitor, path):
    if "," in str(path):
        raise ValueError("O Hyprpaper não aceita vírgula no caminho da imagem.")
    reply = output(["hyprctl", "hyprpaper", "wallpaper", f"{monitor},{path},cover"])
    if reply.lower() != "ok" and current(monitor) != str(path):
        raise ValueError("O Hyprpaper não aplicou a imagem.")


def save(file, settings, monitor):
    file.parent.mkdir(parents=True, exist_ok=True)
    with file.with_suffix(".lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        state = read_state(file)
        color = settings["seed"]
        if color and not re.fullmatch(r"#[\da-fA-F]{6}", color):
            raise ValueError("Cor inválida.")
        for key, lo, hi in [("contrast", 0, 2), ("duration", 0, 600), ("clockStyle", 0, 2), ("clockSize", 0, 2)]:
            if type(settings[key]) is not int or not lo <= settings[key] <= hi:
                raise ValueError("Opção inválida.")
        state.update({k: settings[k] for k in ("seed", "contrast", "duration", "clockStyle", "clockSize", "base")})
        old = current(monitor)
        path = image_path(settings["wall"]) if settings.get("changeWall") else None
        if path:
            state.setdefault("walls", {})[monitor] = str(path)
        with tempfile.NamedTemporaryFile(mode="w", dir=file.parent, delete=False) as tmp:
            json.dump(state, tmp, ensure_ascii=False)
        try:
            if path and str(path) != old:
                wallpaper(monitor, path)
            try:
                os.replace(tmp.name, file)
            except OSError:
                if path and old:
                    wallpaper(monitor, old)
                raise
        finally:
            Path(tmp.name).unlink(missing_ok=True)
        if path and os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
            try:
                session_marker(file, monitor).write_text(os.environ["HYPRLAND_INSTANCE_SIGNATURE"])
            except OSError:
                pass  # Saving the preference succeeded even if the session marker is unavailable.
    return {"ok": True, "state": state}


def session_marker(file, monitor):
    return file.parent / ("wallpaper-session-" + re.sub(r"[^\w.-]", "_", monitor))


def restore(file, monitor):
    path = read_state(file).get("walls", {}).get(monitor)
    if not path or not Path(path).is_file():
        return
    token = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "")
    marker = session_marker(file, monitor)
    if not token or (marker.exists() and marker.read_text() == token):
        return
    # Hyprpaper may start just after Quickshell at login. Bound retries to startup.
    for delay in (0, .25, .75, 1.5):
        time.sleep(delay)
        if current(monitor):
            if current(monitor) != path:
                wallpaper(monitor, path)
            marker.write_text(token)
            return


def optional(args, fallback):
    try:
        return output(args)
    except (OSError, subprocess.SubprocessError):
        return fallback


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=["library", "palette", "save", "restore", "about"])
    parser.add_argument("value", nargs="?", default="")
    parser.add_argument("monitor", nargs="?", default="")
    parser.add_argument("settings", nargs="?", default="{}")
    args = parser.parse_args()
    if args.action == "library":
        active = current(args.value)
        files = library()
        versions = {}
        for p in files + ([Path(active)] if active else []):
            try:
                versions[str(p)] = str(p.stat().st_mtime_ns)
            except OSError:
                continue
        return {"items": [str(p) for p in files], "revisions": versions, "current": active}
    if args.action == "palette":
        return {"colors": swatches(args.value), "path": args.value}
    if args.action == "save":
        return save(Path(args.value), json.loads(args.settings), args.monitor)
    if args.action == "restore":
        restore(Path(args.value), args.monitor)
        return {}
    version = ROOT / "VERSION"
    changelog = ROOT / "CHANGELOG.md"
    return {"version": version.read_text().strip() if version.is_file() else "—",
            "revision": optional(["git", "-C", str(ROOT), "rev-parse", "--short", "HEAD"], "—"),
            "quickshell": optional(["qs", "--version"], "Quickshell").split(" (")[0],
            "desktop": os.environ.get("XDG_CURRENT_DESKTOP", "Hyprland"),
            "changelog": changelog.read_text() if changelog.is_file() else "Histórico local indisponível."}


if __name__ == "__main__":
    try:
        print(json.dumps(main(), ensure_ascii=False))
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as error:
        print(json.dumps({"error": str(error)}, ensure_ascii=False))
        raise SystemExit(1)
