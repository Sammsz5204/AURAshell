pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.design
import "../../core/Geometry.js" as G

PanelWindow {
    id: strip
    contentItem.opacity: Startup.barOpacity
    property bool startupPainted: false
    Connections {
        target: Startup.waiting && !strip.startupPainted ? plate.Window.window : null
        function onFrameSwapped() {
            if (strip.lane && strip.lane === strip.packedLane)
                strip.startupPainted = true
        }
    }
    required property var host
    required property int index
    readonly property var lane: host.layout.lanes[index] || null
    readonly property var config: lane?.b || {}
    readonly property bool vertical: !!lane?.vertical
    readonly property bool separate: config.kind === "islands"
    readonly property var look: Object.assign({}, host.profile.look, config)
    readonly property int span: lane?.length || 1
    readonly property int inset: separate ? 0 : Math.min(Math.floor(span / 4), config.padding ?? (config.kind === "float" ? 10 : 4))
    // A Repeater may still be removing children when its count changes. Measure
    // once after all implicit sizes settle instead of reading a half-built row.
    property var slots: []
    property var packedLane: null
    function schedule() {
        Qt.callLater(repack);
    }
    function repack() {
        if (!lane || !groups)
            return;
        const a = [];
        for (let i = 0; i < groups.count; i++) {
            const g = groups.itemAt(i);
            if (!g)
                return;
            a.push({
                natural: g.natural,
                pos: g.group.pos,
                offset: g.group.offset
            });
        }
        slots = G.pack(a, span - 2 * inset, config.gap || 0);
        packedLane = lane;
    }
    onLaneChanged: {
        if (lane)
            schedule();
    }
    Component.onCompleted: schedule()
    readonly property var sources: {
        if (!lane || !visible || !slots.length || lane !== packedLane)
            return [];
        const base = vertical ? lane.y : lane.x;
        let result = [], names = [], centers = {}, motions = {};
        for (let i = 0; i < groups.count; i++) {
            const g = groups.itemAt(i);
            if (!g || !slots[i]?.length)
                continue;
            const start = base + inset + slots[i].start, end = start + slots[i].length;
            const info = g.info;
            names.push(...info.names);
            for (const key of info.names) {
                centers[key] = G.clamp(start + g.contentStart + info.centers[key] - g.scrollOffset,start,end);
                motions[key] = info.motions[key];
            }
            if (!separate)
                continue;
            let before = base, after = base + span;
            for (const r of slots)
                if (r.length) {
                    if (base + inset + r.start < start)
                        before = Math.max(before, base + inset + r.start + r.length + config.gap);
                    if (base + inset + r.start > start)
                        after = Math.min(after, base + inset + r.start - config.gap);
                }
            const pad = Math.floor((config.size - g.cross) / 2);
            result.push({
                kind: "island",
                e: lane.e,
                start,
                end,
                center: (start + end) / 2,
                before,
                after,
                outer: lane.inset + pad,
                inner: lane.inset + pad + g.cross,
                painted: g.ink.a > 0,
                modules: info.names,
                owner: g,
                ink: g.ink,
                cap: g.cap,
                centers,
                motions
            });
        }
        if (!separate) {
            const trim = plate.cap;
            result.push({
                kind: "continuous",
                e: lane.e,
                start: base + trim,
                end: base + span - trim,
                center: base + span / 2,
                outer: lane.inset,
                inner: lane.inset + config.size,
                painted: plate.color.a > 0,
                modules: names,
                ink: plate.color,
                centers,
                motions
            });
        }
        return result;
    }
    screen: host.screen
    readonly property bool direct: !!lane && host.directZone
    anchors.top: !direct || lane.e !== 2
    anchors.left: !direct || lane.e !== 1
    anchors.bottom: direct && lane.e !== 0
    anchors.right: direct && lane.e !== 3
    margins.left: anchors.left ? lane?.x || 0 : 0
    margins.top: anchors.top ? lane?.y || 0 : 0
    margins.right: anchors.right && lane ? Math.max(0,(screen?.width || 0)-lane.x-implicitWidth) : 0
    margins.bottom: anchors.bottom && lane ? Math.max(0,(screen?.height || 0)-lane.y-implicitHeight) : 0
    implicitWidth: vertical ? config.size : span
    implicitHeight: vertical ? span : config.size || 1
    visible: !!lane && !Notices.locked
    color: "transparent"
    WlrLayershell.namespace: "aura-bar"
    WlrLayershell.layer: WlrLayer.Top
    exclusionMode: direct ? ExclusionMode.Auto : ExclusionMode.Ignore
    mask: Region {
        id: hits
    }
    Plate {
        id: plate
        anchors.fill: parent
        visible: !strip.separate
        look: strip.look
        rounding: strip.config.kind === "float" ? strip.config.size / 2 : 0
    }
    HoverHandler {
        onHoveredChanged: strip.host.hover(strip, hovered)
    }
    Component.onDestruction: if (host)
        host.hover(strip, false)
    Repeater {
        id: groups
        model: strip.lane?.groups.length || 0
        BarIsland {
            id: islandItem
            onNaturalChanged: if (strip) strip.schedule()
            required property int index
            stripWindow: strip
            group: strip.lane?.groups[index] || {
                modules: []
            }
            slot: strip.slots[index] || {
                start: 0,
                length: 0
            }
            RoundHit {
                host: hits
                target: islandItem
                cap: islandItem.cap
            }
        }
    }
}
