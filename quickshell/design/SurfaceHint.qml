pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import Quickshell

Loader {
    id: holder
    required property Item owner
    required property bool showing
    required property string label
    active: showing && label.length > 0 && owner.visible
    sourceComponent: Component {
        PopupWindow {
            id: window
            anchor.item: holder.owner
            anchor.edges: Edges.Bottom
            anchor.gravity: Edges.Bottom
            anchor.margins.bottom: 5
            anchor.adjustment: PopupAdjustment.SlideX | PopupAdjustment.FlipY
            color: "transparent"
            mask: Region {}
            implicitWidth: Math.min(340, hint.implicitWidth + 22)
            implicitHeight: hint.implicitHeight + 12
            visible: false
            Timer {
                running: true
                interval: 360
                onTriggered: window.visible = true
            }
            Rectangle {
                anchors.fill: parent
                radius: 10
                color: Theme.inverse
                GlyphLabel {
                    scope: "hint"
                    id: hint
                    anchors.centerIn: parent
                    width: Math.min(318, implicitWidth)
                    wrapMode: Text.Wrap
                    text: holder.label
                    font.family: Theme.sans
                    font.pixelSize: Theme.caption
                    color: Theme.inverseInk
                }
            }
        }
    }
}
