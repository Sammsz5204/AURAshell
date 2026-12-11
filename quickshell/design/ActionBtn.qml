import qs.core
import QtQuick
import QtQuick.Controls
import QtQuick.Shapes

// Edit affordances live on the same tile that dispatches the action in normal use.
Item {
    id: edit
    required property string moduleId
    required property string label
    required property real corner
    required property color ink
    signal dropAt(point position, bool commit)
    signal dragCanceled()

    MouseArea {
        anchors.fill: parent
        preventStealing: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property point start
        property bool dragging: false
        onPressed: m => { start = mapToGlobal(m.x, m.y); dragging = false }
        onPositionChanged: m => {
            if (!pressed) return;
            const p = mapToGlobal(m.x, m.y);
            if (Math.hypot(p.x - start.x, p.y - start.y) > Qt.styleHints.startDragDistance)
                dragging = true;
            if (dragging) edit.dropAt(p, false);
        }
        onReleased: m => { if (dragging) edit.dropAt(mapToGlobal(m.x, m.y), true) }
        onCanceled: edit.dragCanceled()
    }
    AbstractButton {
        id: remove
        anchors.top: parent.top
        anchors.right: parent.right
        width: 26
        height: 25
        hoverEnabled: true
        Accessible.name: "Remover " + edit.label
        onClicked: SystemPanelState.hide(edit.moduleId)
        background: Item {
            Rectangle {
                anchors.centerIn: parent
                width: 18; height: 18; radius: 9
                color: remove.hovered || remove.visualFocus ? Theme.error : Theme.errorContainer
            }
        }
        contentItem: Text {
            text: "×"
            color: remove.hovered || remove.visualFocus ? Theme.low : Theme.error
            font.family: Theme.sans
            font.pixelSize: 16
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
    Item {
        id: grip
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: 27; height: 25
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: "Redimensionar " + edit.label
        Accessible.onPressAction: SystemPanelState.cycleSize(edit.moduleId)
        Keys.onSpacePressed: SystemPanelState.cycleSize(edit.moduleId)
        Keys.onReturnPressed: SystemPanelState.cycleSize(edit.moduleId)
        readonly property real bend: Math.min(height - 7, Math.max(3, edit.corner - 4))
        Shape {
            preferredRendererType: Shape.CurveRenderer
            anchors.fill: parent
            ShapePath {
                strokeColor: edit.ink
                strokeWidth: resizeArea.containsMouse || grip.activeFocus ? 4 : 2.8
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: 4; startY: grip.height - 4
                PathLine { x: grip.width - 4 - grip.bend; y: grip.height - 4 }
                PathArc {
                    x: grip.width - 4; y: grip.height - 4 - grip.bend
                    radiusX: grip.bend; radiusY: grip.bend
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: grip.width - 4; y: 3 }
            }
        }
        MouseArea {
            id: resizeArea
            anchors.fill: parent
            cursorShape: Qt.SizeHorCursor
            preventStealing: true
            hoverEnabled: true
            property real origin
            property bool dragged
            onPressed: m => { origin = mapToGlobal(m.x, m.y).x; dragged = false }
            onPositionChanged: m => {
                if (!pressed) return;
                const dx = mapToGlobal(m.x, m.y).x - origin;
                if (Math.abs(dx) < 18) return;
                dragged = true;
                const size = dx > 0 ? "2x1" : "1x1";
                if (SystemPanelState.sizeFor(edit.moduleId) !== size)
                    SystemPanelState.setSize(edit.moduleId, size);
            }
            onReleased: m => {
                if (!dragged && contains(Qt.point(m.x, m.y))) SystemPanelState.cycleSize(edit.moduleId);
            }
        }
    }
}
