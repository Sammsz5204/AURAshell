pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: palette
    property var generated: ({})
    FileView {
        // Resolve the cached palette before Theme binds its first animated seed.
        blockLoading: true
        Component.onCompleted: text()
        path: Quickshell.shellPath("palette.generated.json")
        printErrors: false
        onLoadFailed: error => {
            if (error !== FileViewError.FileNotFound) console.warn("Palette configuration",FileViewError.toString(error))
        }
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { palette.generated = JSON.parse(text()) }
            catch (e) { console.warn("Invalid generated palette") }
        }
    }
    readonly property color bg: generated.bg || "#161C19"
    readonly property color surface: generated.surface || "#383e3b"
    readonly property color fg: generated.fg || "#cfdae2"
    readonly property color muted: generated.muted || "#676b69"

    readonly property color accent: generated.accent || "#353236"
    readonly property color red: generated.red || "#58453B"
    readonly property color yellow: generated.yellow || "#987159"
    readonly property color green: generated.green || "#B9926E"
    readonly property color blue: generated.blue || "#DBBB96"

    readonly property color brightRed: generated.brightRed || "#8a7c75"
    readonly property color brightGreen: generated.brightGreen || "#ceb299"
    readonly property color brightBlue: generated.brightBlue || "#e5cfb5"
}
