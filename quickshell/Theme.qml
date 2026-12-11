pragma Singleton
import QtQuick

QtObject {
    function mix(a: color, b: color, amount: real): color {
        return Qt.rgba(a.r + (b.r - a.r) * amount, a.g + (b.g - a.g) * amount, a.b + (b.b - a.b) * amount, 1);
    }
    // A small chroma floor keeps grey wallpaper seeds usable as accents.
    property color animatedSeed:Appearance.seed
    Behavior on animatedSeed {ColorAnimation {duration:Motion.allowed("wallpaper") && DesktopPrefs.values.components.wallStyle!==2 ? Appearance.duration : 0;easing.type:Easing.InOutCubic}}
    readonly property real hue: animatedSeed.hslSaturation > 0.07 ? animatedSeed.hslHue : (Colors.bg.hslHue >= 0 ? Colors.bg.hslHue : 0.66)
    function tone(turn: real, saturation: real, light: real): color {
        return Qt.hsla((hue + turn + 1) % 1, saturation, light, 1);
    }
    // Switch tone families without decoding the wallpaper again.
    readonly property int scheme: DesktopPrefs.values.components.scheme
    readonly property bool light: scheme===1 || (scheme===2 && Application.styleHints.colorScheme===Qt.Light)
    function pair(turn, saturation, dark, bright) { return tone(turn,saturation,light ? bright : dark) }
    readonly property color base: pair(0,.12,.066,.968)
    readonly property color low: pair(0,.12,.095,.941)
    readonly property color surface: pair(0,.13,.145,.901)
    readonly property color high: pair(0,.14,.207,.857)
    readonly property color highest: pair(0,.15,.276,.797)
    readonly property color textColor: pair(0,.14,.955,.085)
    readonly property color variant: pair(0,.12,.79+.04*Appearance.contrast,.268-.03*Appearance.contrast)
    readonly property color primary: pair(0,.65,.77,.265)
    readonly property color primaryInk: pair(0,.51,.107,.986)
    readonly property color primaryContainer: pair(0,.39,.225,.84)
    readonly property color primaryText: pair(0,.65,.91,.137)
    readonly property color secondary: pair(.10,.47,.76,.265)
    readonly property color secondaryInk: pair(.10,.42,.105,.986)
    readonly property color secondaryContainer: pair(.10,.28,.218,.848)
    readonly property color secondaryText: pair(.10,.49,.905,.13)
    readonly property color tertiary: pair(.46,.60,.81,.285)
    readonly property color tertiaryInk: pair(.46,.48,.12,.985)
    readonly property color tertiaryContainer: pair(.46,.30,.215,.872)
    readonly property color tertiaryText: pair(.46,.53,.916,.147)
    readonly property color error: light ? "#982b27" : "#ffb4ac"
    readonly property color errorContainer: light ? "#ffdad5" : "#592d2a"
    readonly property color warning: light ? "#775008" : "#f3cd83"
    readonly property color outline: pair(0,.105,.59,.43)
    readonly property color outlineVariant: pair(0,.10,.31,.72)
    readonly property color inverse: pair(0,.23,.904,.156)
    readonly property color inverseInk: pair(0,.32,.12,.955)
    function identityIndex(name) {
        let code=0
        for (let i=0;i<name.length;i++) code=(code*31+name.charCodeAt(i))|0
        return Math.abs(code)%3
    }
    function stateLayer(fill: color, ink: color, hover: bool, press: bool): color {
        return mix(fill, ink, press ? .17 : hover ? .09 : 0);
    }
    readonly property real disabledOpacity: .46
    readonly property var families: Qt.fontFamilies()
    readonly property string sans: ["Google Sans Flex","Roboto Flex","Adwaita Sans","Noto Sans"].find(f=>families.includes(f)) || "sans-serif"
    readonly property int desktopCorner: [corner,14,32][DesktopPrefs.values.components.shape]
    readonly property int desktopGap: [gap,5,12][DesktopPrefs.values.components.density]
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
