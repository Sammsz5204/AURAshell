pragma ComponentBehavior: Bound
// ============================================================
// TrayModule.qml — equivalente ao "tray" do waybar.
// ============================================================
import qs.core
import qs.design
import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Services.SystemTray

BarIconStrip {
    id: root
    items: SystemTray.items
    label: "Bandeja"
    cell: 24
    delegate: Item {
        id: trayItem
        required property var modelData
        width: root.vertical ? root.width : root.cell
        height: root.vertical ? root.cell : root.height
        Text {
            anchors.centerIn: parent
            visible: !trayImage.source.toString() || trayImage.status === Image.Error
            text: (trayItem.modelData.title || trayItem.modelData.id || "•").slice(0, 1).toUpperCase()
            font.family: Theme.sans
            font.bold: true
            color: Theme.secondary
        }
        Image {
            id: trayImage
            scale: pointer.pressed ? .86 : pointer.containsMouse ? 1.08 : 1
            Behavior on scale {
                enabled: Motion.allowed("selections")
                PanelSpring {
                    epsilon: .002
                }
            }
            sourceSize: Qt.size(22, 22)
            anchors.centerIn: parent
            width: root.cell >= 28 ? 20 : 18
            height: width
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
            SurfaceHint {
                owner: pointer
                showing: pointer.containsMouse
                label: trayItem.modelData.tooltipTitle || trayItem.modelData.title
            }
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: mouse => {
                if (mouse.button === Qt.MiddleButton)
                    trayItem.modelData.secondaryActivate();
                else if (mouse.button === Qt.RightButton || trayItem.modelData.onlyMenu) {
                    if (trayItem.modelData.hasMenu)
                        menu.open();
                } else
                    trayItem.modelData.activate();
            }
        }
    }
}
