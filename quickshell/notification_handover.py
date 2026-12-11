"""Release the legacy SwayNC user service when it owns the installed shell's bus name."""
import os
from pathlib import Path
import subprocess
import sys

def query(*args):
    return subprocess.check_output(args, text=True, timeout=4, stderr=subprocess.DEVNULL).strip()

def migrate():
    config = Path(os.getenv("XDG_CONFIG_HOME") or Path.home() / ".config")
    if Path(__file__).resolve().parent != (config / "quickshell").resolve():
        return
    uid = os.getuid()
    if Path(os.getenv("XDG_RUNTIME_DIR", "")) != Path(f"/run/user/{uid}"):
        return
    service = "swaync.service"
    unit_pid = query("systemctl", "--user", "show", service, "-p", "MainPID", "--value")
    if not unit_pid.isdecimal() or unit_pid == "0":
        return
    owner = query("busctl", "--user", "call", "org.freedesktop.DBus", "/org/freedesktop/DBus",
                  "org.freedesktop.DBus", "GetConnectionUnixProcessID", "s", "org.freedesktop.Notifications")
    if owner != f"u {unit_pid}" or Path("/proc", unit_pid, "exe").resolve().name != "swaync":
        return
    dnd = query("swaync-client", "--skip-wait", "--get-dnd")
    query("systemctl", "--user", "stop", service)
    print(dnd)

if __name__ == "__main__":
    try:
        migrate()
    except (OSError, subprocess.SubprocessError) as error:
        print(f"AURA notification handover: {error}", file=sys.stderr)
