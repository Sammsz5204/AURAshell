pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    signal toggle(string name)
    GtkPalette {}
    WallpaperSync {}
    // Legacy configurations may explicitly request the original FIFO bridge.
    Process {
        running: Quickshell.env("AURA_LEGACY_FIFO") === "1"
        command: ["bash", "-c", "p=/tmp/qs_toggle; if [[ ! -e $p ]]; then mkfifo \"$p\" || exit 1; fi; [[ -p $p && -O $p && ! -L $p ]] || exit 1; exec cat <> \"$p\""]
        stdout: SplitParser {
            onRead: line => {
                if (line.trim())
                    root.toggle("launcher");
            }
        }
    }
    IpcHandler {
        target: "maintenance"
        function reload(): void { Quickshell.reload(false) }
        function busy(): bool { return Notices.locked || Files.busy || Monitor.recording || Utilities.recording || Utilities.busy || Utilities.editing || Appearance.saving }
    }
    IpcHandler {
        target: "panels"
        function notifications(): void {root.toggle("notices")}
        function launcher(): void {
            root.toggle("launcher");
        }
        function settings(): void { root.toggle("settings") }
        function controls(): void {
            root.toggle("center");
        }
    }
}
