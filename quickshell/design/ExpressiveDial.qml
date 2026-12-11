pragma ComponentBehavior: Bound
import qs.core
import QtQuick

Item {
    id: dial
    required property var face
    required property var module
    required property date moment
    required property color ink
    required property color accent
    required property color tone
    readonly property real radius: Math.max(1, face.dialRadius)
    readonly property real handWidth: Math.max(2, radius * .16)
    readonly property string dateLabel: moment.toLocaleDateString(Qt.locale("pt_BR"), "ddd d")
    readonly property real dateSize: Math.min(25, radius * .19)
    readonly property real dateOrbit: Math.max(1, Math.min(...[288, 294, 300, 306, 312, 318, 324, 330, 336, 342].map(a => face.edge(a))) - dateSize * .86)
    readonly property int ticks: [0, 4, 12][face.style.marks]
    Repeater {
        model: dial.ticks
        Item {
            required property int index
            anchors.centerIn: parent
            width: 1
            height: 1
            rotation: index * 360 / dial.ticks
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: -dial.radius * .90
                width: Math.max(1, dial.radius * .026)
                height: dial.radius * .075
                radius: width / 2
                color: dial.ink
                opacity: .70
                visible: !dial.module.showDate || parent.rotation < 285 || parent.rotation > 345
            }
        }
    }
    Repeater {
        model: 2
        Item {
            required property int index
            anchors.centerIn: parent
            width: 0
            height: 0
            rotation: index ? dial.moment.getMinutes() * 6 : (dial.moment.getHours() % 12 + dial.moment.getMinutes() / 60) * 30
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: -width / 2
                width: dial.handWidth
                height: dial.radius * (parent.index ? .76 : .54)
                radius: width / 2
                color: parent.index ? dial.accent : Theme.mix(dial.accent, dial.tone, .39)
            }
        }
    }
    Item {
        visible: dial.module.seconds
        anchors.centerIn: parent
        width: 0
        height: 0
        rotation: dial.moment.getSeconds() * 6
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: -dial.radius * .97
            width: dial.radius * .16
            height: width
            radius: width / 2
            color: dial.ink
        }
    }
    // Lay out each glyph tangent to the upper-left edge. The dial remains upright
    // when the contour rotates. Keep the date clear of the central hands.
    Repeater {
        model: dial.module.showDate && dial.radius >= 20 ? dial.dateLabel.length : 0
        Text {
            required property int index
            readonly property real angle: 315 + (index - (dial.dateLabel.length - 1) / 2) * Math.min(10, 34 * dial.dateSize / dial.dateOrbit)
            readonly property real rad: angle * Math.PI / 180
            readonly property real orbit: dial.dateOrbit
            x: dial.width / 2 + Math.sin(rad) * orbit - width / 2
            y: dial.height / 2 - Math.cos(rad) * orbit - height / 2
            rotation: angle
            text: dial.dateLabel[index]
            font.family: Theme.sans
            font.pixelSize: Math.max(1, dial.dateSize)
            color: dial.ink
        }
    }
}
