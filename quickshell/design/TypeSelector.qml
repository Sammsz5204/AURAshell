import qs.core
import QtQuick
import QtQuick.Controls

ComboBox {
    id: selector
    property var colors: Theme
    implicitHeight: 36
    font.family: Theme.sans
    font.pixelSize: 14
    palette.window: selector.colors.surface
    palette.windowText: selector.colors.textColor
    palette.text: selector.colors.textColor
    palette.button: selector.colors.surface
    palette.buttonText: selector.colors.textColor
    palette.highlight: selector.colors.primaryContainer
    palette.highlightedText: selector.colors.primaryText
    delegate: ItemDelegate {
        required property int index
        width: selector.popup.availableWidth
        height: 34
        highlighted: selector.highlightedIndex === index
        contentItem: Text {
            text: selector.textAt(parent.index)
            color: parent.highlighted ? selector.colors.primaryText : selector.colors.textColor
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
            font: selector.font
        }
        background: Rectangle { radius: Theme.smallCorner; color: parent.highlighted ? selector.colors.primaryContainer : "transparent" }
    }
    popup: Popup {
        y: selector.height + 3
        width: selector.width
        height: Math.min(300, Math.max(36, selector.count*34 + 8), Math.max(60,(selector.Window.window?.height || 320) - 12))
        padding: 4
        margins: 5
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        contentItem: ListView {
            clip: true
            model: selector.popup.visible ? selector.delegateModel : null
            currentIndex: selector.highlightedIndex
            highlightMoveDuration: 0
            ScrollIndicator.vertical: ScrollIndicator {}
        }
        background: Rectangle { color: selector.colors.high; radius: Theme.smallCorner; border.color: selector.colors.outlineVariant }
    }
    background: Rectangle {
        radius: Theme.smallCorner
        color: selector.hovered ? selector.colors.high : selector.colors.surface
        border.width: selector.visualFocus ? 1 : 0
        border.color: selector.colors.primary
    }
    contentItem: Text {
        leftPadding: 12
        rightPadding: 26
        text: selector.displayText
        color: selector.colors.textColor
        font: selector.font
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
}
