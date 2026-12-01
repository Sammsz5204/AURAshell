pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell.Hyprland

Item {
    id: group
    required property var screen
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property var spaces: Hyprland.workspaces.values.filter(w => w.monitor === monitor)
    readonly property int selected: spaces.indexOf(monitor?.activeWorkspace)
    readonly property int cell: 29
    FontMetrics { id: metrics; font.family: Theme.mono; font.pixelSize: 12; font.bold: true }
    readonly property var cells: {
        let offset = 2
        return spaces.map(space => {
            const label = space.name.startsWith("special:") ? "✧" : space.name
            const width = Math.max(cell, Math.min(76, Math.ceil(metrics.advanceWidth(label)) + 12))
            const item = { label: label, width: width, x: offset }
            offset += width
            return item
        })
    }
    readonly property var lastCell: cells[cells.length - 1]
    implicitWidth: lastCell ? lastCell.x + lastCell.width + 2 : 4
    implicitHeight: 30
    Rectangle {
        anchors.fill: parent
        radius: 15
        color: Theme.surface
    }
    Rectangle {
        id: marker
        x: group.cells[group.selected]?.x ?? 2
        y: 2
        height: 26
        width: group.cells[group.selected]?.width ?? group.cell
        Behavior on width { PanelSpring {} }
        radius: travel.running ? 8 : 13
        visible: group.selected >= 0
        color: Theme.secondary
        Behavior on x {
            PanelSpring {
                id: travel
            }
        }
        Behavior on radius {
            PanelSpring {}
        }
    }
    Row {
        x: 2
        Repeater {
            model: group.spaces
            delegate: AbstractButton {
                id: button
                required property var modelData
                required property int index
                width: group.cells[index]?.width ?? group.cell
                height: 30
                hoverEnabled: true
                readonly property bool chosen: index === group.selected
                SurfaceHint {
                    owner: button
                    showing: button.hovered
                    label: button.Accessible.name
                }
                Accessible.name: "Área de trabalho " + modelData.name
                Accessible.selected: chosen
                background: Rectangle {
                    color: button.hovered && !button.chosen ? Theme.high : "transparent"
                    radius: 13
                }
                contentItem: Text {
                    text: group.cells[button.index]?.label ?? ""
                    elide: Text.ElideRight
                    color: button.chosen ? Theme.secondaryInk : Theme.variant
                    font.family: Theme.mono
                    font.pixelSize: 12
                    font.bold: button.chosen
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                }
                onClicked: modelData.activate()
            }
        }
    }
}
