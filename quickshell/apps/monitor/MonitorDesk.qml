pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import M3Shapes
import qs.core
import "../../core/Drafts.js" as Drafts
import qs.design
import "Catalog.js" as C

FocusScope {
    id: desk
    required property var frame
    focus: true
    readonly property var prefs: Monitor.prefs
    readonly property string page: Monitor.page
    readonly property bool active: frame.requestedVisible && !Notices.locked
    property bool paused: false
    property var readings: ({})
    property var history: ({})
    property int revision: 0
    Connections {
        target: Monitor
        function onTargetChanged() {
            delete desk.history.procCpu;
            delete desk.history.procMem;
            desk.readings = Object.assign({}, desk.readings, {
                detail: null,
                procCpu: null,
                procMem: null
            });
        }
    }
    property real cost: 0
    property int paints: 0
    property real paintMs: 0
    property double last: 0
    property string inspected: ""
    property string message: ""
    function tell(s) {
        message = s;
        dismiss.restart();
    }
    Timer {
        id: dismiss
        interval: 3600
        onTriggered: desk.message = ""
    }
    property var saved: {
        const list=Monitor.parse(Monitor.stored.layouts, []);
        return Array.isArray(list) ? list.slice(0,16).map(C.decode).filter(v => v) : [];
    }
    readonly property var names: Object.keys(C.presets).concat(saved.map(s => s.name))
    property string layoutName: Monitor.stored.selected
    property var modules: saved.find(v => v.name === layoutName)?.modules || C.presets[layoutName] || C.presets.Hardware
    property int chosen: 0
    property var parked: Drafts.take("monitor") || ({})
    property string proposed: ""
    readonly property var persisted: saved.find(v => v.name === layoutName)?.modules || C.presets[layoutName] || C.presets.Hardware
    readonly property bool dirty: !Drafts.equal(modules,persisted) || (!!proposed && proposed !== layoutName)
    function park() {
        if (dirty) parked["@" + layoutName] = {modules, proposed}
        else delete parked["@" + layoutName]
    }
    function resumeDraft() {
        const prev = parked["@" + layoutName]
        modules = prev?.modules || persisted
        proposed = prev?.proposed || ""
    }
    function select(name) {
        park()
        layoutName = name
        resumeDraft()
        chosen = 0
        DesktopPrefs.set("monitor", "selected", name);
    }
    function store(name, items, imported = false) {
        const v = C.decode({
            name,
            modules: items,
            version: 1
        });
        if (!v || v.name in C.presets || (imported && names.includes(v.name)))
            return tell("Escolha um nome novo para o layout");
        const next = saved.filter(l => l.name !== v.name);
        if (next.length >= 16)
            return tell("Limite de 16 layouts pessoais");
        DesktopPrefs.set("monitor", "layouts", JSON.stringify(next.concat([v])));
        delete parked["@" + layoutName]
        layoutName = v.name
        modules = v.modules
        proposed = ""
        chosen = 0
        DesktopPrefs.set("monitor","selected",v.name)
        tell("Layout atualizado · " + v.name)
    }
    function change(delta) {
        const next = modules.slice();
        next[chosen] = Object.assign({}, next[chosen], delta);
        modules = next;
    }
    function move(to) {
        if (to < 0 || to >= modules.length || to === chosen)
            return;
        const next = modules.slice();
        next.splice(to, 0, next.splice(chosen, 1)[0]);
        modules = next;
        chosen = to;
    }
    function add(item) {
        if (modules.length >= 32)
            return tell("Limite de 32 módulos");
        modules = modules.concat([Object.assign({}, item)]);
        chosen = modules.length - 1;
    }
    function rates() {
        const r = {}, ms = prefs.rate;
        function need(group, interval) {
            r[group] = Math.min(interval, r[group] || 60000);
        }
        function metric(key, interval) {
            need(C.info[key]?.[2] || "sensors", interval);
        }
        if (page === "overview" || page === "studio") {
            for (const m of modules) {
                if (m.hidden && page !== "studio")
                    continue;
                metric(m.key, m.rate || ms);
                if (m.graph === 4 && m.key === "memory")
                    need("ram", m.rate || ms);
                if (m.graph === 9)
                    metric(m.pair, m.rate || ms);
                if (m.graph === 8)
                    need("cores", m.rate || ms);
            }
            if (page === "studio")
                need("sensors", 2000);
        } else {
            const groups = {
                cpu: ["cores", "system"],
                memory: ["ram", "gpu"],
                gpu: ["gpu", "system"],
                storage: ["storage"],
                network: ["net"],
                processes: ["processes"],
                sensors: ["sensors"],
                system: ["system", "ram", "storage"],
                bench: ["aura"]
            };
            for (const k of groups[page] || [])
                need(k, k === "system" ? 60000 : ms);
        }
        if (Monitor.recording)
            for (const key of prefs.keys)
                metric(key, prefs.recordRate);
        return r;
    }
    readonly property string subscription: active ? JSON.stringify({
        rates: rates(),
        target: Monitor.target
    }) : ""
    function subscribe() {
        const s = subscription ? JSON.parse(subscription) : null;
        Metrics.lease(desk, s?.rates || null, s?.target || "");
        if (page !== "processes" && readings.processes) {
            const copy = Object.assign({}, readings);
            delete copy.processes;
            delete copy.detail;
            readings = copy;
        }
    }
    onSubscriptionChanged: Qt.callLater(subscribe)
    Component.onCompleted: {
        resumeDraft()
        readings = Metrics.sample;
        subscribe();
    }
    Component.onDestruction: {
        park()
        if (Object.keys(parked).length) Drafts.keep("monitor", parked)
        Metrics.lease(desk, null)
    }
    function ingest(s, ms) {
        if (!active)
            return;
        cost = ms;
        if (s.processes && page !== "processes")
            return;
        if (s.processes) {
            const row = s.processes.find(r => r.key === Monitor.target);
            if (inspected !== Monitor.target) {
                inspected = Monitor.target;
                delete history.procCpu;
                delete history.procMem;
            }
            if (row) {
                s.procCpu = row.cpu;
                s.procMem = row.memory;
            }
        }
        if (s.sensors) {
            const activeKeys = new Set(s.sensors.map(v => v.key));
            for (const old of readings.sensors || []) {
                if (!activeKeys.has(old.key)) {
                    delete history[old.key];
                    delete readings[old.key];
                }
            }
            for (const sensor of s.sensors)
                s[sensor.key] = sensor.value;
        }
        readings = Object.assign({}, readings, s);
        if (paused)
            return;
        const now = Date.now();
        for (const k in s) {
            if (!(C.info[k] || C.validKey(k)))
                continue;
            const h = history[k] || (history[k] = []);
            if (h.length && now - h[h.length - 1][0] < 400)
                continue;
            h.push([now, s[k]]);
            while (h.length > 601 || h[0][0] < now - 300000)
                h.shift();
        }
        last = now;
        revision++;
    }
    Connections {
        target: Metrics
        function onUpdated(s, cost) {
            desk.ingest(s, cost);
        }
        function onPacket(v) {
            if (v.message)
                desk.tell(v.message);
            if ("imported" in v) {
                const layout = C.decode(v.imported);
                if (layout)
                    desk.store(layout.name, layout.modules, true);
                else
                    desk.tell("Layout inválido");
            }
        }
    }
    component Grip: MouseArea {
        required property bool sizing
        enabled: !desk.frame.large
        cursorShape: enabled ? (sizing ? Qt.SizeFDiagCursor : Qt.SizeAllCursor) : Qt.ArrowCursor
        property point start
        property var base
        onPressed: event => {
            const f = desk.frame;
            start = mapToGlobal(event.x, event.y);
            base = [f.margins.left, f.margins.top, f.panelWidth, f.panelHeight];
            f.dx = base[0];
            f.dy = base[1];
            f.dw = base[2];
            f.dh = base[3];
            f.dragging = true;
        }
        onPositionChanged: event => {
            if (!pressed)
                return;
            const f = desk.frame, p = mapToGlobal(event.x, event.y), x = p.x - start.x, y = p.y - start.y;
            if (sizing) {
                f.dw = base[2] + x;
                f.dh = base[3] + y;
            } else {
                f.dx = base[0] + x;
                f.dy = base[1] + y;
            }
        }
        onReleased: {
            const f = desk.frame;
            Monitor.save({
                x: f.margins.left,
                y: f.margins.top,
                width: f.panelWidth,
                height: f.panelHeight
            });
            f.dragging = false;
        }
        onCanceled: desk.frame.dragging = false
    }
    AppNavigation {
        id: nav
        available: desk.width
        breakpoint: desk.page === "studio" ? 945 : 810
        expandedWidth: 157
        compact: desk.prefs.rail
    }
    RowLayout {
        id: head
        x: 14
        y: 8
        width: parent.width - 28
        height: 42
        spacing: 5
        IconButton {
            glyph: "󰍜"
            hint: "Alternar navegação"
            onClicked: Monitor.set("rail", !desk.prefs.rail)
        }
        MaterialShape {
            implicitWidth: 32
            implicitHeight: 32
            shape: MaterialShape.Cookie6Sided
            color: Theme.primaryContainer
            AppLabel {
                anchors.centerIn: parent
                text: "󰄪"
                font.pixelSize: 19
                color: Theme.primaryText
            }
        }
        AppLabel {
            text: "Aura Monitor"
            font.pixelSize: 20
            font.weight: Font.DemiBold
        }
        Grip {
            sizing: false
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
        AppLabel {
            text: Monitor.recording ? "● REC" : desk.paused ? "Pausa" : ""
            color: Theme.tertiary
        }
        IconButton {
            glyph: desk.paused ? "󰐊" : "󰏤"
            hint: "Pausar gráficos"
            active: desk.paused
            onClicked: desk.paused = !desk.paused
        }
        IconButton {
            glyph: "󰐃"
            hint: "Fixar"
            active: Monitor.pinned
            onClicked: Monitor.pinned = !Monitor.pinned
        }
        IconButton {
            glyph: Monitor.expanded ? "󰘕" : "󰊓"
            hint: "Expandir"
            onClicked: Monitor.expanded = !Monitor.expanded
        }
        IconButton {
            glyph: "󰅖"
            hint: "Fechar"
            onClicked: Monitor.close()
        }
    }
    ListView {
        id: rail
        x: 10
        y: 60
        width: nav.extent
        height: parent.height - y - 16
        clip: true
        spacing: 3
        boundsBehavior: Flickable.StopAtBounds
        model: Monitor.pages
        currentIndex: Monitor.pages.indexOf(desk.page)
        highlightMoveDuration: Motion.effectsFast
        highlightResizeDuration: 0
        highlight: Rectangle {
            radius: 22
            color: Theme.primaryContainer
        }
        delegate: Rectangle {
            id: navItem
            required property int index
            required property string modelData
            width: rail.width
            height: Math.min(48, Math.max(34, (rail.height - 33) / 12))
            color: hit.containsMouse ? Qt.alpha(Theme.primary, .11) : "transparent"
            radius: 22
            AppLabel {
                text: C.icons[navItem.index]
                x: 0
                width: 46
                height: parent.height
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 19
                color: navItem.ListView.isCurrentItem ? Theme.primaryText : Theme.variant
            }
            AppLabel {
                visible: !nav.rail
                text: C.pages[navItem.index]
                x: 44
                height: parent.height
                color: navItem.ListView.isCurrentItem ? Theme.primaryText : Theme.textColor
            }
            MouseArea {
                id: hit
                anchors.fill: parent
                hoverEnabled: true
                onClicked: Monitor.go(navItem.modelData)
            }
            SurfaceHint {
                owner: navItem
                showing: hit.containsMouse && nav.rail
                label: C.pages[navItem.index]
            }
        }
    }
    Rectangle {
        x: rail.x + rail.width + 10
        y: 58
        width: parent.width - x - 12
        height: parent.height - y - 12
        radius: 26
        color: Theme.surface
        Loader {
            id: body
            anchors.fill: parent
            anchors.margins: 15
            focus: true
            sourceComponent: desk.page === "overview" || desk.page === "studio" ? dashboard : desk.page === "processes" ? tasks : desk.page === "settings" || desk.page === "bench" ? options : details
            onLoaded: appear.restart()
            NumberAnimation {
                id: appear
                target: body
                property: "opacity"
                from: .6
                to: 1
                duration: Motion.effectsFast
            }
        }
        Rectangle {
            visible: desk.message !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 12
            width: Math.min(parent.width - 24, toast.implicitWidth + 30)
            height: 40
            radius: 20
            color: Theme.inverse
            AppLabel {
                id: toast
                anchors.centerIn: parent
                width: parent.width - 24
                text: desk.message
                elide: Text.ElideMiddle
                color: Theme.inverseInk
            }
            TapHandler {
                onTapped: desk.message = ""
            }
        }
    }
    Component {
        id: dashboard
        Dashboard {
            host: desk
        }
    }
    Component {
        id: details
        Details {
            host: desk
        }
    }
    Component {
        id: tasks
        Tasks {
            host: desk
        }
    }
    Component {
        id: options
        Options {
            host: desk
        }
    }
    Grip {
        sizing: true
        visible: enabled
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: 27
        height: 27
        AppLabel {
            anchors.centerIn: parent
            text: "◢"
            font.pixelSize: 13
            color: Theme.variant
        }
    }
}
