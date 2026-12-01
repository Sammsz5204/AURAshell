import QtQuick

Rectangle {
    id: face
    property bool first: true
    property bool last: true
    property bool vertical: false
    property bool selected: false
    property bool pressed: false
    property real outer: Math.min(height / 2, 20)
    property real inner: pressed ? 3 : selected ? Math.min(outer, 10) : Theme.joined
    property real cap: pressed ? Math.min(outer, 11) : outer
    topLeftRadius: first ? cap : inner
    topRightRadius: (vertical ? first : last) ? cap : inner
    bottomLeftRadius: (vertical ? last : first) ? cap : inner
    bottomRightRadius: last ? cap : inner
    Behavior on inner {
        PanelSpring {}
    }
    Behavior on cap {
        PanelSpring {}
    }
    Behavior on color {
        ColorAnimation {
            duration: Motion.effectsFast
        }
    }
}
