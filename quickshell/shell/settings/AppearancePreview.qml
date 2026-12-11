import qs.core
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

Rectangle {
    id: preview
    required property string wall
    required property color seed
    required property int contrast
    required property int clockStyle
    required property int clockSize
    required property bool lockView
    readonly property real hue: seed.hslSaturation > .07 ? seed.hslHue : Theme.hue
    readonly property color accent: Qt.hsla(hue, .67, .76 + .04 * contrast, 1)
    readonly property color shade: Qt.hsla(hue, .38, .11, 1)
    color: shade
    radius: 18
    clip: true
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    // Rounded frame and an inset image keep the crop entirely inside the preview.
    ClippingRectangle {
        id: art
        anchors.fill: parent
        anchors.margins: 7
        radius: 12
        color: preview.shade
        // Qt paints the source directly; decoding is capped to preview resolution.
        Image {
            id: paper
            anchors.fill: parent
            source: Appearance.url(preview.wall)
            asynchronous: true
            sourceSize: Qt.size(Math.ceil(art.width), Math.ceil(art.height))
            fillMode: Image.PreserveAspectCrop
        }
        Rectangle {
            anchors.fill: parent
            color: "#26000000"
        }
        Rectangle {
            visible: !preview.lockView
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 10
            width: 65
            height: 20
            radius: 10
            color: preview.accent
            Text {
                anchors.centerIn: parent
                text: "✦   Apps"
                font.family: Theme.sans
                font.weight: Font.Bold
                font.pixelSize: 11
                color: preview.shade
            }
        }
        Rectangle {
            visible: !preview.lockView
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 10
            width: 66
            height: 20
            radius: 10
            color: preview.shade
            Text {
                anchors.centerIn: parent
                text: Qt.formatTime(clock.date, "HH:mm")
                font.family: Theme.sans
                font.pixelSize: 11
                font.bold: true
                color: preview.accent
            }
        }
        Rectangle {
            visible: preview.lockView
            anchors.fill: parent
            color: "#43000000"
        }
        AppearanceClock {
            visible: preview.lockView
            anchors.centerIn: parent
            time: clock.date
            style: preview.clockStyle
            pixels: Math.min(art.width * .22, [40, 52, 62][preview.clockSize])
            accent: preview.accent
            foreground: "#fffaf3"
            dateInk: "#fffaf3"
        }
        Rectangle {
            visible: !preview.lockView
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.margins: 12
            width: Math.min(parent.width - 24, summary.implicitWidth + 22)
            height: 32
            radius: 16
            color: preview.shade
            Text {
                id: summary
                anchors.centerIn: parent
                text: preview.wall.split("/").pop() || "Área de trabalho"
                font.family: Theme.sans
                font.pixelSize: 12
                color: preview.accent
                width: Math.min(implicitWidth, parent.width - 18)
                elide: Text.ElideMiddle
            }
        }
    }
}
