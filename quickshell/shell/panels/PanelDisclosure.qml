import qs.core
import QtQuick

Item {
    id: reveal
    required property bool open
    required property Component content
    property string motionGroup: "panels"
    property real fraction: open ? 1 : 0
    Behavior on fraction {
        NumberAnimation {
            duration: Motion.allowed(reveal.motionGroup) ? Motion.effectsDefault : 0
            easing.type: Easing.OutCubic
        }
    }
    implicitHeight: Math.ceil(body.implicitHeight * fraction)
    visible: open || fraction > 0
    enabled: open
    clip: fraction < 1
    Loader {
        id: body
        width: parent.width
        active: reveal.visible
        sourceComponent: reveal.content
        opacity: reveal.fraction
        y: -4 * (1 - reveal.fraction)
    }
}
