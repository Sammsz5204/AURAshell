import qs.core
import qs.design
import QtQuick
import QtQuick.Controls

Rectangle {
    id: root
    required property string icon
    required property string label
    required property var value
    required property string destination
    TapHandler {onTapped:Monitor.open(root.destination,"","",root.Window.window?.screen?.name||"")}
    property bool stacked: false
    property string unit: "%"
    property color accent: Theme.primary
    readonly property string reading: value == null ? "—" : value + unit
    implicitWidth: content.width + (stacked ? 4 : 12)
    implicitHeight: stacked ? 38 : 26
    radius: 8
    color: hover.hovered ? Theme.high : "transparent"
    Grid {
        columns: root.stacked ? 1 : 2
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        id: content
        anchors.centerIn: parent
        spacing: root.stacked ? 0 : 5
        Text {
            text: root.icon
            color: root.value >= 90 ? Theme.error : root.accent
            font.family: Theme.mono
            font.pixelSize: 15
        }
        GlyphLabel {
            scope: "metrics"
            height: root.stacked ? 16 : root.height - 4
            text: root.reading
            color: Theme.textColor
            font.family: Theme.mono
            font.pixelSize: 12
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
