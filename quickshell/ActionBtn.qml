import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Rectangle {
    id: root

    property string moduleId: ""
    property string icon: ""
    property string label: ""

    property real targetX: 0
    property real targetY: 0
    property real targetWidth: 65
    readonly property real tileHeight: 65

    property bool ghosted: false

    signal dragStarted(string moduleId, real globalX, real globalY)
    signal dragMoved(real globalX, real globalY)
    signal dragEnded

    property bool animReady: false
    Component.onCompleted: Qt.callLater(() => root.animReady = true)

    x: targetX
    y: targetY
    width: targetWidth
    height: tileHeight

    Behavior on x {
        enabled: root.animReady
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutBack
            easing.overshoot: 1.2
        }
    }
    Behavior on y {
        enabled: root.animReady
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutBack
            easing.overshoot: 1.2
        }
    }
    Behavior on width {
        enabled: root.animReady
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutBack
            easing.overshoot: 1.2
        }
    }

    opacity: ghosted ? 0 : 1
    Behavior on opacity {
        NumberAnimation {
            duration: 100
        }
    }

    radius: 12
    color: Theme.surface
    Column {
        anchors.centerIn: parent
        spacing: 2
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.icon
            color: Theme.primary
            font.family: Theme.mono
            font.pixelSize: 18
        }
        Text {
            width: root.width - 8
            text: root.label
            color: Theme.textColor
            font.family: Theme.sans
            font.pixelSize: 11
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
        }
    }
    MouseArea {
        id: dragArea
        anchors.fill: parent
        visible: SystemPanelState.editMode
        enabled: SystemPanelState.editMode
        cursorShape: Qt.SizeAllCursor
        preventStealing: true

        onPressed: mouse => {
            const g = mapToGlobal(mouse.x, mouse.y);
            root.dragStarted(root.moduleId, g.x, g.y);
        }
        onPositionChanged: mouse => {
            const g = mapToGlobal(mouse.x, mouse.y);
            root.dragMoved(g.x, g.y);
        }
        onReleased: root.dragEnded()
        onCanceled: root.dragEnded()
    }

    Rectangle {
        visible: SystemPanelState.editMode
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: -6
        width: 20
        height: 20
        radius: 10
        color: Theme.errorContainer
        z: 10

        Text {
            anchors.centerIn: parent
            text: "✕"
            color: Theme.error
            font.pixelSize: 10
            font.bold: true
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: SystemPanelState.hide(root.moduleId)
        }
    }

    Item {
        id: resizeHandle
        visible: SystemPanelState.editMode
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.margins: -4
        width: 22
        height: 22
        z: 10

        Canvas {
            anchors.fill: parent
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                ctx.strokeStyle = Theme.secondary;
                ctx.lineWidth = 3;
                ctx.lineCap = "round";
                ctx.beginPath();
                ctx.moveTo(width * 0.4, height * 0.9);
                ctx.lineTo(width * 0.9, height * 0.9);
                ctx.lineTo(width * 0.9, height * 0.4);
                ctx.stroke();
            }
        }

        MouseArea {
            id: resizeArea
            anchors.fill: parent
            anchors.margins: -8
            cursorShape: Qt.SizeHorCursor
            preventStealing: true

            property real accumDx: 0
            property real lastGlobalX: 0
            readonly property real stepPx: 40

            onPressed: mouse => {
                accumDx = 0;
                const g = mapToGlobal(mouse.x, mouse.y);
                lastGlobalX = g.x;
            }

            onPositionChanged: mouse => {
                const g = mapToGlobal(mouse.x, mouse.y);
                accumDx += (g.x - lastGlobalX);
                lastGlobalX = g.x;

                if (accumDx > stepPx) {
                    SystemPanelState.growSize(root.moduleId);
                    accumDx = 0;
                } else if (accumDx < -stepPx) {
                    SystemPanelState.shrinkSize(root.moduleId);
                    accumDx = 0;
                }
            }
        }
    }

    RowLayout {
        visible: SystemPanelState.editMode
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: -8
        spacing: 4
        z: 10

        Rectangle {
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
            radius: 10
            color: Theme.high
            border.color: Theme.variant
            border.width: 1

            Text {
                anchors.centerIn: parent
                text: "‹"
                color: Theme.textColor
                font.pixelSize: 12
                font.bold: true
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: SystemPanelState.moveLeft(root.moduleId)
            }
        }

        Rectangle {
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
            radius: 10
            color: Theme.high
            border.color: Theme.variant
            border.width: 1

            Text {
                anchors.centerIn: parent
                text: "›"
                color: Theme.textColor
                font.pixelSize: 12
                font.bold: true
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: SystemPanelState.moveRight(root.moduleId)
            }
        }
    }
}
