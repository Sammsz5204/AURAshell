import QtQuick
import QtQuick.Shapes

// Concave quarter, filled towards the upper right.
Shape {
    id: corner
    required property color ink
    property real overlap: 0
    property bool flipX: false
    property bool flipY: false
    transform: Scale {
        origin.x: corner.width / 2
        origin.y: corner.height / 2
        xScale: corner.flipX ? -1 : 1
        yScale: corner.flipY ? -1 : 1
    }
    ShapePath {
        strokeWidth: -1
        fillColor: corner.ink
        startX: 0
        startY: 0
        PathLine {
            x: corner.width + corner.overlap
            y: 0
        }
        PathLine {
            x: corner.width + corner.overlap
            y: corner.height
        }
        PathLine {
            x: corner.width
            y: corner.height
        }
        PathQuad {
            x: 0
            y: 0
            controlX: corner.width
            controlY: 0
        }
    }
}
