pragma Singleton
import qs.core
import QtQuick
import Quickshell

QtObject {
    id: palette
    readonly property bool light: Music.prefs.appearance ? Music.prefs.appearance === 2 : Theme.light
    readonly property bool tinted: Music.prefs.dynamic && !!Music.cover && seed.hslSaturation > .065
    readonly property color seed: Theme.mix(fromSeed, toSeed, progress)
    property color fromSeed: Theme.primary
    property color toSeed: Theme.primary
    property real progress: 1
    readonly property NumberAnimation blend: NumberAnimation {
        target: palette
        property: "progress"
        from: 0
        to: 1
        duration: Music.transition
        easing.type: Easing.OutCubic
    }
    readonly property ColorQuantizer sampler: ColorQuantizer {
        source: Music.presented && Music.prefs.dynamic ? Music.cover : ""
        depth: 3
        rescaleSize: 36
        onColorsChanged: {
            if (!colors.length || source.toString() !== Music.cover)
                return;
            palette.fromSeed = palette.seed.hslSaturation > .065 ? palette.seed : Theme.primary;
            palette.toSeed = Array.from(colors).sort((a, b) => palette.score(b) - palette.score(a))[0];
            palette.blend.restart();
        }
    }
    function score(c) {
        return c.hslSaturation - Math.abs(.5 - c.hslLightness) * .65;
    }
    function tone(turn, saturation, dark, bright) {
        const hue = tinted ? seed.hslHue : Theme.hue;
        return Qt.hsla((hue + turn + 1) % 1, saturation, light ? bright : dark, 1);
    }
    readonly property bool globalTheme: !tinted && Music.prefs.appearance === 0
    property color base: globalTheme ? Theme.base : tone(0, .18, .068, .965)
    property color floor: globalTheme ? Theme.low : tone(0, .16, .112, .926)
    property color raised: globalTheme ? Theme.surface : tone(0, .19, .172, .87)
    property color panel: globalTheme ? Theme.primaryContainer : tone(0, .32, .208, .835)
    property color accent: globalTheme ? Theme.primary : tone(0, .75, .77, .222)
    property color accentInk: globalTheme ? Theme.primaryInk : tone(0, .55, .105, .99)
    property color ink: globalTheme ? Theme.textColor : tone(0, .17, .95, .09)
    property color sub: globalTheme ? Theme.variant : tone(0, .15, .753, .30)
    property color alt: globalTheme ? Theme.secondary : tone(.13, .68, .79, .222)
    property color contrast: globalTheme ? Theme.tertiary : tone(.48, .65, .80, .24)

    // Semantic aliases for shared AURA selectors and switches.
    readonly property color surface: floor
    readonly property color high: raised
    readonly property color highest: panel
    readonly property color textColor: ink
    readonly property color variant: sub
    readonly property color primary: accent
    readonly property color primaryContainer: panel
    readonly property color primaryInk: accentInk
    readonly property color primaryText: ink
    readonly property color outline: sub
    readonly property color outlineVariant: raised
}
