import QtQuick
import Quickshell
import Quickshell.Io

// The legacy Hyprpaper configuration has one watcher, regardless of monitor count.
Scope {
    id: sync
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    property bool pending: false
    FileView {
        path: sync.config + "/hypr/hyprpaper.conf"
        printErrors: false
        onLoadFailed: error => {
            if (error !== FileViewError.FileNotFound) console.warn("Palette configuration",FileViewError.toString(error))
        }
        watchChanges: true
        onFileChanged: {
            reload()
            changes.restart()
        }
    }
    Timer {
        id: changes
        interval: 250
        onTriggered: {
            if (palette.running) sync.pending = true
            else palette.running = true
        }
    }
    Process {
        id: palette
        command: ["python3", "-B", sync.config + "/scripts/palette.py"]
        onExited: code => {
            if (code) console.warn("Wallpaper palette generation failed", code)
            if (sync.pending) {
                sync.pending = false
                changes.restart()
            }
        }
    }
}
