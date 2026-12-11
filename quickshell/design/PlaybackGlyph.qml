pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import QtQuick.Shapes

Item {
    id: mark
    required property bool playing
    required property color ink
    property string motionGroup: "widgets"
    property real progress: playing ? 1 : 0
    Behavior on progress {
        enabled: mark.visible && Motion.allowed(mark.motionGroup)
        NumberAnimation {
            duration: Motion.effectsDefault
            easing.type: Easing.InOutCubic
        }
    }
    // The two halves of a triangle become two upright pause bars.
    Shape {
        anchors.centerIn: parent
        width: 20
        height: 20
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: mark.ink
            strokeWidth: -1
            startX: 4
            startY: 3
            PathLine {
                x: 10 - 2 * mark.progress
                y: 6.5 - 3.5 * mark.progress
            }
            PathLine {
                x: 10 - 2 * mark.progress
                y: 13.5 + 3.5 * mark.progress
            }
            PathLine {
                x: 4
                y: 17
            }
            PathLine {
                x: 4
                y: 3
            }
        }
        ShapePath {
            fillColor: mark.ink
            strokeWidth: -1
            startX: 10 + 2 * mark.progress
            startY: 6.5 - 3.5 * mark.progress
            PathLine {
                x: 16
                y: 10 - 7 * mark.progress
            }
            PathLine {
                x: 16
                y: 10 + 7 * mark.progress
            }
            PathLine {
                x: 10 + 2 * mark.progress
                y: 13.5 + 3.5 * mark.progress
            }
            PathLine {
                x: 10 + 2 * mark.progress
                y: 6.5 - 3.5 * mark.progress
            }
        }
    }
}
