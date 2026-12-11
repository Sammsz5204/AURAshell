import qs.core
import QtQuick
import QtQuick.Controls

AbstractButton {
    id: toggle
    property var colors: Theme
    property bool first:true
    property bool last:true
    checkable: true
    implicitHeight: 42
    Accessible.role: Accessible.CheckBox
    Accessible.checked: checked
    background: SegmentFace {
        first:toggle.first;last:toggle.last;vertical:true;outer:Theme.smallCorner;pressed:toggle.down
        border.width:toggle.visualFocus?2:0;border.color:toggle.colors.primary
        color: Theme.stateLayer(toggle.colors.surface, toggle.colors.textColor, toggle.hovered || toggle.visualFocus, toggle.down)
    }
    contentItem: Item {
        Text {
            anchors.left: parent.left
            anchors.right: track.left
            anchors.leftMargin: 12
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: toggle.text
            elide: Text.ElideRight
            color: toggle.colors.textColor
            font.family: Theme.sans
            font.pixelSize: 14
        }
        Rectangle {
            id: track
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 42
            height: 25
            radius: 13
            color: toggle.checked ? toggle.colors.primary : toggle.colors.highest
            border.width: toggle.checked ? 0 : 1
            border.color: toggle.colors.outline
            Rectangle {
                width: toggle.checked || toggle.down ? 19 : 15
                height: width
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                x: toggle.checked ? track.width - width - 3 : 5
                color: toggle.checked ? toggle.colors.primaryInk : toggle.colors.variant
                Text {anchors.centerIn:parent;text:"✓";font.pixelSize:12;font.weight:600;visible:toggle.checked;color:toggle.colors.primary}
                Behavior on x {
                    enabled: toggle.visible && !Motion.reduced
                    NumberAnimation {
                        duration: Motion.effectsFast
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }
}
