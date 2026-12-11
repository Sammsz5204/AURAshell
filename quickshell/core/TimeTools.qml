pragma Singleton
import QtQuick
import Quickshell

Scope {
    id: clock
    function read(data, fallback) {
        try {
            return JSON.parse(data);
        } catch (e) {
            return fallback;
        }
    }
    readonly property var timers: read(Utilities.prefs.timers, [])
    readonly property var stopwatch: read(Utilities.prefs.stopwatch, {})
    readonly property int runningCount: timers.filter(t => t.end > 0).length
    function write(items) {
        Utilities.set("timers", JSON.stringify(items));
    }
    function add(name, seconds) {
        if (timers.length >= 32 || !Number.isFinite(seconds) || seconds < 1 || seconds > 604800)
            return;
        const ms = Math.round(seconds * 1000);
        write([...timers,
            {
                name: (name.trim() || "Timer").slice(0, 64),
                length: ms,
                left: ms,
                end: Date.now() + ms
            }
        ]);
    }
    function control(index, action) {
        const items = timers.slice(), t = Object.assign({}, items[index]);
        if (!items[index])
            return;
        if (action === "delete")
            items.splice(index, 1);
        else {
            if (action === "reset") {
                t.end = 0;
                t.left = t.length;
            } else if (t.end) {
                t.left = Math.max(0, t.end - Date.now());
                t.end = 0;
            } else {
                t.end = Date.now() + (t.left || t.length);
            }
            items[index] = t;
        }
        write(items);
    }
    function watch(reset) {
        const s = stopwatch, t = Date.now();
        Utilities.set("stopwatch", JSON.stringify(reset ? {} : s.start ? {
            elapsed: (s.elapsed || 0) + t - s.start
        } : {
            elapsed: s.elapsed || 0,
            start: t
        }));
    }
    function schedule() {
        alarm.stop();
        const pending = timers.filter(t => t.end > 0);
        if (pending.length) {
            alarm.interval = Math.max(1, Math.min(...pending.map(t => t.end)) - Date.now());
            alarm.start();
        }
    }
    onTimersChanged: Qt.callLater(schedule)
    Component.onCompleted: Qt.callLater(schedule)
    Timer {
        id: alarm
        onTriggered: {
            const now = Date.now();
            const items = clock.timers.map(t => {
                if (!t.end || t.end > now)
                    return t;
                Quickshell.execDetached(["notify-send", "-a", "AURA", "--", "Temporizador concluído", t.name]);
                return Object.assign({}, t, {
                    end: 0,
                    left: 0
                });
            });
            clock.write(items);
            clock.schedule();
        }
    }
}
