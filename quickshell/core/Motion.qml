pragma Singleton
import QtQuick

// Spatial profiles can reverse from their current position. Color and opacity use bounded easing.
QtObject {
    id: root
    readonly property var prefs: DesktopPrefs.values.motion
    readonly property real amplitude: reduced ? 0 : prefs.intensity/100
    function allowed(category) {return !reduced && prefs[category]!==false}
    readonly property real elasticity:amplitude*prefs.overshoot/65
    function duration(ms) { return reduced ? 0 : Math.round(ms*100/prefs.speed) }
    readonly property bool reduced: Gaming.minimal || prefs.reduce || !prefs.intensity || Application.styleHints.accessibility.motionPreference === Qt.ReducedMotion
    readonly property int contentReleaseMs: 420
    readonly property int selectionMs: duration(115)
    readonly property int panelTravel: Math.round(9*amplitude)
    readonly property real panelRestScale: 1-.025*amplitude

    readonly property var spatialFast: QtObject {
        readonly property real spring: 6.5 * root.prefs.speed/100*root.prefs.response/100
        readonly property real damping: .88-.20*root.elasticity
        readonly property real mass: 1.0
    }
    readonly property var spatialDefault: QtObject {
        readonly property real spring: 4.8 * root.prefs.speed/100*root.prefs.response/100
        readonly property real damping: .92-.17*root.elasticity
        readonly property real mass: 1.0
    }
    readonly property var spatialSlow: QtObject {
        readonly property real spring: 3.2 * root.prefs.speed/100*root.prefs.response/100
        readonly property real damping: .95-.13*root.elasticity
        readonly property real mass: 1.0
    }

    readonly property int effectsFast: duration(100)
    readonly property int effectsDefault: duration(200)
    readonly property int effectsSlow: duration(350)
    readonly property int effectsEasing: Easing.OutCubic

    readonly property int short1: duration(50)
    readonly property int short2: duration(100)
    readonly property int short3: duration(150)
    readonly property int short4: duration(200)
    readonly property int medium1: duration(250)
    readonly property int medium2: duration(300)
    readonly property int medium3: duration(350)
    readonly property int medium4: duration(400)
    readonly property int long1: duration(450)
    readonly property int long2: duration(500)

    readonly property int pressDuration: duration(100)
    readonly property int pressEasingType: Easing.OutCubic
    readonly property int releaseDuration: duration(260)
    readonly property int releaseEasingType: Easing.OutBack
    readonly property real releaseOvershoot: 1.4
    readonly property real pressRadiusRatio: 0.67
    readonly property real hoverRadiusRatio: 1.33
    readonly property int hoverDuration: duration(150)
    readonly property int hoverEasingType: Easing.OutCubic

    readonly property int popupEnterDuration: duration(320)
    readonly property int popupEnterEasingType: Easing.OutBack
    readonly property real popupEnterOvershoot: 1.4
    readonly property int popupEnterFadeDuration: duration(200)
    readonly property int popupExitDuration: duration(200)
    readonly property int popupExitEasingType: Easing.InCubic
    readonly property int popupExitFadeDuration: duration(160)

    function pressedRadius(restRadius) { return restRadius * root.pressRadiusRatio; }
    function hoverRadius(restRadius) { return restRadius * root.hoverRadiusRatio; }
    function pressedRadiusClamped(restRadius, height) {
        const visualRest = Math.min(restRadius, height / 2);
        return visualRest * root.pressRadiusRatio;
    }

}
