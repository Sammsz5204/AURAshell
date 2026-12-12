pragma ComponentBehavior: Bound
import qs.apps.music
import qs.core
import qs.shell.bar
import qs.shell.desktop
import qs.shell.panels
import qs.tools
import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    Variants {
        model: Quickshell.screens

        Bar {}
    }

    Variants {
        model: Quickshell.screens

        VolumeOsd {}
    }

    Variants {
        model: Quickshell.screens

        EmojiPicker {}
    }

    Variants {
        model: (DesktopLayouts.layout.enabled || !!DesktopLayouts.editing) && !Notices.locked ? Quickshell.screens : []
        DesktopSurface {}
    }

    property var fileService: Files
    property var musicService: Music
    Loader {
        active: Music.opened
        source: active ? (Music.mini ? "apps/music/MusicMiniWindow.qml" : "apps/music/MusicWindow.qml") : ""
        onStatusChanged: if (status === Loader.Error) Music.close()
    }
    property var timerService:TimeTools
    property var clipboardService:ClipboardHistory
    Loader {
        active: !!Utilities.shot || !!Utilities.message || !!Utilities.page || Utilities.editing
        source: active ? "tools/UtilitySurfaces.qml" : ""
    }
    // Atalho no hyprland.lua: hl.bind({ ..., action = "exec",
    // command = "quickshell -p ~/.config/quickshell/ ipc call emoji toggle" })
    IpcHandler {
        target: "emoji"

        function toggle(): void {
            EmojiPickerState.toggle();
        }
    }
}
