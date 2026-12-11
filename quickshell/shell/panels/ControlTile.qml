import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import M3Shapes

AbstractButton {
    id: tile
    property var previewStyle: null
    property string symbol: ""
    property string detail: ""
    property color tone: Theme.surface
    property color ink: Theme.primary
    property bool prominent: false
    property bool horizontal:false
    property bool compact: false
    property bool expanded: false
    property bool split: false
    padding: 0
    implicitHeight: (horizontal ? 50 : compact ? 51 : 83) + Theme.desktopGap - Theme.gap
    hoverEnabled: true
    Accessible.name: text + (detail ? ", " + detail : "")
    SurfaceHint {
        owner: tile
        showing: tile.hovered && (tile.horizontal || title.truncated)
        label: tile.text
    }
    background: SegmentFace {
        color: Theme.stateLayer(tile.tone, Theme.textColor, tile.hovered || tile.visualFocus, tile.down)
        outer: tile.horizontal ? 18 : tile.compact ? Theme.smallCorner : Theme.desktopCorner
        last: !tile.split
        selected: tile.expanded || tile.checked
        scale:tile.down && Motion.allowed("selections") ? .97 : 1
        Behavior on scale {PanelSpring {profile:Motion.spatialFast;epsilon:.002}}
        border.width:tile.visualFocus?2:0
        border.color:tile.ink
        pressed: tile.down

    }
    opacity: enabled ? 1 : Theme.disabledOpacity
    contentItem: Item {
        RowLayout {
            visible:tile.horizontal;anchors.fill:parent;anchors.margins:5;spacing:6
            Rectangle {implicitWidth:34;implicitHeight:34;radius:tile.expanded?12:17;color:Theme.mix(tile.tone,tile.ink,.12)
                Behavior on radius {enabled:Motion.allowed("selections");PanelSpring {}}
                Text {anchors.centerIn:parent;text:tile.symbol;font.family:Theme.mono;font.pixelSize:18;color:tile.ink}
            }
            ColumnLayout {
                Layout.fillWidth:true;spacing:0
                GlyphLabel {Layout.fillWidth:true;scope:"controls";role:"title";text:tile.text;font.pixelSize:13;color:tile.ink;elide:Text.ElideRight}
                GlyphLabel {Layout.fillWidth:true;scope:"controls";role:"label";text:tile.detail;font.pixelSize:11;color:tile.ink;elide:Text.ElideRight}
            }
        }
        ColumnLayout {
            visible:!tile.horizontal
            anchors.fill: parent
            anchors.margins: tile.compact ? 3 : 9
            anchors.leftMargin: tile.compact ? 3 : 13
            spacing: 0
            Item {
                Layout.preferredHeight: tile.compact ? 20 : tile.prominent ? 33 : 26
                Layout.preferredWidth: tile.compact ? 22 : tile.prominent ? 35 : 29
                Layout.alignment: tile.compact ? Qt.AlignHCenter : Qt.AlignLeft
                MaterialShape {
                    visible: !tile.compact
                    anchors.fill: parent
                    color: tile.ink
                    shape: tile.expanded ? MaterialShape.Clover4Leaf : tile.prominent ? MaterialShape.Cookie6Sided : MaterialShape.Pill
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
            GlyphLabel {
                scope: "controls"; role: "title"
                style: tile.previewStyle || Typography.effective(scope, {}, role)
                id: title
                Layout.fillWidth: true
                text: tile.text
                color: tile.prominent ? tile.ink : Theme.textColor
                font.family: Theme.sans
                font.pixelSize: tile.compact ? 12 : tile.prominent ? 21 : 17
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                horizontalAlignment: tile.compact ? Text.AlignHCenter : Text.AlignLeft
            }
            GlyphLabel {
                scope: "controls"; role: "body"
                style: tile.previewStyle || Typography.effective(scope, {}, role)
                Layout.fillWidth: true
                visible: !!tile.detail
                text: tile.detail
                color: tile.prominent ? tile.ink : Theme.variant
                font.family: Theme.sans
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
    }
}
