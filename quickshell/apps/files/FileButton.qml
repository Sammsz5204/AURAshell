import qs.core
import qs.design
import QtQuick
import QtQuick.Controls

AbstractButton {
    id: key
    property string glyph: ""
    property string hint: text
    property bool selected: false
    property bool first: true
    property bool last: true
    property bool solid: false
    property bool flat: !solid
    property bool danger: false
    property int pixels: 18
    property color ink: danger ? Theme.error : selected ? Theme.primaryInk : Theme.textColor
    property color fill: selected ? Theme.primary : solid ? Theme.high : "transparent"
    implicitHeight: 36
    implicitWidth: text ? Math.max(44, caption.implicitWidth + icon.implicitWidth + 24 + (glyph ? 7 : 0)) : 36
    focusPolicy: Qt.TabFocus
    hoverEnabled: true
    opacity: enabled ? 1 : .4
    Accessible.name: hint
    Accessible.selected: selected
    background: SegmentFace {
        first: key.first
        last: key.last
        outer: height / 2
        selected: key.selected
        pressed: key.down
        color: key.flat && !key.selected && !key.hovered && !key.visualFocus && !key.down ? key.fill : Theme.stateLayer(key.flat && !key.selected ? Theme.surface : key.fill, key.ink, key.hovered || key.visualFocus, key.down)
        border.width: key.visualFocus ? 2 : 0
        border.color: Theme.secondary
    }
    contentItem: Item {
        Row {
            anchors.centerIn: parent
            spacing: key.glyph && key.text ? 7 : 0
            scale: key.down ? .9 : 1
            Behavior on scale {
                enabled: Motion.allowed("selections")
                PanelSpring {
                    epsilon: .004
                }
            }
            FileLabel {
                id: icon
                anchors.verticalCenter: parent.verticalCenter
                text: key.glyph
                font.family: Theme.mono
                font.pixelSize: key.pixels
                color: key.ink
            }
            FileLabel {
                id: caption
                anchors.verticalCenter: parent.verticalCenter
                text: key.text
                width: Math.min(implicitWidth, Math.max(0, key.width - icon.implicitWidth - 15))
                font.weight: Font.DemiBold
                color: key.ink
            }
        }
    }
    ToolTip.visible: hovered && !!hint && (!text || hint !== text)
    ToolTip.delay: 480
    ToolTip.text: hint
}
