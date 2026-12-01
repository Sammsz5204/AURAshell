import QtQuick
import Quickshell
import Quickshell.Io

// GTK 3 and GTK 4 can both read these named colors. Write only on a palette change.
FileView {
    id: palette
    path: Quickshell.shellPath("gtk-palette.css")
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
    function syncColors() {
        const css = Object.keys(roles).map(key => "@define-color aura_" + key + " " + roles[key] + ";").join("\n") + "\n";
        if (loaded && text() !== css)
            setText(css);
    }
    onLoaded: Qt.callLater(syncColors)
    onRolesChanged: Qt.callLater(syncColors)
    onSaved: Quickshell.execDetached(["swaync-client", "--skip-wait", "--reload-css"])
}
