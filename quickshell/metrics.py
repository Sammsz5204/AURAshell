"""One sampler shared by all monitor bars. All values are read from the kernel."""
import json
import os
import time
from pathlib import Path

HWMON = Path("/sys/class/hwmon")


def temperature_sensor():
    for device in sorted(HWMON.glob("hwmon*")):
        try:
            name = (device / "name").read_text().strip()
        except OSError:
            continue  # Hotplug and sensors without names must not stop the bar.
        if name in {"k10temp", "coretemp", "zenpower"}:
            sensors = sorted(device.glob("temp*_input"))
            if sensors:
                return sensors[0]
    return None


def cpu_ticks():
    with open("/proc/stat") as stats:
        fields = [int(v) for v in stats.readline().split()[1:9]]
    return sum(fields), fields[3] + fields[4]


def memory_usage():
    fields = {}
    with open("/proc/meminfo") as mem:
        for line in mem:
            name, val = line.split(":", 1)
            if name in {"MemTotal", "MemAvailable"}:
                fields[name] = int(val.split()[0])
                if len(fields) == 2:
                    break
    return round(100 * (1 - fields["MemAvailable"] / fields["MemTotal"]))


def main():
    previous = cpu_ticks()
    sensor = None
    next_disk = 0
    while True:
        total, idle = cpu_ticks()
        delta = total - previous[0]
        cpu = round(100 * (1 - (idle - previous[1]) / delta)) if delta else None
        previous = total, idle
        if time.monotonic() >= next_disk:
            stat = os.statvfs("/")
            used = stat.f_blocks - stat.f_bfree
            disk = round(100 * used / max(1, used + stat.f_bavail))
            sensor = temperature_sensor()
            next_disk = time.monotonic() + 30
        try:
            temp = round(int(sensor.read_text()) / 1000) if sensor else None
        except (OSError, ValueError):
            temp = None
        uptime = int(time.clock_gettime(time.CLOCK_BOOTTIME) // 60)
        print(json.dumps(dict(uptime=uptime,cpu=cpu, memory=memory_usage(), disk=disk, temp=temp)), flush=True)
        time.sleep(2)


if __name__ == "__main__":
    main()
