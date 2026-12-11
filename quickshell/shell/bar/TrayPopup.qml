pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQml.Models
import Quickshell

Popup {
    id: popup
    required property var handle
    property var levels: []
    property var current: null
    popupType: Popup.Window
    focus: true
    padding: 5
    width: 236
    implicitHeight: Math.min(410, items.contentHeight + (back.visible ? back.implicitHeight + 3 : 0) + 10)
    x: parent.width - width
    y: parent.height + 6
    onAboutToShow: levels = [handle]
    onClosed: levels = []
    onOpened: items.forceActiveFocus()
    background: Rectangle {
        radius: Theme.smallCorner
        color: Theme.surface
    }
    // Keep parent handles referenced while a child DBusMenu is open.
    Instantiator {
        id: chain
        onObjectAdded: (i, obj) => popup.current = obj
        onObjectRemoved: (i, obj) => Qt.callLater(() => popup.current = chain.count ? chain.objectAt(chain.count - 1) : null)
        model: popup.levels
        delegate: QsMenuOpener {
            required property var modelData
            menu: modelData
        }
    }
    contentItem: ColumnLayout {
        spacing: 3
        AbstractButton {
            id: back
            implicitWidth: 78
            implicitHeight: 28
            hoverEnabled: true
            background: Rectangle { color: back.hovered ? Theme.high : Theme.primaryContainer; radius: 9 }
            contentItem: Text { text: back.text; color: Theme.primaryText; font.family: Theme.sans; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            visible: popup.levels.length > 1
            text: "‹  Voltar"
            onClicked: popup.levels = popup.levels.slice(0, -1)
        }
        ListView {
            id: items
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: popup.current?.children ?? null
            keyNavigationEnabled: true
            Keys.onReturnPressed: if (currentItem && currentItem.enabled)
                currentItem.clicked()
            delegate: AbstractButton {
                id: action
                required property var modelData
                required property int index
                width: items.width
                height: modelData.isSeparator ? 5 : 31
                enabled: modelData.enabled && !modelData.isSeparator
                hoverEnabled: true
                Accessible.name: title.text
                background: Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    height: action.modelData.isSeparator ? 1 : parent.height
                    radius: 7
                    color: action.modelData.isSeparator ? Theme.outlineVariant : action.hovered || action.visualFocus || (items.activeFocus && action.ListView.isCurrentItem) ? Theme.high : "transparent"
                }
                contentItem: RowLayout {
                    visible: !action.modelData.isSeparator
                    spacing: 6
                    Text {
                        Layout.preferredWidth: 18
                        text: action.modelData.checkState === Qt.Checked ? "✓" : ""
                        color: Theme.primary
                    }
                    Text {
                        id: title
                        Layout.fillWidth: true
                        text: action.modelData.text.replace(/&(.)/g, "$1")
                        color: action.enabled ? Theme.textColor : Theme.variant
                        elide: Text.ElideRight
                        font.family: Theme.sans
                        font.pixelSize: Theme.body
                    }
                    Text {
                        Layout.rightMargin: 6
                        text: action.modelData.hasChildren ? "›" : ""
                        color: Theme.secondary
                    }
                }
                onClicked: {
                    if (modelData.hasChildren)
                        popup.levels = popup.levels.concat([modelData]);
                    else {
                        modelData.triggered();
                        popup.close();
                    }
                }
            }
        }
    }
}
