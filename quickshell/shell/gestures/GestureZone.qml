pragma ComponentBehavior: Bound
import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.design
import "../../core/GesturePlan.js" as Plan
import "../../core/Geometry.js" as G

Item {
    id: zone
    required property var host
    required property var modelData
    readonly property var spec: modelData
    readonly property var screen: host.screen
    readonly property int edge: spec.edge
    readonly property bool sideways: edge%2===1
    readonly property var plan: Plan.plan(spec,screen?.width||1,screen?.height||1,host.layout.depth,host.sources)
    readonly property var outline: frame.outline
    readonly property var frame: Plan.pose(plan,Math.max(0,motion.value))
    // Allocate the full travel buffer on approach, keep it fixed through the
    // grab and shrink back to the actual band only after complete dismissal.
    readonly property bool resting: !motion.inside && !motion.held && !motion.dragging && !motion.goal && motion.value<=0
    readonly property var envelope: resting && spec.trigger!=="drag" ? spec.rect : plan.envelope
    readonly property var location: ({island:false})
    readonly property bool connected: !!plan.src && frame.depth>0
    readonly property real wing: connected?Math.min(16,frame.depth/3):0
    readonly property var caps: G.corners(frame.radius,connected?edge:-1)
    function tone(i) {
        const role=plan.stages[Math.max(0,i)].tone
        return role==="inherit"?Theme.low:Theme[role]
    }
    readonly property color ink: plan.src?.ink || Theme.mix(tone(frame.i-1),tone(frame.i),frame.f)
    readonly property alias controller: motion
    readonly property var pose: ({
        x:frame.rect.x-envelope.x,y:frame.rect.y-envelope.y,width:frame.rect.w,height:frame.rect.h,
        cap:frame.radius,opacity:Math.min(1,frame.depth/8),enabled:frame.depth>1
    })
    // SurfaceHost contract. Only a deliberate activation may offer the carrier.
    readonly property string surfaceKey: "gesture"
    readonly property string layerName: "qs-gesture-"+spec.id
    readonly property Item gestureInput: zone
    readonly property bool pinned: motion.pinned
    readonly property bool interactive: showingSurface && spec.collapse==="outside" && !host.launching
    readonly property bool holdGrab: false
    readonly property bool grabReady: !motion.dragging
    readonly property int duration: Motion.allowed("panels")?Motion.medium1:0
    readonly property bool spatial: true
    readonly property string handoffMode: host.profile.motion.handoff || "auto"
    readonly property bool showingSurface: requestedVisible && visible && Gestures.ready
    property bool requestedVisible: false
    property var successor: null
    property bool replaced: false
    property var display: null
    parent: display?.contentItem ?? null
    width: envelope.w
    height: envelope.h
    focus: showingSurface
    Keys.onEscapePressed: motion.cancel()
    function snapshot() {
        return {outline:zone.outline,rect:frame.rect,key:surfaceKey,output:host.output,anchor:plan.src,cap:pose.cap,ink,caps,wing,
            mode:handoffMode,pinned,opacity:pose.opacity,viewW:pose.width,viewH:pose.height,content:pose.opacity,edge}
    }
    function mount() {
        if(!display && screen && Gestures.ready)display=host.createHost(zone)
    }
    readonly property bool forwarding: !!successor && successor.trip?.source===zone && successor.blend<.54
    onForwardingChanged:if(!forwarding && replaced)Qt.callLater(rearm)
    function abandon() {
        motion.halt()
        Gestures.drop(zone)
        if(!forwarding)Qt.callLater(rearm)
    }
    function rearm() {
        motion.reset()
        successor=null;replaced=false
        mount()
    }
    function animateReveal(goal) {motion.settle(goal)}
    function dismiss() {
        motion.suppress=motion.inside;motion.settle(0)
        if(!motion.value){requestedVisible=false;Gestures.drop(zone)}
    }
    function claim(){
        if(!display || !Gestures.ready || Composition.offered(zone) || !Gestures.claim(zone))return false
        requestedVisible=true
        return true
    }
    function activate(number,explicitAction) {
        if(!number){dismiss();return}
        if(!claim())return
        motion.settle(number)
        if(explicitAction) {
            // Click-to-open begins at the current card, not an empty rectangle.
            if(frame.depth>1)commit(motion.goal)
            else commitAfterReveal=motion.goal
        }
    }
    property int commitAfterReveal:0
    function commit(number) {
        const stage=plan.stages[number-1]
        if(stage?.autoOpen)openPanel(stage.items[0].cap.route)
    }
    function openPanel(key) {
        if(!key || !showingSurface || host.profile.popups[key]?.style==="off" || Notices.locked)return
        if(Composition.panels.some(p=>p?.showingSurface && p.screen===screen && p.surfaceKey===key)){
            dismiss();return
        }
        Composition.depart(zone,[key],true)
        requestedVisible=false
        if(!Composition.offered(zone))motion.settle(0)
        if(key==="files")Files.open("",false,host.output)
        else if(key==="monitor")Monitor.open("overview","","",host.output)
        else if(key==="clipboard")Utilities.open(key)
        else if(key==="emoji")EmojiPickerState.open()
        else host.togglePanel(key)
    }
    Component.onCompleted: mount()
    Component.onDestruction: {
        Gestures.drop(zone)
        Composition.forget(zone)
        if(display && display.provider===zone) {
            display.provider=null
            display.destroy()
        }
    }
    GestureMotion {
        id: motion
        zone:parent.spec
        plan:parent.plan
        onRequest: (number,explicitAction)=>parent.activate(number,explicitAction)
        onReleased: number=>parent.commit(number)
        onValueChanged: if(parent.commitAfterReveal && goal===parent.commitAfterReveal && value>=.80){
            parent.commitAfterReveal=0
            parent.commit(goal)
        } else if(value<=0&&!dragging&&!goal){
            parent.commitAfterReveal=0
            parent.requestedVisible=false
            Gestures.drop(parent)
        }
        onGoalChanged: if(!goal&&!dragging&&!value){
            parent.requestedVisible=false
            Gestures.drop(parent)
        }
    }
    // The only idle input is this exact set of disjoint rectangles. The
    // growing surface contributes its own contour through SurfaceHost.
    Instantiator {
        model:zone.display?zone.spec.mask:[]
        delegate: Region {
            required property var modelData
            x:modelData.x-zone.envelope.x
            y:modelData.y-zone.envelope.y
            width:modelData.w;height:modelData.h
            Component.onCompleted: zone.display.hits.regions.push(this)
        }
    }
    // Hyprland can stop delivering motion as soon as a pressed pointer
    // leaves the initial QRegion, even before the drag threshold is met.
    // Keep only the current pull lane until release/cancel. No idle hit area.
    Instantiator {
        model:zone.display?1:0
        delegate:Region {
            readonly property bool live:background.direct || pull.active
            readonly property real across:background.direct?background.lane:
                (zone.sideways?pull.centroid.pressPosition.y:pull.centroid.pressPosition.x)
            readonly property int start:Math.max(0,Math.floor(across)-32)
            readonly property int span:Math.min(64,(zone.sideways?zone.height:zone.width)-start)
            x:zone.sideways?0:start
            y:zone.sideways?start:0
            width:live?(zone.sideways?zone.width:span):0
            height:live?(zone.sideways?span:zone.height):0
            Component.onCompleted:zone.display.hits.regions.push(this)
        }
    }
    Repeater {
        model:zone.spec.handle?zone.spec.mask:[]
        Rectangle {
            required property var modelData
            x:modelData.x-zone.envelope.x
            y:modelData.y-zone.envelope.y
            width:modelData.w;height:modelData.h
            color:Theme.primary
            opacity:hot.hovered?.92:.55
            radius:Math.min(width,height)/2
        }
    }
    readonly property int modifier: ({shift:Qt.ShiftModifier,ctrl:Qt.ControlModifier,super:Qt.MetaModifier})[spec.modifier]||0
    function permitted(mods) { return !modifier || !!(mods&modifier) }
    function approach(v) {
        const t=sideways?v.y:v.x
        return spec.approach==="any" || (spec.approach==="normal"?Plan.normal(edge,v.x,v.y)<0:spec.approach==="positive"?t>0:t<0)
    }
    HoverHandler {
        id:hot
        acceptedModifiers:zone.modifier||Qt.KeyboardModifierMask
        property point previous:Qt.point(0,0)
        property bool checking:false
        onHoveredChanged:{
            if(!hovered) {
                checking=false
                motion.exit()
                return
            }
            previous=point.position
            checking=!zone.approach(point.velocity)
            motion.enter(!checking)
        }
        onPointChanged: if(hovered) {
            const dx=point.position.x-previous.x,dy=point.position.y-previous.y
            if(checking && zone.approach({x:dx,y:dy})) {
                checking=false
                motion.enter(true)
            }
            if(Math.hypot(dx,dy)<zone.spec.hysteresis)return
            previous=point.position
            if(motion.goal && zone.spec.collapse==="idle")motion.watch()
        }
    }
    PointHandler {
        acceptedButtons:Qt.LeftButton
        onActiveChanged:motion.held=active
    }
    DragHandler {
        id:pull
        enabled:!background.direct && (zone.spec.trigger==="pull" || zone.spec.trigger==="drag")
        target:null
        acceptedButtons:Qt.LeftButton
        acceptedModifiers:zone.modifier||Qt.KeyboardModifierMask
        dragThreshold:zone.spec.activation
        xAxis.enabled:zone.sideways
        yAxis.enabled:!zone.sideways
        property point last: Qt.point(0,0)
        function update() {
            if (!active) return
            last=centroid.position
            motion.move(Plan.normal(zone.edge,activeTranslation.x,activeTranslation.y))
        }
        onActiveChanged: {
            if(active) {
                if(zone.claim()){
                    background.pulled=true
                    motion.begin()
                    update()
                }
            } else if(motion.dragging) {
                // A passive hover handler can lose its point during an
                // exclusive grab. Reconcile against the last delivered pointer
                // before starting any exit deadline.
                const r=zone.pose,slop=zone.spec.hysteresis
                motion.inside=hot.hovered || (last.x>=r.x-slop && last.x<=r.x+r.width+slop &&
                    last.y>=r.y-slop && last.y<=r.y+r.height+slop)
                const v=centroid.velocity
                motion.end(Plan.normal(zone.edge,v.x,v.y))
            }
        }
        onActiveTranslationChanged: update()
        onCanceled: if(motion.dragging)motion.cancel()
    }
    TapHandler {
        acceptedButtons:Qt.RightButton|Qt.MiddleButton
        onTapped:(point,button)=>{
            if(!zone.showingSurface)return
            if(button===Qt.MiddleButton)zone.dismiss()
            else motion.pinned=!motion.pinned
        }
    }
    MouseArea {
        anchors.fill:parent
        id:background
        property bool pulled:false
        // A bare band can be thinner than Qt's drag threshold. Accept the
        // press there before the pointer leaves the input region. Controls on
        // the revealed face still arbitrate axis intent via DragHandler.
        property bool direct:false
        property real lane:0
        property real downAt:0
        property real lastPosition:0
        property double stamp:0
        property real speed:0
        preventStealing:direct
        function normal(m){return Plan.normal(zone.edge,m.x,m.y)}
        onPressed:m=>{
            pulled=false
            lane=zone.sideways?m.y:m.x
            direct=!motion.goal && zone.permitted(m.modifiers) && ["pull","drag"].includes(zone.spec.trigger)
            if(!direct)return
            motion.held=true
            downAt=lastPosition=normal(m)
            stamp=Date.now();speed=0
        }
        onPositionChanged:m=>{
            if(!direct||!pressed)return
            const now=Date.now(),p=normal(m),d=p-downAt
            speed=.6*speed+.4*(p-lastPosition)*1000/Math.max(1,now-stamp)
            lastPosition=p;stamp=now
            if(!pulled && d>=zone.spec.activation && zone.claim()){
                pulled=true;motion.begin()
            }
            if(pulled)motion.move(d)
        }
        onReleased:m=>{
            if(!direct)return
            if(pulled && motion.dragging){
                const b=zone.pose
                motion.inside=hot.hovered || (m.x>=b.x && m.y>=b.y && m.x<=b.x+b.width && m.y<=b.y+b.height)
                motion.end(Date.now()-stamp>70?0:speed)
            }
            direct=false;motion.held=false
        }
        onCanceled:{
            if(direct && motion.dragging)motion.cancel()
            direct=false;motion.held=false
        }
        z:-2
        onClicked:mouse=>{
            if(pulled || !zone.permitted(mouse.modifiers))return
            if(motion.goal)zone.dismiss()
            else if(["pull","click"].includes(zone.spec.trigger))zone.activate(zone.spec.clickStage,true)
        }
    }
    WheelHandler {
        target:null
        acceptedModifiers:zone.modifier||Qt.KeyboardModifierMask
        enabled:zone.spec.scroll!=="none"
        onWheel:event=>{
            if(!event.angleDelta.y)return
            const d=event.angleDelta.y>0?1:-1
            switch(zone.spec.scroll) {
            case "volume": Audio.step(d);break
            case "media": MediaSession.act(d>0?"next":"prev");break
            case "workspace": Hyprland.dispatch("hl.dsp.focus({workspace="+Math.max(1,zone.host.ws+d)+"})");break
            case "stage": zone.activate(Math.max(0,motion.goal+d),false);break
            }
            motion.watch()
        }
    }
    Loader {
        parent:zone.forwarding?zone.successor.outgoingSlot:(zone.display?.slot ?? null)
        active:!!parent && zone.frame.depth>0
        anchors.fill:parent
        sourceComponent: GestureContent { owner:zone }
    }
}
