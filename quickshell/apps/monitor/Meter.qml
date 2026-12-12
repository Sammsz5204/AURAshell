pragma ComponentBehavior: Bound
import QtQuick
import qs.core
import qs.design
import "Catalog.js" as C

Rectangle {
    id: card
    required property var host
    required property var spec
    property bool editing: false
    property bool selected: false
    property bool clickable: true
    property bool inView: true
    readonly property string metric: spec.key
    readonly property var meta: C.meta(metric, host.readings.sensors, host.prefs.labels)
    readonly property var other: C.info[spec.pair]
    readonly property color accent: [Theme.primary, Theme.tertiary, Theme.secondary, Theme.textColor][spec.color]
    readonly property color second: spec.color === 1 ? Theme.primary : Theme.tertiary
    readonly property int span: spec.span || host.prefs.window
    readonly property bool dial: spec.graph === 4 || spec.graph === 5
    readonly property bool wide: width >= 215
    readonly property bool tall: height >= 150
    readonly property bool hero: metric === "cpu" && tall
    readonly property real raw: host.readings[metric] ?? NaN
    property real value: raw
    Behavior on value {
        enabled: card.spec.animate && card.inView && !card.host.paused && !Motion.reduced && isFinite(card.value) && isFinite(card.raw)
        NumberAnimation {
            duration: Motion.duration(84)
            easing.type: Easing.OutCubic
        }
    }
    radius: Math.min(spec.radius, height / 2)
    topLeftRadius: spec.shape === 1 ? 6 : radius
    bottomRightRadius: spec.shape === 1 ? 6 : radius
    topRightRadius: spec.shape === 2 ? height * .42 : radius
    color: Qt.alpha(Theme.mix(Theme.high, accent, (hero ? .14 : .035) + (hover.hovered ? .07 : 0)), spec.alpha / 100)
    border.width: selected ? 2 : 0
    border.color: Theme.primary
    HoverHandler {
        id: hover
        enabled: card.clickable && !card.editing
    }
    TapHandler {
        enabled: card.clickable && !card.editing
        onTapped: Monitor.go(card.meta[3])
    }
    AppLabel {
        id: title
        x: 15
        y: card.tall ? 14 : 8
        width: parent.width - 30 - (card.dial && card.wide ? plot.width : card.wide && !card.tall ? 104 : 0)
        text: card.spec.label || card.meta[0]
        font.pixelSize: card.tall ? 16 : 13
        font.weight: Font.DemiBold
    }
    AppLabel {
        id: number
        x: 15
        y: title.y + title.height + 1
        width: parent.width - x - 10 - (card.dial && card.wide ? plot.width : 0)
        font.family: card.spec.mono ? Theme.mono : Theme.sans
        font.pixelSize: Math.min(card.tall ? 60 : 31, Math.round(card.spec.font * (card.tall ? 1.65 : .87)))
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 12
        font.weight: Font.DemiBold
        color: card.accent
        text: C.fmt(card.value, card.meta[1], card.spec.precision)
    }
    AppLabel {
        visible: card.spec.graph === 9
        x: number.x + number.contentWidth + 10
        y: number.y
        height: number.height
        width: Math.max(0, parent.width - x - 10)
        text: (card.other?.[0] || "") + " " + C.fmt(card.host.readings[card.spec.pair], card.meta[1], card.spec.precision)
        color: card.second
        font.pixelSize: 13
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 10
    }
    AppLabel {
        id: foot
        visible: card.tall && !card.dial && card.spec.graph !== 6
        x: 15
        y: parent.height - height - 11
        width: parent.width - 30
        color: Theme.variant
        font.pixelSize: 11
        text: card.spec.graph === 8 ? "Uso por CPU lógica" : card.spec.graph === 3 ? "Distribuição · " + card.span + " s" : card.span + " s     ·     0 – " + C.fmt(plot.ceiling, card.meta[1], plot.ceiling < 1 ? 2 : plot.ceiling === 100 ? 0 : 1)
    }
    AppLabel {
        visible: card.tall && card.wide && card.dial && card.metric === "memory"
        x: 16
        y: number.y + number.height + 10
        width: Math.max(0, plot.x - x - 3)
        font.pixelSize: 13
        text: C.fmt(card.host.readings.ramUsed / 1024, "GiB", 2) + " em uso\n" + C.fmt(card.host.readings.ramTotal / 1024, "GiB", 2) + " visíveis"
        color: Theme.variant
    }
    AppLabel {
        visible: card.wide && !card.tall && !card.dial && card.spec.graph !== 6 && card.spec.graph !== 8
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 9
        font.pixelSize: 11
        color: Theme.variant
        text: "↑ " + C.fmt(plot.ceiling, card.meta[1], plot.ceiling < 1 ? 2 : plot.ceiling === 100 ? 0 : 1)
    }
    Canvas {
        id: plot
        visible: card.spec.graph !== 6 && card.inView
        onVisibleChanged: if (visible)
            requestPaint()
        readonly property bool side: card.dial && card.wide
        width: side ? Math.min(parent.height - 26, parent.width * .44) : parent.width - 28
        height: side ? width : Math.max(10, parent.height - number.y - number.height - (foot.visible ? 35 : 12))
        x: side ? parent.width - width - 14 : 14
        y: side ? (parent.height - height) / 2 : number.y + number.height + 2
        property real ceiling: 100
        property double stamp: 0
        property int tick: card.host.revision
        onTickChanged: {
            const t = card.host.history[card.metric]?.slice(-1)[0]?.[0];
            if (!visible || !card.host.active || !t || (t - stamp) < (card.spec.rate || card.host.prefs.rate) * .88)
                return;
            stamp = t;
            requestPaint();
        }
        Connections {
            target: card
            function onSpecChanged() {
                plot.requestPaint();
            }
            function onSpanChanged() {
                plot.requestPaint();
            }
            function onAccentChanged() {
                plot.requestPaint();
            }
        }
        onPaint: {
            if (!available || !visible || !card.host.active)
                return;
            const start = Date.now(), ctx = getContext("2d"), w = width, h = height, g = card.spec.graph;
            ctx.reset();
            ctx.clearRect(0, 0, w, h);
            const cutoff = card.host.last - card.span * 1000;
            const duration = card.span * 1000;
            const series = k => {
                const points = card.host.history[k] || [], rows = [];
                const interval = card.spec.rate || card.host.prefs.rate;
                // Never draw a line across an unobserved period or a missing reading.
                for (let i = points.length - 1; i >= 0; i--) {
                    const p = points[i];
                    if (p[0] < cutoff)
                        break;
                    if (p[1] == null) {
                        if (rows.length) rows[rows.length-1][2] = true;
                        continue;
                    }
                    const next = rows[rows.length - 1];
                    if (!next || next[0] - p[0] >= interval * .87) {
                        if (next && next[0] - p[0] > interval * 2.5) next[2] = true;
                        rows.push([p[0],p[1],false]);
                    }
                }
                return rows.reverse();
            };
            const a = series(card.metric), b = g === 9 ? series(card.spec.pair) : [];
            let cap = card.meta[1] === "%" && !["procCpu", "auraCpu"].includes(card.metric) ? 100 : 0;
            if (!cap) {
                for (const row of a.concat(b))
                    cap = Math.max(cap, row[1]);
                cap = Math.max(card.meta[1] === "°C" || card.meta[1] === "%" ? 100 : .01, Math.ceil(cap * 110) / 100);
            }
            ceiling = cap;
            const x = p => 3 + (p[0] - cutoff) * (w - 6) / duration, y = p => h - 3 - (h - 6) * Math.max(0, Math.min(1, p[1] / cap));
            const muted = Qt.alpha(card.accent, .16);
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            if (card.dial) {
                const radius = Math.min(w, h) * .414, offset = g === 4 ? -Math.PI / 2 : 2.36, arc = g === 4 ? 2 * Math.PI : 4.70;
                ctx.lineWidth = Math.max(2, radius * .26);
                function ring(f, c) {
                    if (f <= 0)
                        return;
                    ctx.strokeStyle = c;
                    ctx.beginPath();
                    ctx.arc(w / 2, h / 2, radius, offset, offset + arc * f, false);
                    ctx.stroke();
                }
                ring(1, muted);
                if (a.length && isFinite(card.raw))
                    ring(Math.max(0, Math.min(1, a[a.length - 1][1] / cap)), card.accent);
            } else if (g === 8 || g === 3 || g === 2) {
                let bins = card.host.readings.cores || [], max = 100;
                if (g === 3) {
                    bins = Array(14).fill(0);
                    for (const p of a)
                        bins[Math.max(0, Math.min(13, Math.floor(14 * p[1] / cap)))]++;
                    max = Math.max(1, ...bins);
                } else if (g === 2) {
                    bins = a.map(p => p[1]);
                    max = cap;
                }
                const step = w / Math.max(1, bins.length);
                ctx.lineWidth = Math.max(.75, Math.min(16, step * .63));
                const edge = ctx.lineWidth / 2;
                bins.forEach((v, i) => {
                    const bx = (i + .5) * step;
                    function bar(value, c) {
                        ctx.strokeStyle = c;
                        ctx.beginPath();
                        ctx.moveTo(bx, h - edge);
                        ctx.lineTo(bx, h - edge - Math.max(0, h - 2 * edge) * value / max);
                        ctx.stroke();
                    }
                    bar(max, muted);
                    if (v > 0)
                        bar(v, card.accent);
                });
            } else {
                ctx.fillStyle = muted;
                for (let i = 0; i <= (card.tall ? 2 : 0); i++)
                    ctx.fillRect(0, Math.round(h - 3 - i * (h - 6) / 2), w, 1);
                function line(points, color) {
                    if (!points.length)
                        return;
                    ctx.strokeStyle = color;
                    ctx.lineWidth = g === 7 ? 2 : 3;
                    ctx.beginPath();
                    ctx.moveTo(x(points[0]), y(points[0]));
                    for (const p of points)
                        ctx.lineTo(x(p), y(p));
                    ctx.stroke();
                    const end = points[points.length - 1];
                    if (g === 0) {
                        ctx.lineTo(x(end), h);
                        ctx.lineTo(x(points[0]), h);
                        ctx.closePath();
                        ctx.fillStyle = Qt.alpha(color, .15);
                        ctx.fill();
                    }
                    ctx.beginPath();
                    ctx.arc(x(end), y(end), 2.8, 0, Math.PI * 2);
                    ctx.fillStyle = color;
                    ctx.fill();
                }
                function segments(points, color) {
                    let first = 0;
                    for (let i=1; i<points.length; ++i) {
                        if (!points[i][2]) continue;
                        line(points.slice(first,i), color);
                        first=i;
                    }
                    line(first ? points.slice(first) : points, color);
                }
                segments(a, card.accent);
                segments(b, card.second);
            }
            card.host.paintMs += Date.now() - start;
            card.host.paints++;
        }
    }
}
