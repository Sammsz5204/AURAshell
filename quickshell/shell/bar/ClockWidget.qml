import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import Quickshell

Item {
    id: clockItem
    property bool compact:false
    property bool stacked:false
    implicitWidth: face.width + (stacked ? 10 : 18)
    implicitHeight: stacked ? 46 : 34
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    Row {
        id: face
        anchors.centerIn: parent
        spacing: 8
        GlyphLabel {
            scope: "bar"
            height: clockItem.height
            text: Qt.formatTime(clock.date, clockItem.stacked?"HH\nmm":"HH:mm")
            color: Theme.textColor
            font.family: Theme.sans
            font.pixelSize: clockItem.stacked ? 15 : 21
            font.weight: Font.DemiBold
            font.letterSpacing: clockItem.stacked ? 0 : -0.3
            horizontalAlignment: Text.AlignHCenter
        }
        Rectangle {
            visible:!clockItem.compact
            anchors.verticalCenter: parent.verticalCenter
            width: day.width + 12
            height: 22
            radius: 5
            topRightRadius: 10
            color: Theme.tertiaryContainer
            GlyphLabel {
                scope: "bar"
                id: day
                height: parent.height
                anchors.centerIn: parent
                text: clock.date.toLocaleDateString(Qt.locale("pt_BR"), "ddd").replace(".", "").toUpperCase()
                font.family: Theme.sans
                font.pixelSize: 11
                font.weight: Font.Bold
                color: Theme.tertiaryText
            }
        }
    }
    HoverHandler {
        id: hover
    }
    SurfaceHint {
        owner: clockItem
        showing: hover.hovered
        label: clock.date.toLocaleDateString(Qt.locale("pt_BR"), "dddd, d MMMM yyyy")
    }
}
