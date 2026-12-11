import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import Quickshell

Rectangle {
    implicitWidth: label.implicitWidth + 12
    implicitHeight: 26
    radius: 12
    color: mouse.containsMouse ? Theme.high : Theme.surface
    Text {
        id: label
        anchors.centerIn: parent
        text: Audio.icon + " " + (Audio.available ? Audio.percent + "%" : "—")
        color: Audio.muted ? Theme.variant : Theme.secondary
        font.family: Theme.mono
        font.pixelSize: 12
    }
    SurfaceHint { owner: mouse; showing: mouse.containsMouse; label: Audio.available ? Audio.sink.description + "\nClique para silenciar · Role para ajustar" : "Sem saída de áudio" }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: e => {
            if (e.button === Qt.LeftButton)
                Audio.toggleMute();
            else
                Quickshell.execDetached([e.button === Qt.RightButton && DesktopEntries.byId("com.github.wwmm.easyeffects") ? "easyeffects" : "pavucontrol"]);
        }
        onWheel: e => Audio.step(Math.sign(e.angleDelta.y))
    }
}
