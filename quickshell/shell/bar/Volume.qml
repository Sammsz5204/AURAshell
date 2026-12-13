pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick

// The transient readout keeps the former bar shortcut targets in one place.
Rectangle {
    id: button
    signal expand()
    implicitWidth: 80
    implicitHeight: 36
    radius: mouse.pressed ? 10 : 18
    readonly property color ink: Audio.muted ? Theme.error : Theme.secondaryText
    color: Theme.stateLayer(Audio.muted ? Theme.errorContainer : Theme.secondaryContainer,
                            ink, mouse.containsMouse, mouse.pressed)
    Behavior on color { ColorAnimation { duration: Motion.effectsFast } }
    Accessible.role: Accessible.Button
    Accessible.name: (Audio.muted ? "Mudo · " : "Volume · ") + Audio.percent + "%"
    Accessible.onPressAction: Audio.toggleMute()
    Row {
        anchors.centerIn: parent
        spacing: 6
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Audio.icon
            font.family: Theme.mono
            font.pixelSize: 17
            color: button.ink
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Text {
                visible: Audio.muted
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Mudo"
                font.family: Theme.sans
                font.pixelSize: 11
                font.weight: Font.Medium
                color: button.ink
            }
            GlyphLabel {
                scope: "volume"
                width: 40
                height: 18
                fitNatural: true
                horizontalAlignment: Text.AlignHCenter
                text: Audio.percent + "%"
                font.family: Theme.sans
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: button.ink
            }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: e => {
            if (e.button === Qt.LeftButton) Audio.toggleMute()
            else if (e.button === Qt.MiddleButton) button.expand()
            else Audio.openMixer()
        }
        onWheel: e => Audio.step(Math.sign(e.angleDelta.y))
    }
}
