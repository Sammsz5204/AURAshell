pragma Singleton
import QtQuick

QtObject {
    function mix(a: color, b: color, amount: real): color {
        return Qt.rgba(a.r + (b.r - a.r) * amount, a.g + (b.g - a.g) * amount, a.b + (b.b - a.b) * amount, 1);
    }
    // A small chroma floor keeps grey wallpaper seeds usable as accents.
    readonly property real hue: Appearance.seed.hslSaturation > 0.07 ? Appearance.seed.hslHue : (Colors.bg.hslHue >= 0 ? Colors.bg.hslHue : 0.66)
    function tone(turn: real, saturation: real, light: real): color {
        return Qt.hsla((hue + turn + 1) % 1, saturation, light, 1);
    }
    readonly property color base: mix(tone(0, .12, .065), Colors.bg, .16 - .06 * Appearance.contrast)
    readonly property color low: mix(base, tone(0, .13, .50), .09)
    readonly property color surface: mix(base, tone(0, .14, .55), .20)
    readonly property color high: mix(base, tone(0, .17, .61), .31)
    readonly property color highest: mix(high, textColor, .12)
    readonly property color textColor: tone(0, .25, .94)
    readonly property color variant: tone(0, .16, .78 + .07 * Appearance.contrast)
    readonly property color primary: tone(0, .67, .76 + .04 * Appearance.contrast)
    readonly property color primaryInk: tone(0, .57, .12)
    readonly property color primaryContainer: tone(0, .35, .23)
    readonly property color primaryText: tone(0, .61, .88)
    readonly property color secondary: tone(.29, .46, .75)
    readonly property color secondaryInk: tone(.29, .43, .11)
    readonly property color secondaryContainer: tone(.29, .26, .22)
    readonly property color secondaryText: tone(.29, .45, .88)
    readonly property color tertiary: tone(-.13, .68, .81)
    readonly property color tertiaryInk: tone(-.13, .50, .13)
    readonly property color tertiaryContainer: tone(-.13, .34, .24)
    readonly property color tertiaryText: tone(-.13, .60, .90)
    readonly property color error: "#ffb3aa"
    readonly property color errorContainer: "#59302e"
    readonly property color warning: "#f3cd83"
    readonly property color outline: tone(0, .13, .55)
    readonly property color outlineVariant: tone(0, .12, .31)
    readonly property color inverse: tone(0, .38, .90)
    readonly property color inverseInk: tone(0, .28, .12)
    function stateLayer(fill: color, ink: color, hover: bool, press: bool): color {
        return mix(fill, ink, press ? .17 : hover ? .09 : 0);
    }
    readonly property real disabledOpacity: .46
    readonly property string sans: "Adwaita Sans"
    readonly property string mono: "JetBrainsMono Nerd Font"
    readonly property int micro: 10
    readonly property int caption: 12
    readonly property int body: 14
    readonly property int headline: 20
    readonly property int title: 26
    readonly property int display: 54
    readonly property int seam: 3
    readonly property int gap: 8
    readonly property int gutter: 12
    readonly property int inset: 18
    readonly property int joined: 5
    readonly property int smallCorner: 11
    readonly property int corner: 24
    readonly property int arch: 32
}
