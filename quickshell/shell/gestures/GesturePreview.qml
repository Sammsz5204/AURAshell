pragma ComponentBehavior: Bound
import QtQuick
import qs.core

// No device, session, notification, application or file service is loaded here.
Item {
    id: mock
    readonly property var cap: parent.config.cap
    readonly property bool tall: slider?!!parent.owner?.sideways:parent.vertical
    readonly property real thickness: parent.trackWidth
    readonly property bool slider: cap.id==="volume"||cap.id==="mic"
    Rectangle {
        anchors.centerIn:parent
        width:mock.slider && mock.tall?mock.thickness:parent.width
        height:mock.slider && !mock.tall?mock.thickness:parent.height
        radius:Math.min(width/2,height/2,24)
        color:Theme.high
        Rectangle {
            visible:mock.slider
            anchors.bottom:parent.bottom
            width:parent.width*(mock.tall?1:.64)
            height:parent.height*(mock.tall?.64:1)
            radius:parent.radius
            topRightRadius:4
            topLeftRadius:mock.tall?4:radius
            bottomRightRadius:mock.tall?radius:4
            color:Theme.primary
        }
        Text {
            anchors.centerIn:parent
            font.family:Theme.mono;font.pixelSize:28
            color:mock.slider?Theme.primaryInk:Theme.primary
            text:mock.cap.icon
        }
    }
}
