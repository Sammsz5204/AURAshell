pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property var sample: ({})
    Process {
        running: true
        command: ["python3", Quickshell.shellPath("metrics.py")]
        stdout: SplitParser {
            onRead: line => root.sample = JSON.parse(line)
        }
    }
}
