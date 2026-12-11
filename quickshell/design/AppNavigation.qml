import QtQuick

// Both applications use a compact rail. The Files pane can also force it in split view.
QtObject {
    required property real available
    required property real breakpoint
    required property real expandedWidth
    property int railWidth: 48
    property bool compact: false
    readonly property bool rail: compact || available < breakpoint
    readonly property real extent: rail ? railWidth : expandedWidth
}
