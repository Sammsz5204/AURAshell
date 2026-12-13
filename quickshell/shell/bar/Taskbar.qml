pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland

BarIconStrip {
    id: tasks
    items: ToplevelManager.toplevels
    label: "Janelas"
    delegate: AbstractButton {
        id: task
        required property var modelData
        readonly property var entry: DesktopEntries.heuristicLookup(modelData.appId)
        width: tasks.vertical ? tasks.width : tasks.cell
        height: tasks.vertical ? tasks.cell : tasks.height
        hoverEnabled: true
        Accessible.name: modelData.title || modelData.appId
        SurfaceHint {
            owner: task
            showing: task.hovered
            label: task.Accessible.name
        }
        background: SegmentFace {
            anchors.margins: 2
            outer: 8
            pressed: task.down
            color: task.modelData.activated || task.hovered || task.visualFocus ? Theme.high : "transparent"
        }
        contentItem: Item {
            ApplicationIcon {
                anchors.centerIn: parent
                entry: task.entry
                size: tasks.cell >= 28 ? 19 : 17
                scale: task.down ? .86 : task.hovered ? 1.1 : 1
                Behavior on scale {
                    enabled: Motion.allowed("selections")
                    PanelSpring {
                        epsilon: .002
                    }
                }
            }
        }
        onClicked: modelData.activate()
    }
}
