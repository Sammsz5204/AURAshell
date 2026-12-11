pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    signal toggle(string name)
    GtkPalette {}
    // The existing Lua binding writes a line to this FIFO. One reader serves
    // every screen; keeping the descriptor open also handles back-to-back writes.
    Process {
        running: true
        command: ["bash", "-c", "p=/tmp/qs_toggle; if [[ ! -e $p ]]; then mkfifo \"$p\" || exit 1; fi; [[ -p $p && -O $p && ! -L $p ]] || exit 1; exec cat <> \"$p\""]
        stdout: SplitParser {
            onRead: line => {
                if (line.trim())
                    root.toggle("launcher");
            }
        }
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
