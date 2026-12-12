import qs.core
import qs.design
import QtQuick

AuraSearchField {
    implicitHeight: 34
    leftPadding: 12
    rightPadding: 12
    color: Theme.textColor
    placeholderTextColor: Theme.variant
    selectByMouse: true
    font.pixelSize: 14
    background: Rectangle {
        radius: 14
        color: Theme.highest
        border.width: parent.activeFocus ? 1 : 0
        border.color: Theme.primary
    }
}
