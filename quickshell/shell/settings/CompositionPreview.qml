pragma ComponentBehavior: Bound
import QtQuick
import qs.design
import qs.core
import "../../core/Geometry.js" as G

Rectangle {
    id: preview
    required property var editor
    readonly property var draft: editor.draft
    readonly property var scene: G.plan(draft, editor.monitor || Composition.focused, 1920, 1080, 1, false, true)
    readonly property real sx: width / 1920
    readonly property real sy: height / 1080
    readonly property var motion: editor.currentMotion
    readonly property string chosen: editor.cat.surfaces[editor.popup] || "center"
    readonly property string target: chosen === "center" ? "settings" : chosen
    readonly property var sources: {
        const rows = []
        for (let i=0; i<rails.count; ++i) {
            const item=rails.itemAt(i)
            if (!item) continue
            const l=item.lane, axis=l.vertical ? sy : sx, base=l.vertical ? l.y : l.x
            const end=base+l.length, names=[], centers={}
            for (let j=0;j<l.groups.length;j++) {
                const bounds=item.boxes[j], g=l.groups[j]
                if (!bounds?.length) continue
                const start=base+bounds.start/axis, stop=start+bounds.length/axis
                const modules=g.modules.map(m=>m.type)
                modules.forEach((key,k)=>centers[key]=start+(k+.5)*(stop-start)/modules.length)
                names.push(...modules)
                if (l.b.kind==="islands") rows.push({kind:"island",modules,e:l.e,start,end:stop,
                    center:(start+stop)/2,centers,before:base,after:end,outer:l.inset,
                    inner:l.inset+l.b.size,painted:g.alpha!==0 && g.tone!=="transparent"})
            }
            if (l.b?.kind && l.b.kind!=="islands") rows.push({kind:"continuous",modules:names,e:l.e,
                start:base,end,center:base+l.length/2,centers,outer:l.inset,inner:l.inset+l.b.size,
                painted:item.color.a>0})
        }
        for (let e=0;e<4;e++) {
            const n=scene.frames[e]
            if (n && n===scene.depth[e] && draft.frame[e].alpha!==0 && draft.frame[e].tone!=="transparent")
                rows.push({kind:"continuous",e,start:0,end:e%2?1080:1920,modules:[],outer:0,inner:n,painted:true})
        }
        return rows
    }
    function resolve(key) {
        const big=["files","monitor","settings","games"].includes(key)
        const w=key==="volume"?246:big?1100:key==="launcher"?780:430
        const h=key==="volume"?54:big?730:key==="media"?212:520
        return G.place(draft.popups[key],1920,1080,w,h,big?410:1910-w,scene.depth[0]+6,scene,sources,[])
    }
    property bool expanded: false
    property real play: expanded ? 1 : 0
    Behavior on play {
        NumberAnimation {
            duration: Motion.allowed("panels") && preview.motion.shape ? Motion.duration(preview.motion.duration) : 0
        }
    }
    color: Theme.base
    clip: true
    radius: 12
    Rectangle {
        width: parent.width * .72
        height: width
        radius: width / 2
        x: parent.width * .38
        y: -height * .67
        color: Theme.secondaryContainer
        opacity: .27
    }
    Repeater {
        model: 4
        Rectangle {
            required property int index
            readonly property var f: preview.draft.frame[index]
            readonly property real depth: preview.scene.frames[index]
            x: index === 1 ? preview.width - width : 0
            y: index === 2 ? preview.height - height : 0
            width: index % 2 ? depth * preview.sx : preview.width
            height: index % 2 ? preview.height : depth * preview.sy
            color: Composition.color(f.tone || "high", f.alpha)
        }
    }
    Repeater {
        model: preview.editor.snap ? 3 : 0
        Rectangle {
            required property int index
            width: 1
            height: preview.height
            x: Math.round((preview.width - 1) * index / 2)
            color: Theme.primary
            opacity: .26
        }
    }
    Repeater {
        id: rails
        model: preview.scene.lanes.length
        Plate {
            id: rail
            required property int index
            readonly property var lane: preview.scene.lanes[index] || ({vertical:false,x:0,y:0,length:0,index:-1,groups:[],b:{size:0}})
            readonly property bool vertical: lane.vertical
            readonly property real span: vertical ? height : width
            readonly property var boxes: G.pack(lane.groups.map(g => ({
                        pos: g.pos,
                        offset: g.offset * (vertical ? preview.sy : preview.sx),
                        natural: g.length ? g.length * (vertical ? preview.sy : preview.sx) : Math.min(span * .38, 28 + g.modules.length * 16)
                    })), span, 3)
            x: lane.x * preview.sx
            y: lane.y * preview.sy
            width: (vertical ? lane.b.size : lane.length) * preview.sx
            height: (vertical ? lane.length : lane.b.size) * preview.sy
            look: lane.b.kind === "islands" ? {
                tone: "transparent"
            } : lane.b
            fallback: "high"
            rounding: lane.b.kind === "float" ? 15 : 0
            Repeater {
                model: rail.lane.groups.length
                Plate {
                    id: chip
                    required property int index
                    readonly property var group: rail.lane.groups[index] || ({modules:[]})
                    readonly property var rect: rail.boxes[index] || ({start:0,length:0})
                    width: rail.vertical ? rail.width : rect.length
                    height: rail.vertical ? rect.length : rail.height
                    x: rail.vertical ? 0 : rect.start
                    y: rail.vertical ? rect.start : 0
                    look: group
                    fallback: rail.lane.b.kind === "islands" ? "high" : "surface"
                    border.width: preview.editor.bi === rail.lane.index && preview.editor.gi === index ? 2 : 0
                    border.color: Theme.primary
                    Grid {
                        anchors.centerIn: parent
                        columns: rail.vertical ? 1 : 24
                        spacing: 2
                        Repeater {
                            model: chip.group.modules.length
                            Rectangle {
                                required property int index
                                width: rail.vertical ? 6 : Math.max(1, Math.min(11, (chip.width - 14) / Math.max(1,chip.group.modules.length) - 2))
                                height: rail.vertical ? Math.max(1, Math.min(10, (chip.height - 14) / Math.max(1,chip.group.modules.length) - 2)) : 6
                                radius: 4
                                color: index === preview.editor.mi ? Theme.tertiary : Theme.secondary
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.SizeAllCursor
                        property real start
                        property real initial
                        function position(p) {
                            const pt = mapToItem(rail, p.x, p.y);
                            return rail.vertical ? pt.y : pt.x;
                        }
                        onPressed: p => {
                            preview.editor.select(rail.lane.index, chip.index, 1);
                            start = position(p);
                            initial = chip.group.pos;
                            preview.editor.record();
                        }
                        onPositionChanged: p => {
                            if (!pressed)
                                return;
                            let v = Math.round(initial + (position(p) - start) * 100 / Math.max(1, rail.span - chip.rect.length));
                            if (preview.editor.snap && Math.abs(v % 50) < 4)
                                v = Math.round(v / 50) * 50;
                            preview.editor.write("pos", G.clamp(v, 0, 100), false);
                        }
                    }
                    Rectangle {
                        width: rail.vertical ? parent.width : 7
                        height: rail.vertical ? 7 : parent.height
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        color: Theme.primary
                        radius: 4
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: rail.vertical ? Qt.SizeVerCursor : Qt.SizeHorCursor
                            property real start
                            property real length
                            onPressed: p => {
                                preview.editor.select(rail.lane.index, chip.index, 1);
                                start = rail.vertical ? p.y : p.x;
                                length = chip.rect.length;
                                preview.editor.record();
                            }
                            onPositionChanged: p => {
                                if (!pressed)
                                    return;
                                const pt = mapToItem(chip, p.x, p.y);
                                preview.editor.write("length", Math.max(32, Math.round((rail.vertical ? pt.y : pt.x) / (rail.vertical ? preview.sy : preview.sx))), false);
                            }
                        }
                    }
                }
            }
        }
    }
    Rectangle {
        id: demo
        readonly property var a: preview.resolve("center")
        readonly property var b: preview.resolve(preview.target)
        readonly property real progress: G.clamp(G.curve(preview.motion,preview.play),0,1)
        readonly property real t: preview.editor.volumePopup ? 1-progress : progress
        readonly property bool separate: !G.canMorph({rect:a.body},{rect:b.body},preview.motion.handoff,true)
        readonly property var rect: G.rectAt(a.body,b.body,separate ? (t<.5?0:1) : t)
        readonly property var anchor: t===0 ? a.source : t===1 || G.sameParent(a.source,b.source) ? b.source : null
        readonly property var corners: G.corners(Math.min(15,width/2,height/2),anchor?.kind==="continuous" ? anchor.e : -1,null,1)
        x: rect.x * preview.sx
        y: rect.y * preview.sy
        width: rect.w * preview.sx
        height: rect.h * preview.sy
        topLeftRadius: corners[0]
        topRightRadius: corners[1]
        bottomRightRadius: corners[2]
        bottomLeftRadius: corners[3]
        opacity: separate ? Math.abs(1-2*t) : 1
        color: Theme.primaryContainer
        Text {
            anchors.centerIn: parent
            width: Math.max(1,parent.width-10)
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            color: Theme.primaryText
            font.family: Theme.sans
            font.bold: true
            font.pixelSize: preview.target === "volume" && demo.t > .9 ? Math.max(8,Math.min(12,parent.height-2)) : 13
            text: demo.t > preview.motion.reveal/100 ? preview.editor.panels[preview.editor.cat.surfaces.indexOf(preview.target)] : "▶ Testar"
        }
        TapHandler { onTapped: preview.expanded = !preview.expanded }
    }
}
