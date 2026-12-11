import qs.core
import qs.design
import QtQuick
import QtQuick.Controls

AbstractButton {
    id: key
    property string glyph: ""
    property string hint: text
    property bool chosen: false
    property bool first: true
    property bool last: true
    property bool flat: false
    property int iconSize: 18
    property color fill: chosen ? MusicPalette.accent : flat ? "transparent" : MusicPalette.raised
    property color ink: chosen ? MusicPalette.accentInk : MusicPalette.ink
    implicitHeight: 40
    implicitWidth: text ? content.implicitWidth + 28 : implicitHeight
    hoverEnabled: true
    Accessible.name: hint
    Accessible.selected: chosen
    opacity: enabled ? 1 : .39
    background: SegmentFace {
        first: key.first
        last: key.last
        outer: height / 2
        pressed: key.down
        selected: key.chosen
        color: key.flat && !key.chosen && !key.hovered && !key.visualFocus ? "transparent" : Theme.stateLayer(key.flat && !key.chosen ? MusicPalette.floor : key.fill, key.ink, key.hovered || key.visualFocus, key.down)
        border.width: key.visualFocus ? 2 : 0
        border.color: MusicPalette.alt
    }
    contentItem: Item {
        id: content
        implicitWidth: icon.implicitWidth + caption.implicitWidth + line.spacing
        Row {
            id: line
            anchors.centerIn: parent
            spacing: key.glyph && key.text ? 7 : 0
            scale: key.down ? .90 : key.hovered ? 1.04 : 1
            Behavior on scale {
                enabled: Music.motion
                PanelSpring {
                    epsilon: .003
                }
            }
            MusicLabel {
                id: icon
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.mono
                font.pixelSize: key.iconSize
                text: key.glyph
                color: key.ink
            }
            MusicLabel {
                id: caption
                anchors.verticalCenter: parent.verticalCenter
                text: key.text
                color: key.ink
                font.pixelSize: 14
                width: Math.min(implicitWidth, Math.max(0, key.width - icon.implicitWidth - line.spacing - 10))
                font.weight: Font.DemiBold
            }
        }
    }
    ToolTip.visible: hovered && !!hint && !text
    ToolTip.delay: 500
    ToolTip.text: hint
}
