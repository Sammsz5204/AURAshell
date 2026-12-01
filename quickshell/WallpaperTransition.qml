import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

Scope {
    id: transition
    required property var screen
    property string previous: ""
    property int duration: 0
    property bool applied: false
    Process {
        running: true
        command: ["python3", Quickshell.shellPath("appearance.py"), "restore", Appearance.path, transition.screen.name]
    }
    Connections {
        target: Appearance
        function onTransition(monitor, oldImage, ms) {
            if (monitor !== transition.screen.name)
                return;
            transition.applied = false;
            transition.duration = ms;
            transition.previous = oldImage;
        }
        function onTransitionFinished() {
            transition.applied = true;
        }
    }
    LazyLoader {
        active: transition.previous !== ""
        PanelWindow {
            id: cover
            screen: transition.screen
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "aura-wallpaper-transition"
            color: "transparent"
            mask: Region {}
            Image {
                id: oldWall
                anchors.fill: parent
                source: Appearance.url(transition.previous)
                sourceSize: Qt.size(cover.width, cover.height)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                FrameAnimation {
                    running: oldWall.status === Image.Ready && Appearance.waitingForCover
                    onTriggered: Appearance.coverReady()
                }
                NumberAnimation on opacity {
                    running: transition.applied && oldWall.status === Image.Ready
                    from: 1
                    to: 0
                    duration: transition.duration
                    onFinished: transition.previous = ""
                }
                onStatusChanged: if (status === Image.Error) {
                    transition.previous = "";
                    Appearance.coverReady();
                }
            }
        }
    }
}
