import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import M3Shapes

AbstractButton {
    id: tile
    property string symbol: ""
    property string detail: ""
    property color tone: Theme.surface
    property color ink: Theme.primary
    property bool compact: false
    property bool expanded: false
    property bool split: false
    padding: 0
    implicitHeight: compact ? 51 : 83
    hoverEnabled: true
    Accessible.name: text + (detail ? ", " + detail : "")
    SurfaceHint {
        owner: tile
        showing: tile.hovered && title.truncated
        label: tile.text
    }
    background: SegmentFace {
        color: Theme.stateLayer(tile.tone, Theme.textColor, tile.hovered || tile.visualFocus, tile.down)
        outer: tile.compact ? Theme.smallCorner : Theme.corner
        last: !tile.split
        selected: tile.expanded
        pressed: tile.down

    }
    opacity: enabled ? 1 : Theme.disabledOpacity
    contentItem: Item {
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: tile.compact ? 3 : 9
            anchors.leftMargin: tile.compact ? 3 : 13
            spacing: 0
            Item {
                Layout.preferredHeight: tile.compact ? 20 : 26
                Layout.preferredWidth: tile.compact ? 22 : 29
                Layout.alignment: tile.compact ? Qt.AlignHCenter : Qt.AlignLeft
                MaterialShape {
                    visible: !tile.compact
                    anchors.fill: parent
                    color: tile.ink
                    shape: tile.expanded ? MaterialShape.Clover4Leaf : MaterialShape.Pill
                    animationDuration: Motion.effectsDefault
                }
                Text {
                    anchors.centerIn: parent
                    text: tile.symbol
                    color: tile.compact ? tile.ink : tile.tone
                    font.family: Theme.mono
                    font.pixelSize: tile.compact ? 16 : 15
                }
            }
            Text {
                id: title
                Layout.fillWidth: true
                text: tile.text
                color: Theme.textColor
                font.family: Theme.sans
                font.pixelSize: tile.compact ? 12 : 17
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                horizontalAlignment: tile.compact ? Text.AlignHCenter : Text.AlignLeft
            }
            Text {
                Layout.fillWidth: true
                visible: !!tile.detail
                text: tile.detail
                color: Theme.variant
                font.family: Theme.sans
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
    }
}
