import qs.core
import QtQuick
import QtQuick.Controls

AbstractButton {
    id: button
    property bool chosen: false
    property bool first: true
    property bool last: true
    property bool vertical: false
    property color selectedTone: Theme.secondaryContainer
    property color selectedInk: Theme.secondaryText
    property color restTone: Theme.surface
    property color restInk: Theme.textColor
    opacity: enabled ? 1 : Theme.disabledOpacity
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
        border.width:button.visualFocus ? 2 : 0
        border.color:Theme.primary
        pressed: button.down
        color: Theme.stateLayer(button.chosen ? button.selectedTone : button.restTone, button.chosen ? button.selectedInk : button.restInk, button.hovered || button.visualFocus, button.down)
    }
    contentItem: Item {
        implicitWidth: mark.implicitWidth + label.implicitWidth + (mark.visible && label.text ? 6 : 0)
        implicitHeight: Math.max(mark.implicitHeight,label.implicitHeight)
        Row {
            anchors.centerIn:parent;spacing:mark.visible && label.text ? 6 : 0
            Text {
                id:mark;text:button.glyph;visible:!!text;anchors.verticalCenter:parent.verticalCenter
                color:button.chosen?button.selectedInk:button.restInk;font.family:Theme.mono;font.pixelSize:15
            }
            Text {
                id:label;text:button.text;anchors.verticalCenter:parent.verticalCenter
                width:Math.min(implicitWidth,Math.max(0,button.availableWidth-mark.implicitWidth-parent.spacing))
                color:button.chosen?button.selectedInk:button.restInk;font.family:Theme.sans
                font.weight:button.chosen?Font.DemiBold:Font.Medium;font.pixelSize:13;elide:Text.ElideRight
            }
        }
    }
}
