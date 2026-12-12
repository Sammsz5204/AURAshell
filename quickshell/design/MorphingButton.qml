pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import QtQuick.Controls
import M3Shapes

AbstractButton {
    id: button
    property string glyph: ""
    property bool active: false
    property bool launcher: false
    implicitWidth: text ? label.implicitWidth + 49 : 38
    implicitHeight: 32
    hoverEnabled: true
    readonly property color fill: launcher || active ? Theme.primary : Theme.high
    readonly property color ink: launcher || active ? Theme.primaryInk : Theme.textColor
    background: Rectangle {
        radius: button.down ? 7 : 16
        color: Theme.stateLayer(button.fill, button.ink, button.hovered, button.down)
        Behavior on radius {
            enabled: button.visible && !Motion.reduced
            PanelSpring {}
        }
        Behavior on color {
            ColorAnimation {
                duration: Motion.effectsFast
            }
        }
    }
    contentItem: Item {
        Loader {
            x: 7
            anchors.verticalCenter: parent.verticalCenter
            width: 23
            height: 23
            active: button.launcher
            sourceComponent: Component {
                MaterialShape {
                    animationDuration: Motion.effectsDefault
                    color: button.ink
                    shape: button.active ? MaterialShape.Clover4Leaf : button.hovered ? MaterialShape.SoftBurst : MaterialShape.Cookie6Sided
                }
            }
        }
        Text {
            visible: button.launcher
            x: 7
            width: 23
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: "✦"
            color: button.fill
            font.pixelSize: 13
        }
        Text {
            visible: !button.launcher
            x: 9
            anchors.verticalCenter: parent.verticalCenter
            text: button.active ? "󰅖" : button.glyph
            color: button.ink
            font.family: Theme.mono
            font.pixelSize: 18
        }
        Text {
            id: label
            x: 35
            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            color: button.ink
            font.family: Theme.sans
            font.weight: Font.Bold
            font.pixelSize: 13
        }
    }
    scale: down ? .96 : 1
    Behavior on scale {
        NumberAnimation {
            duration: Motion.effectsFast
            easing.type: Easing.OutCubic
        }
    }
}
