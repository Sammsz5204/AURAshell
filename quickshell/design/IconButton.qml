import qs.core
import QtQuick
import QtQuick.Controls

AbstractButton {
    id: button
    property string glyph: ""
    property real glyphAngle:0
    property string hint: ""
    property bool active: false
    property color hoverTone: Theme.high
    property color ink: active ? Theme.primaryInk : Theme.variant
    implicitWidth: 32
    implicitHeight: 28
    hoverEnabled: true
    Accessible.name: hint
    SurfaceHint { owner: button; showing: button.hovered; label: button.hint }
    background: Rectangle {
        radius: button.down ? 6 : 14
        color: button.down ? Theme.high : button.active ? Theme.primary : button.hovered || button.visualFocus ? button.hoverTone : "transparent"
        Behavior on radius {
            enabled:button.visible && !Motion.reduced
            PanelSpring {}
        }
        Behavior on color {
            ColorAnimation {
                duration: Motion.effectsFast
            }
        }
    }
    contentItem: Text {
        rotation:button.glyphAngle
        scale:button.down ? .88 : button.hovered ? 1.06 : 1
        Behavior on rotation {NumberAnimation {duration:Motion.allowed("selections")?Motion.effectsFast:0;easing.type:Easing.OutCubic}}
        Behavior on scale {enabled:Motion.allowed("selections");PanelSpring {epsilon:.002}}
        text: button.glyph
        color: button.down ? Theme.textColor : button.ink
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: Theme.mono
        font.pixelSize: 16
    }
}
