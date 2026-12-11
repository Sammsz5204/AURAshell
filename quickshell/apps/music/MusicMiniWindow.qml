import qs.core
import QtQuick
import Quickshell

FloatingWindow {
    id: mini
    title: "Aura Music"
    minimumSize: Qt.size(440, 104)
    maximumSize: Qt.size(548, 104)
    implicitWidth: 500
    implicitHeight: 104
    color: MusicPalette.panel
    visible: Music.opened && !Notices.locked
    onClosed: Music.close()
    readonly property bool shown: visible && !minimized
    onShownChanged: Music.displaying = shown
    Component.onCompleted: Music.displaying = shown
    Connections {
        target: Music
        function onRaiseWindow() {
            mini.minimized = false;
            surface.Window.window?.requestActivate();
        }
    }
    MusicMini {
        id: surface
        anchors.fill: parent
        compact: true
        focus: true
        Keys.onSpacePressed: Music.transport("toggle")
        Keys.onEscapePressed: Music.open("playing")
        DragHandler {
            target: null
            onActiveChanged: if (active)
                mini.startSystemMove()
        }
        Component.onCompleted: if (Music.motion)
            appear.start()
        NumberAnimation {
            id: appear
            target: surface
            property: "opacity"
            from: .28
            to: 1
            duration: Music.transition
        }
    }
    Shortcut {
        sequence: "Ctrl+M"
        onActivated: Music.open("playing")
    }
    Shortcut {
        sequence: "Ctrl+W"
        onActivated: Music.close()
    }
}
