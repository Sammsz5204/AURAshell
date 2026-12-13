import QtQuick
import qs.core
import qs.design
import "../../core/GesturePlan.js" as Plan

// A single clock owns progress. A pull samples its current value, stops the
// autonomous animation and updates it synchronously until release.
Item {
    id: motion
    required property var zone
    required property var plan
    property real value: 0
    property int goal: 0
    property bool pinned: false
    property bool dragging: false
    property real origin: 0
    property int start: 0
    property bool inside: false
    property bool held: false
    property bool suppress: false
    property bool autonomous: spring.running || ease.running
    readonly property string phase: dragging?"dragging":dwell.running?"pending":autonomous?(goal<value?"collapsing":"settling"):
        !value?"hidden":pinned?"pinned":goal>1?"expanded":"revealed"
    signal request(int number, bool explicitAction)
    signal released(int number)
    function reset() {
        halt()
        pinned=false;dragging=false;inside=false;held=false;suppress=false
        goal=0;value=0
    }
    function halt() {
        spring.stop();ease.stop();dwell.stop();leave.stop();idle.stop()
    }
    function settle(number) {
        halt()
        dragging=false
        goal=Math.max(0,Math.min(plan.stages.length,number))
        if(!goal)pinned=false
        if(!Motion.allowed("panels")||zone.animation==="instant"||Math.abs(goal-value)<.001)value=goal
        else {
            const a=zone.animation==="spring"?spring:ease
            a.to=goal;a.start()
        }
        watch()
    }
    function watch() {
        idle.stop();leave.stop()
        if(dragging||held||!goal||pinned)return
        if(zone.collapse==="idle")idle.restart()
        else if(!inside && (zone.collapse==="exit" || zone.collapse==="compact"&&goal>1))leave.restart()
    }
    function enter(accept) {
        inside=true;leave.stop()
        if(!suppress && !goal && !dragging && accept && ["hover","pull"].includes(zone.trigger)){
            if(zone.dwell)dwell.restart()
            else request(1,false)
        }
    }
    function exit() {
        inside=false;suppress=false;dwell.stop()
        watch()
    }
    function begin() {
        halt()
        start=goal
        origin=Plan.distance(plan,Math.min(value,plan.stages.length))
        dragging=true
    }
    function move(delta) {
        if(dragging)value=Plan.progress(plan,origin+delta,Motion.reduced?0:zone.resistance)
    }
    function end(speed) {
        if(!dragging)return
        const next=Plan.snap(plan,zone,value,start,speed)
        if(!next)suppress=inside
        settle(next)
        if(!next&&!value)request(0,false)
        released(next)
    }
    function cancel() {suppress=inside;settle(dragging?start:0);if(!goal&&!value)request(0,false)}
    onHeldChanged: watch()
    onPinnedChanged: watch()
    Timer { id:dwell;interval:motion.zone.dwell;onTriggered:if(motion.inside&&!motion.held)motion.request(1,false) }
    Timer { id:leave;interval:motion.zone.exit+Math.min(120,motion.zone.hysteresis*6);onTriggered:motion.settle(motion.zone.collapse==="compact"?1:0) }
    Timer { id:idle;interval:motion.zone.timeout;onTriggered:motion.settle(0) }
    PanelSpring {
        id:spring
        target:motion; property:"value";epsilon:.006
        spring:Motion.spatialFast.spring*motion.zone.stiffness/100
        damping:Math.min(1,Motion.spatialDefault.damping*motion.zone.damping/100)
    }
    NumberAnimation {id:ease;target:motion;property:"value";duration:Motion.medium1;easing.type:Easing.OutCubic}
}
