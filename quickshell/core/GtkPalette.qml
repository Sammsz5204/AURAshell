import QtQuick
import Quickshell
import Quickshell.Io

// GTK 3 and GTK 4 can both read these named colors. Write only on a palette change.
FileView {
    id: palette
    path: Quickshell.shellPath("gtk-palette.generated.css")
    readonly property var roles: ({
            low: Theme.low,
            surface: Theme.surface,
            high: Theme.high,
            text: Theme.textColor,
            variant: Theme.variant,
            primary: Theme.primary,
            ink: Theme.primaryInk,
            container: Theme.primaryContainer,
            secondary: Theme.secondary,
            inverse: Theme.inverse,
            inverse_ink: Theme.inverseInk,
            error: Theme.error,
            error_container: Theme.errorContainer
        })
    function syncColors(missing = false) {
        const css = Object.keys(roles).map(key => "@define-color aura_" + key + " " + roles[key] + ";").join("\n") + "\n";
        if (missing || (loaded && text() !== css))
            setText(css);
    }
    printErrors: false
    onLoadFailed: error => {
        if (error === FileViewError.FileNotFound) Qt.callLater(syncColors, true);
        else console.warn("GTK palette",FileViewError.toString(error))
    }
    onLoaded: Qt.callLater(syncColors)
    onRolesChanged: Qt.callLater(syncColors)

}
