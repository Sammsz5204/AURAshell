pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts

Item {
    id: row
    required property var result
    required property bool selected
    required property int rowHeight
    signal select(bool menu)
    readonly property var opts: LauncherConfig.options
    readonly property bool moving: opts.motion && Motion.allowed("selections")
    height: rowHeight + (result.section ? 29 : 0)
    Accessible.name: result.title
    Accessible.selected: selected
    Text {
        visible: !!row.result.section
        x: 12
        height: 29
        verticalAlignment: Text.AlignVCenter
        text: row.result.section || ""
        color: Theme.variant
        font.family: Theme.sans
        font.pixelSize: 13
        font.weight: 600
    }
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: row.rowHeight
        color: Theme.stateLayer(row.selected ? (row.opts.color ? Theme.primaryContainer : Theme.high) : Theme.low, Theme.textColor, hit.containsMouse, hit.pressed)
        radius: row.selected ? height * .49 : 14
        bottomRightRadius: row.selected ? 10 : 14
        Behavior on radius {
            enabled: row.moving
            PanelSpring {}
        }
        Behavior on color {
            enabled: row.moving
            ColorAnimation {
                duration: Motion.effectsFast
            }
        }
        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: m => row.select(m.button === Qt.RightButton)
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 12
            ResultArt {
                Layout.preferredHeight: row.opts.thumb
                Layout.preferredWidth: row.opts.thumb
                row: row.result
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 1
                RoleLabel {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    scope: "launcher"
                    role: "title"
                    text: row.result.title
                    textFormat: Text.PlainText
                    font.pixelSize: 16
                    font.weight: row.selected ? 650 : 500
                    color: row.selected ? Theme.primaryText : Theme.textColor
                }
                RoleLabel {
                    visible: row.opts.layout !== 0
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    scope: "launcher"
                    role: "body"
                    font.pixelSize: 13
                    textFormat: Text.PlainText
                    color: row.selected ? Theme.primaryText : Theme.variant
                    text: row.result.subtitle.replace(/[\r\n]+/g, " ")
                }
            }
            Text {
                visible: row.width > 410 && !row.selected
                text: row.result.pin ? "★" : LauncherConfig.get(row.result.provider)?.name || ""
                color: row.result.pin ? Theme.tertiary : Theme.variant
                font.family: Theme.sans
                font.pixelSize: 12
            }
            IconButton {
                visible: row.selected || hit.containsMouse || hovered
                hint: "Mais ações"
                ink: Theme.primaryText
                glyph: "󰇙"
                onClicked: row.select(true)
            }
        }
    }
}
