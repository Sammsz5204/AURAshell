pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland

RowLayout {
    spacing: 3
    Repeater {
        model: ToplevelManager.toplevels
        delegate: AbstractButton {
            id: task
            required property var modelData
            readonly property var entry: DesktopEntries.heuristicLookup(modelData.appId)
            implicitWidth: 25
            implicitHeight: 24
            hoverEnabled: true
            SurfaceHint { owner: task; showing: task.hovered; label: task.modelData.title || task.modelData.appId }
            background: Rectangle {
                radius: 7
                color: task.modelData.activated || task.hovered ? Theme.high : "transparent"
            }
            contentItem: Item {
                ApplicationIcon {
                    anchors.centerIn: parent
                    entry: task.entry
                    size: 16
                }
            }
            onClicked: modelData.activate()
        }
    }
}
