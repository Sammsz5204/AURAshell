import qs.core
import qs.design
import QtQuick
import QtQuick.Controls

Rectangle {
    id: root
    required property string icon
    required property string label
    required property var value
    property string unit: "%"
    property color accent: Theme.primary
    readonly property string reading: value == null ? "—" : value + unit
    implicitWidth: content.width + 12
    implicitHeight: 26
    radius: 8
    color: hover.hovered ? Theme.high : "transparent"
    Row {
        id: content
        anchors.centerIn: parent
        spacing: 5
        Text {
            text: root.icon
            color: root.value >= 90 ? Theme.error : root.accent
            font.family: Theme.mono
            font.pixelSize: 15
        }
        GlyphLabel {
            scope: "metrics"
            height: root.height - 4
            text: root.reading
            color: Theme.textColor
            font.family: Theme.mono
            font.pixelSize: 12
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    Rectangle {
        x: 6; y: parent.height - 1; width: parent.width - 12; height: 2; radius: 1; color: Theme.high
        Rectangle { width: parent.width * Math.max(0,Math.min(100,root.value ?? 0))/100; height: 2; radius: 1; color: root.accent }
    }
    HoverHandler {
        id: hover
    }
    SurfaceHint { owner: root; showing: hover.hovered; label: root.label + " · " + root.reading }
}
