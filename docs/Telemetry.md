# Shared Linux telemetry

`core/Metrics.qml` owns the existing `metrics.py` process. Python uses the standard library, procfs and sysfs. The command channel is the shell's private stdin pipe. There is no listener on a socket. One select loop sleeps until a request or the next monotonic deadline. Launching an external command on each tick would be expensive. The System page runs `qs --version` on demand. NetworkRoute supplies the default route through its existing lease. The kernel provides the other periodic readings.

## Subscriptions

The bar, desktop system widget and panel keep using the rounded `Metrics.sample`. The baseline is two seconds. New consumers receive partial updates and should retain only the keys they use.

```qml
import QtQuick
import qs.core

Item {
    id: consumer
    property var load: null
    function sync() {
        Metrics.lease(consumer, visible && !Notices.locked ? {gpu: 1000} : null)
    }
    Component.onCompleted: sync()
    onVisibleChanged: sync()
    Component.onDestruction: Metrics.lease(consumer, null)
    Connections {
        target: Notices
        function onLockedChanged() { consumer.sync() }
    }
    Connections {
        target: Metrics
        function onUpdated(delta, cost) {
            if (consumer.visible && !Notices.locked && "gpu" in delta)
                consumer.load = delta.gpu
        }
    }
}
```

Each owner replaces its own map. The shortest requested interval wins per group, with a 500 ms floor. Basic, cores and RAM coalesce to keep one consistent CPU delta and memory read. The baseline can therefore update more often while Monitor is visible. The latest detail target identifies one selected process. Presentation lives in QML. The panel keeps at most 601 points per series and a five-minute horizon. Canvas receives paint requests on changes. A short value transition uses the shared motion policy. The graph does not require a display-rate callback.

| Group | Measurements and units |
| --- | --- |
| basic | cpu and memory in percent, temp in °C, uptime in minutes, disk in percent of usable root capacity and diskFree in MiB |
| cores | CPU deltas per logical processor, scaling frequency in MHz and load averages for 1, 5 and 15 minutes |
| ram | ramUsed, ramFree (MemAvailable), ramTotal, cached, buffers, swapTotal and swapFree in MiB. swap and pressure in percent. ZRAM uncompressed, compressed and allocated MiB |
| gpu | gpu and memBusy in percent, gclock in MHz, gtemp in °C, power in W. vram and gtt as usage percentages with Used and Total fields in MiB |
| storage | read and write in MiB/s, device busy percentage, approximate latency in ms per completed read or write, local device-backed volumes and root capacity in MiB |
| net | rx and tx in MiB/s across non-loopback interfaces, IPv4, link state and cumulative MiB |
| sensors | hwmon channels with units and labels. Thermal zone fallback if hwmon lacks temperatures |
| system | CPU, physical and logical counts, graphics model, kernel, distribution, session and checkout version |
| processes | Same-user task rows and optional detail. CPU is per logical CPU. RSS in MiB. PSS and shared counts in KiB. Cumulative disk bytes |
| aura | auraCpu on the same per-core scale, auraRam as summed RSS in MiB and auraCount as number of identified processes |

The [kernel procfs reference](https://docs.kernel.org/filesystems/proc.html) describes the tick and memory counters. Whole-machine CPU uses deltas of the first eight CPU fields and excludes idle and I/O wait. Used memory is total minus available. Pressure is the partial memory stall average over 10 seconds. Rates use measured elapsed time. First samples, counter resets and missing inputs produce null. The GPU selection prefers the first AMD card. See [AMDGPU memory and activity](https://docs.kernel.org/gpu/amdgpu/driver-misc.html). Available VRAM and GTT counters describe different memory domains. No per-engine attribution is inferred from GPU busy.

Local filesystem capacity refreshes every 10 seconds during storage monitoring. Basic root capacity and hwmon discovery refresh about every 30 seconds. The [kernel disk counters](https://docs.kernel.org/admin-guide/iostats.html) use 512-byte sectors. The latency estimate divides the combined read and write time delta by completed operations. Intermediate virtual devices and partitions are excluded from throughput. Multiple mounts of the same device collapse to the first. Virtual network interfaces may count related traffic more than once. There is no SMART polling, battery estimation or hardware control.

## Processes and privacy

`utilities/processes.py` keeps a short-lived table while a lease or launcher snapshot needs it. The launcher cancels obsolete tokens and takes a second reading for cold CPU deltas. The inspector reads rollups, descriptors, limits, threads, cgroup and command line only for a selected process, typically every two seconds. The instance key combines PID with Linux start ticks. No command lines enter layouts, recording exports or notifications. Aura totals estimate the parent shell and recognized helper processes. They exclude independently launched applications. No module-level memory attribution is available.

`apps/monitor/backend/control.py` checks explicit confirmation, ownership, identity and protected names and ancestors. Root is refused. Linux [pidfd_send_signal](https://man7.org/linux/man-pages/man2/pidfd_send_signal.2.html) targets an opened process handle. Signals are disabled when pidfd support is missing. Linux nice changes still take a numeric ID. A liveness and start-time check immediately before setpriority narrows the remaining PID reuse race. Name-based session protection is conservative and cannot identify every custom service.

`records.py` stores two completed sessions and one active bounded deque. Export files use exclusive creation and a private umask. Elapsed time is in seconds. Keys match the table above. Missing values are omitted from aggregates, empty in CSV and null in JSON. The layout exchange accepts a plain filename in the export directory and uses the same constrained metric catalog as Studio. Imported code is never evaluated.
