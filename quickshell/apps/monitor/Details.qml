pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.core
import qs.design
import "Catalog.js" as C

Flickable {
    id: page
    required property var host
    readonly property var dataSet: host.readings
    readonly property var sys: dataSet.system || {}
    readonly property string tab: host.page
    readonly property var charts: ({
            cpu: ["cpu", "temp"],
            memory: ["memory", "ramFree", "swap", "pressure"],
            gpu: ["gpu", "gtemp", "vram", "gtt"],
            storage: ["read", "write"],
            network: ["rx", "tx"]
        })[tab] || []
    property bool showAll: false
    property string version: ""
    onTabChanged: {
        contentY = 0;
        showAll = false;
    }
    NetworkLease {
        active: page.host.active && page.tab === "network"
    }
    Process {
        running: page.tab === "system" && !page.version
        command: ["qs", "--version"]
        stdout: StdioCollector {
            onStreamFinished: page.version = text.split(" (")[0].trim()
        }
    }
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentHeight: body.implicitHeight + 6
    function size(v) {
        return v == null ? "—" : v >= 1024 ? C.fmt(v / 1024, "GiB", 2) : C.fmt(v, "MiB", 0);
    }
    function pair(used, total) {
        return size(used) + "  /  " + size(total);
    }
    function summary() {
        const s = dataSet, a = sys, f = C.fmt, rows = [];
        if (tab === "system")
            rows.push(["Distribuição", a.distro], ["Kernel", a.kernel], ["Sessão", [a.desktop, a.session].filter(Boolean).join(" · ")], ["Ambiente", "AURAshell " + (a.version || "—") + "   ·   " + (version || "—")], ["Tempo ligado", s.uptime == null ? "—" : Math.floor(s.uptime / 60) + " h " + s.uptime % 60 + " min"], ["CPU", a.cpu], ["GPU", a.gpu], ["RAM visível", size(s.ramTotal)], ...(s.volumes || []).map(v => [v.path, pair(v.used, v.total)]));
        if (tab === "cpu")
            rows.push(["Processador", a.cpu], ["Topologia", (a.cores || "—") + " núcleos  ·  " + (a.logical || "—") + " CPUs lógicas"], ["Carga · 1 / 5 / 15 min", s.load?.map(v => v.toFixed(2)).join("     ")]);
        if (tab === "memory") {
            rows.push(["Usada / visível ao Linux", pair(s.ramUsed, s.ramTotal)], ["Cache  ·  buffers", size(s.cached) + "   ·   " + size(s.buffers)], ["Swap livre / total", pair(s.swapFree, s.swapTotal)], ["PSI · espera parcial", f(s.pressure, "% ", 2) + "  em 10 s"], ["VRAM reportada pelo driver", size(s.vramTotal) + "  ·  contagem separada"], ["GTT · compartilhada", pair(s.gttUsed, s.gttTotal)]);
            for (const z of s.zram || [])
                rows.push([z.name + " · bruta → comprimida", size(z.raw) + " → " + size(z.stored) + "  ·  RAM " + size(z.used)]);
        }
        if (tab === "gpu")
            rows.push(["Adaptador", a.gpu], ["Clock  ·  potência", f(s.gclock, "MHz", 0) + "   ·   " + f(s.power, "W")], ["VRAM · reserva em APU", pair(s.vramUsed, s.vramTotal)], ["GTT · uso / limite", pair(s.gttUsed, s.gttTotal)], ["Controlador de memória", f(s.memBusy, "%")]);
        if (tab === "storage") {
            for (const d of s.drives || [])
                rows.push([d.name, d.model], ["Atividade  ·  latência média", f(d.busy, "%") + "   ·   " + f(d.latency, "ms", 2)], ["Leitura  ·  escrita", f(d.read, "MiB/s", 2) + "   ·   " + f(d.write, "MiB/s", 2)]);
            for (const v of s.volumes || [])
                rows.push([v.path + "  ·  " + v.type, v.name], ["Usado / total", pair(v.used, v.total) + "   ·   " + size(v.free) + " livres"]);
        }
        if (tab === "network") {
            for (const n of s.interfaces || [])
                rows.push([n.name + (NetworkRoute.device === n.name ? " · rota padrão" : ""), (n.state || "—") + "   ·   " + (n.address || "—")], ["Recebido  ·  enviado", size(n.received) + "   ·   " + size(n.sent)], ["Taxas ↓ / ↑", f(n.rx, "MiB/s", 2) + "   ·   " + f(n.tx, "MiB/s", 2)]);
        }
        return rows;
    }
    readonly property var rows: summary()
    ColumnLayout {
        id: body
        width: parent.width
        spacing: 8
        RowLayout {
            AppLabel {
                Layout.fillWidth: true
                text: C.pages[Monitor.pages.indexOf(page.tab)] || ""
                font.pixelSize: 22
                font.weight: Font.DemiBold
            }
            AppLabel {
                visible: !!page.charts.length
                text: page.host.prefs.window + " s     ·     " + page.host.prefs.rate + " ms"
                color: Theme.variant
            }
            ChoiceButton {
                visible: page.tab === "sensors"
                text: page.showAll ? "Visíveis" : "Ver todos"
                onClicked: page.showAll = !page.showAll
            }
        }
        GridLayout {
            columns: 2
            visible: page.charts.length > 0
            columnSpacing: 8
            rowSpacing: 8
            Repeater {
                model: page.charts
                Meter {
                    required property string modelData
                    required property int index
                    host: page.host
                    clickable: false
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: page.charts.length > 2 ? 157 : 196
                    spec: C.item(modelData, index % 2, 2, 2, index % 3)
                }
            }
        }
        GridLayout {
            visible: page.tab === "cpu"
            columns: page.width > 600 ? 4 : 2
            Repeater {
                model: page.tab === "cpu" ? page.dataSet.cores?.length || 0 : 0
                Rectangle {
                    id: core
                    required property int index
                    property var value: page.dataSet.cores[index]
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 53
                    radius: 14
                    color: Theme.high
                    Rectangle {
                        height: 5
                        x: 10
                        y: parent.height - 12
                        radius: 3
                        color: Theme.primary
                        width: (parent.width - 20) * (core.value || 0) / 100
                        Behavior on width {
                            NumberAnimation {
                                duration: Motion.effectsFast
                            }
                        }
                    }
                    AppLabel {
                        x: 10
                        y: 10
                        width: parent.width - 20
                        font.pixelSize: 12
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 10
                        text: "#" + core.index + "    " + C.fmt(core.value, "%", 0) + "    " + C.fmt(page.dataSet.clocks?.[core.index], "MHz", 0)
                    }
                }
            }
        }
        Repeater {
            model: page.rows.length
            RowLayout {
                id: line
                required property int index
                readonly property var row: page.rows[index] || []
                Layout.fillWidth: true
                AppLabel {
                    Layout.preferredWidth: Math.min(page.width * .43, 215)
                    text: line.row[0] || "—"
                    color: Theme.variant
                    wrapMode: Text.Wrap
                }
                AppLabel {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    text: line.row[1] || "—"
                    wrapMode: Text.Wrap
                }
            }
        }
        Repeater {
            model: page.tab === "sensors" ? page.dataSet.sensors?.length || 0 : 0
            RowLayout {
                id: sensor
                required property int index
                readonly property var v: page.dataSet.sensors[index] || {}
                readonly property bool hidden: page.host.prefs.hidden.includes(v.key)
                visible: page.showAll || !hidden
                Layout.fillWidth: true
                spacing: 10
                AppLabel {
                    text: sensor.v.chip || ""
                    Layout.preferredWidth: page.width * .22
                    color: Theme.variant
                }
                Entry {
                    Layout.fillWidth: true
                    maximumLength: 40
                    placeholderText: sensor.v.label || ""
                    text: page.host.prefs.labels[sensor.v.key] || ""
                    onEditingFinished: Monitor.set("labels", Object.assign({}, page.host.prefs.labels, {
                        [sensor.v.key]: text
                    }))
                }
                AppLabel {
                    text: C.fmt(sensor.v.value, sensor.v.unit)
                    Layout.preferredWidth: 94
                    horizontalAlignment: Text.AlignRight
                }
                IconButton {
                    glyph: sensor.hidden ? "󰈉" : "󰈈"
                    hint: "Visibilidade"
                    onClicked: {
                        const a = page.host.prefs.hidden;
                        Monitor.set("hidden", sensor.hidden ? a.filter(k => k !== sensor.v.key) : a.concat([sensor.v.key]));
                    }
                }
            }
        }
        AppLabel {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.variant
            font.pixelSize: 12
            text: page.tab === "sensors" ? "Edite os nomes nos campos. Só aparecem canais detectados." : "—   Sem leitura disponível"
        }
    }
}
