import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: osd
    required property var modelData
    screen: modelData
    anchors.bottom: true
    margins.bottom: 18
    implicitWidth: 276
    implicitHeight: 50
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-volume"
    property bool showing: false
    visible: showing || fade.running
    function reveal() {
        if (Audio.available) {
            showing = true;
            hideTimer.restart();
        }
    }
    Connections {
        target: Audio.audio
        enabled: Audio.sink?.ready ?? false
        function onVolumeChanged() {
            osd.reveal();
        }
        function onMutedChanged() {
            osd.reveal();
        }
    }
    Timer {
        id: hideTimer
        interval: 1400
        onTriggered: if (!hover.hovered && !slider.dragging)
            osd.showing = false
    }
    Rectangle {
        radius: Theme.corner
        color: Theme.surface
        anchors.fill: parent
        opacity: osd.showing ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                id: fade
                duration: Motion.effectsFast
            }
        }
        transform: Translate {
            y: osd.showing ? 0 : 10
            Behavior on y {
                PanelSpring {}
            }
        }
        HoverHandler {
            id: hover
            onHoveredChanged: if (!hovered)
                hideTimer.restart()
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 7
            anchors.rightMargin: 13
            spacing: 9
            MasterVolume {
                id: slider
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                onDraggingChanged: if (!dragging) hideTimer.restart()
            }
            Text {
                text: Audio.percent + "%"
                font.family: Theme.mono
                font.pixelSize: 13
                color: Theme.textColor
            }
        }
    }
}
