pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property var sample: ({})
    property var leases: new Map()
    property int sequence: 0
    property string subscription: ""
    signal updated(var fields, real cost)
    signal packet(var value)
    signal found(int token, var rows)

    function lease(owner, rates, target = "") {
        if (rates)
            leases.set(owner, {
                rates,
                target
            });
        else
            leases.delete(owner);
        subscribe()
    }
    readonly property bool economy: Gaming.economy
    onEconomyChanged: subscribe()
    function subscribe() {
        const merged = {};
        let inspect = "";
        for (const item of leases.values()) {
            for (const key in item.rates)
                merged[key] = Math.min(merged[key] || 60000, item.rates[key]);
            if (item.target)
                inspect = item.target;
        }
        const next = JSON.stringify({
            op: "subscribe",
            economy, rates: merged,
            target: inspect
        });
        if (next !== subscription) {
            subscription = next;
            if (stream.running)
                stream.write(next + "\n");
        }
    }
    function send(obj) {
        if (stream.running)
            stream.write(JSON.stringify(obj) + "\n");
    }
    function find(query, limit) {
        const token = ++sequence;
        send({
            op: "find",
            query,
            limit,
            token
        });
        return token;
    }
    function receive(v) {
        if (v.sample) {
            const s = v.sample;
            if ("cpu" in s)
                sample = {
                    gpu: s.gpu ?? sample.gpu,
                    cpu: s.cpu == null ? null : Math.round(s.cpu),
                    memory: s.memory == null ? null : Math.round(s.memory),
                    disk: s.disk == null ? null : Math.round(s.disk),
                    temp: s.temp == null ? null : Math.round(s.temp),
                    uptime: s.uptime
                };
            if ("gpu" in s && !("cpu" in s)) sample=Object.assign({},sample,{gpu:s.gpu})
            updated(s, v.cost);
        } else if (v.matches)
            found(v.token, v.matches);
        else
            packet(v);
    }
    Process {
        id: stream
        running: true
        stdinEnabled: true
        command: ["python3", "-B", Quickshell.shellPath("metrics.py")]
        onStarted: if (root.subscription)
            write(root.subscription + "\n")
        onExited: {
            root.packet({
                recording: false,
                sessions: [],
                message: "Coleta interrompida"
            });
            restart.start();
        }
        stdout: SplitParser {
            onRead: line => root.receive(JSON.parse(line))
        }
    }
    Timer {
        id: restart
        interval: 4000
        onTriggered: stream.running = true
    }
}
