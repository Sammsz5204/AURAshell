import QtQuick
import QtQuick.Controls

AbstractButton {
    id: button
    property bool chosen: false
    property bool first: true
    property bool last: true
    property bool vertical: false
    property string glyph: ""
    implicitHeight: 35
    implicitWidth: contentItem.implicitWidth + 24
    hoverEnabled: true
    Accessible.selected: chosen
    background: SegmentFace {
        first: button.first
        last: button.last
        vertical: button.vertical
        selected: button.chosen
        pressed: button.down
        color: Theme.stateLayer(button.chosen ? Theme.primary : Theme.surface, button.chosen ? Theme.primaryInk : Theme.textColor, button.hovered || button.visualFocus, button.down)
    }
    contentItem: Text {
        text: (button.glyph ? button.glyph + "  " : "") + button.text
        font.family: button.glyph ? Theme.mono : Theme.sans
        font.weight: Font.DemiBold
        font.pixelSize: 13
        color: button.chosen ? Theme.primaryInk : Theme.textColor
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
