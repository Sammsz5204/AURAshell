pragma ComponentBehavior: Bound
// ============================================================
// TrayModule.qml — equivalente ao "tray" do waybar.
// ============================================================
import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Services.SystemTray

RowLayout {
    id: root
    spacing: 6

    Repeater {
        model: SystemTray.items

        Item {
            id: trayItem
            required property var modelData

            Layout.preferredWidth: 18
            Layout.preferredHeight: 18

            Text {
                anchors.centerIn: parent
                visible: !trayImage.source.toString() || trayImage.status === Image.Error
                text: (trayItem.modelData.title || trayItem.modelData.id || "•").slice(0,1).toUpperCase()
                font.family: Theme.sans
                font.bold: true
                color: Theme.secondary
            }
            Image {
                id: trayImage
                sourceSize: Qt.size(22, 22)
                anchors.fill: parent
                source: AppCatalog.trayIcon(trayItem.modelData)
                fillMode: Image.PreserveAspectFit
                smooth: true
            }

            TrayPopup {
                id: menu
                handle: trayItem.modelData.menu
            }
            MouseArea {
                id: pointer
                anchors.fill: parent
                hoverEnabled: true
                SurfaceHint { owner: pointer; showing: pointer.containsMouse; label: trayItem.modelData.tooltipTitle || trayItem.modelData.title }
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: mouse => {
                    if (mouse.button === Qt.MiddleButton)
                        trayItem.modelData.secondaryActivate()
                    else if (mouse.button === Qt.RightButton || trayItem.modelData.onlyMenu) {
                        if (trayItem.modelData.hasMenu) menu.open()
                    } else trayItem.modelData.activate()
                }
            }
        }
    }
}
