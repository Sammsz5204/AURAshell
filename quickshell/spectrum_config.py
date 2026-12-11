"""Start CAVA at the selected resolution using the shell's normal capture profile."""
import os
import sys
from pathlib import Path

bars = max(6, min(32, int(sys.argv[1])))
profile = Path(__file__).with_name("data").joinpath("lock-cava.conf").read_text()
fd = os.memfd_create("aura-spectrum", flags=0)
os.write(fd, profile.replace("bars = 12", f"bars = {bars}").encode())
os.lseek(fd, 0, os.SEEK_SET)
os.execvp("cava", ["cava", "-p", f"/proc/self/fd/{fd}"])
