import qs.core
import QtQuick

Rectangle {
    id: face
    property bool first: true
    property bool last: true
    property bool vertical: false
    property bool selected: false
    property bool pressed: false
    property real outer: Math.min(height / 2, 20)
    property real inner: pressed ? 3 : selected ? Math.min(height / 2, outer) : Theme.joined
    property real cap: pressed ? Math.min(outer, 10) : selected ? Math.min(height / 2,outer+8) : outer
    topLeftRadius: first ? cap : inner
    topRightRadius: (vertical ? first : last) ? cap : inner
    bottomLeftRadius: (vertical ? last : first) ? cap : inner
    bottomRightRadius: last ? cap : inner
    Behavior on inner {
        enabled:face.visible && Motion.allowed("selections")
        PanelSpring {}
    }
    Behavior on cap {
        enabled:face.visible && Motion.allowed("selections")
        PanelSpring {}
    }
    Behavior on color {
        ColorAnimation {
            duration: Motion.allowed("selections") ? Motion.effectsFast : 0
        }
    }
}
