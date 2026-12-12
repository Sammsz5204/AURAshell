pragma ComponentBehavior: Bound
import qs.core
import qs.design
import qs.shell.lock
import QtQuick
import Quickshell
import "../../core/DesktopLayout.js" as Desktop

Item {
    id: canvas
    required property var layout
    property bool preview: false
    property bool sampleData: preview
    property bool editing: false
    property bool guides: false
    property bool light: false
    property bool mediaPresent: true
    property string selected: ""
    property string monitorName: ""
    property var inputRegion: null
    signal select(string key)
    signal place(string key, int x, int y, int w, int h)
    readonly property var modules: !visible ? [] : layout.modules.filter(m => preview || (m.enabled && (!m.monitor || m.monitor===monitorName)))
    readonly property bool media: modules.some(m => ["media","spectrum"].includes(m.type))
    MediaWatch { active: !canvas.sampleData && canvas.media }
    DataLease { key:"spectra"; active: !canvas.sampleData && canvas.modules.some(m=>m.type==="spectrum") }
    DataLease { key:"climates"; active: !canvas.sampleData && canvas.modules.some(m=>m.type==="weather") }
    DataLease { key:"networks"; active: !canvas.sampleData && canvas.modules.some(m=>m.type==="status") }
    SystemClock {
        id: clock
        precision: canvas.modules.some(m=>m.type==="clock" && m.seconds) ? SystemClock.Seconds : SystemClock.Minutes
    }
    Repeater {
        model: canvas.modules.length
        Item {
            id: slot
            required property int index
            readonly property var m: canvas.modules[index]
            property bool positioned:false
            Component.onCompleted:Qt.callLater(()=>positioned=true)
            readonly property bool chosen: canvas.editing && canvas.selected===m.id
            visible: canvas.preview || !(m.type==="media" && m.hideEmpty && !MediaSession.available)
            x: (m.x + (drag.resizing?0:drag.dx))*canvas.width/1000
            y: (m.y + (drag.resizing?0:drag.dy))*canvas.height/1000
            width: (m.w + (drag.resizing?drag.dx:0))*canvas.width/1000
            height: (m.h + (drag.resizing?drag.dy:0))*canvas.height/1000
            Behavior on x {enabled:slot.positioned && !canvas.editing && Motion.allowed("widgets");PanelSpring {}}
            Behavior on y {enabled:slot.positioned && !canvas.editing && Motion.allowed("widgets");PanelSpring {}}
            LockWidget {
                anchors.fill: parent
                desktop:true
                module:slot.m
                moment:clock.date
                layoutShape:canvas.layout.shapeStyle || ({})
                preview:canvas.sampleData
                mediaPresent:canvas.mediaPresent
                reduced:!Motion.allowed("widgets")
                light:canvas.light
                inputRegion:canvas.inputRegion
            }
            MouseArea {
                id: stats
                anchors.fill:parent
                visible:slot.m.type==="system" && !canvas.preview && !canvas.editing
                cursorShape:Qt.PointingHandCursor
                onClicked:Monitor.open(["overview","cpu","memory","sensors","storage","system"][slot.m.metric]||"overview","","",canvas.monitorName)
            }
            DesktopHit {host:canvas.inputRegion;target:stats}
            Rectangle {
                visible: slot.chosen
                anchors.fill: parent
                color:"transparent"; radius:8
                border.color:Theme.primary; border.width:3
                Rectangle { anchors.right:parent.right;anchors.bottom:parent.bottom;width:32;height:32;radius:8;color:Theme.primary }
            }
            MouseArea {
                id: drag
                anchors.fill: parent
                visible:canvas.editing
                preventStealing:true
                property point start
                property int dx:0
                property int dy:0
                property bool resizing:false
                onPressed: mouse=>{
                    resizing=slot.chosen && mouse.x>width-48 && mouse.y>height-48
                    start=mapToItem(canvas,mouse.x,mouse.y)
                    canvas.select(slot.m.id)
                }
                onPositionChanged: mouse=>{
                    if(!pressed || slot.m.locked)return
                    const p=mapToItem(canvas,mouse.x,mouse.y),m=slot.m
                    const step=canvas.layout.snap?canvas.layout.gridStep:1
                    const next=(base,delta,min,max)=>Math.min(max,Math.max(min,Math.round((base+delta)/step)*step))-base
                    dx=next(resizing?m.w:m.x,(p.x-start.x)*1000/canvas.width,resizing?36:0,resizing?1000-m.x:1000-m.w)
                    dy=next(resizing?m.h:m.y,(p.y-start.y)*1000/canvas.height,resizing?36:0,resizing?1000-m.y:1000-m.h)
                }
                onReleased:{
                    const m=slot.m
                    if(dx || dy)canvas.place(m.id,m.x+(resizing?0:dx),m.y+(resizing?0:dy),m.w+(resizing?dx:0),m.h+(resizing?dy:0))
                    dx=0;dy=0
                }
                onCanceled:{dx=0;dy=0}
            }
        }
    }
    Canvas {
        anchors.fill:parent
        visible:canvas.guides && canvas.editing
        property int step:canvas.layout.gridStep
        onStepChanged:requestPaint()
        onVisibleChanged: if(visible)requestPaint()
        onPaint:{
            const c=getContext("2d"); c.reset();c.strokeStyle=Qt.alpha(Theme.variant,.25);c.lineWidth=1;c.beginPath()
            for(let n=step;n<1000;n+=step){const x=width*n/1000,y=height*n/1000;c.moveTo(x,0);c.lineTo(x,height);c.moveTo(0,y);c.lineTo(width,y)}
            c.stroke()
        }
    }
}
