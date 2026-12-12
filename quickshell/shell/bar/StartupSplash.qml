import QtQuick
import M3Shapes
import qs.core

// The original four native shapes and pulse, with a continuous turn between
// endpoints. Only this item owns the animation clock, including in Settings.
Rectangle {
    id: splash
    required property var settings
    property real progress: 0
    property real unit: 1
    property bool animate: true
    readonly property bool moving: animate && visible && !Motion.reduced
    readonly property int curve: [Easing.InOutCubic, Easing.OutCubic, Easing.Linear][settings.curve]
    readonly property color ink: [Theme.primary, Theme.secondary, Theme.tertiary, settings.indicatorHex][settings.indicatorRole]
    readonly property color backdrop: [Theme.base, Theme.surface, settings.backgroundHex][settings.backgroundRole]
    color: backdrop
    opacity: 1 - progress

    Item {
        anchors.centerIn: parent
        width: Math.min(splash.settings.indicatorSize * splash.unit, Math.min(splash.width,splash.height) * .58)
        height: width
        scale: 1 - .6 * splash.progress
        MaterialShape {
            id: mark
            anchors.fill: parent
            color: splash.ink
            property int step: 0
            readonly property var names: splash.settings.sequence
            scale: splash.moving ? 1 + .13 * Motion.amplitude * Math.sin(Math.PI * morphProgress) : 1
            function pair(i) {
                step = i % names.length
                beginBatchUpdate()
                fromShape = MaterialShape[names[step]]
                toShape = MaterialShape[names[(step + 1) % names.length]]
                morphProgress = 0
                endBatchUpdate()
            }
            Component.onCompleted: pair(0)
            onNamesChanged: if (names) pair(0)
            RotationAnimator on rotation {
                running: splash.moving
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: Math.max(1, Motion.duration(splash.settings.turnMs))
            }
            SequentialAnimation {
                running: splash.moving
                loops: Animation.Infinite
                NumberAnimation {
                    target: mark
                    property: "morphProgress"
                    from: 0
                    to: 1
                    duration: Math.max(1, Motion.duration(splash.settings.morphMs))
                    easing.type: splash.curve
                }
                ScriptAction { script: mark.pair(mark.step + 1) }
            }
        }
        Text {
            visible: splash.settings.branding
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 24 * splash.unit
            font.family: Theme.sans
            font.pixelSize: Math.max(10, 20 * splash.unit)
            font.weight: Font.DemiBold
            color: splash.ink
            text: "AURAshell"
        }
    }
}
