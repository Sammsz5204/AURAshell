import qs.core
import QtQuick
import QtQuick.Shapes

Item {
    id: weather
    required property var forecast
    required property var module
    required property color ink
    required property color accent
    Accessible.role: Accessible.StaticText
    Accessible.name: known ? (forecast.city || "Clima") + ", " + forecast.temp + "°" : "Clima indisponível"
    readonly property bool known: Number.isFinite(forecast.temp)
    readonly property bool extra: known && module.forecast && !!forecast.next?.length
    readonly property bool night: known && forecast.day === false && code <= 1
    readonly property int code: forecast.code ?? -1
    readonly property string symbol: !known ? "󰖐" : code <= 1 ? (forecast.day === false ? "󰖔" : "󰖙") : code <= 3 ? "󰖐" : code <= 48 ? "󰖑" : code >= 95 ? "󰖓" : (code >= 71 && code <= 77 || code >= 85 && code <= 86) ? "󰖘" : "󰖗"
    readonly property real foot: extra ? height * .18 : 0
    readonly property real body: height - foot
    GlyphLabel {
        x: weather.width * .08
        width: weather.width * .90
        height: weather.body * .59
        text: weather.known ? weather.forecast.temp + "°" : "—"
        fitNatural: true
        localStyle: weather.module.typography || ({})
        font.family: Theme.sans
        font.pixelSize: Math.max(1, height * 1.28 * weather.module.scale)
        font.weight: Font.Light
        horizontalAlignment: Text.AlignHCenter
        color: weather.ink
    }
    Text {
        x: weather.width * .04
        y: weather.body * .56
        width: weather.width * .55
        height: weather.body * .44
        visible: !weather.night
        text: weather.symbol
        font.family: Theme.mono
        font.pixelSize: Math.max(1, Math.min(width, height) * 1.12)
        fontSizeMode: Text.Fit
        minimumPixelSize: 1
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: weather.accent
    }
    Item {
        visible: weather.night
        x: weather.width * .06
        y: weather.body * .55
        width: Math.min(weather.width * .54, weather.body * .45)
        height: width
        Shape {
            width: 100
            height: 100
            scale: parent.width / 100
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: weather.accent
                PathSvg {
                    path: "M 52 3 C 36 26 40 52 59 67 C 70 76 82 78 96 75 C 84 98 54 105 31 93 C 6 81 -2 54 8 31 C 15 14 33 3 52 3 Z"
                }
            }
        }
    }
    GlyphLabel {
        visible: weather.extra
        y: weather.body
        width: weather.width
        height: weather.foot
        text: "Amanhã  " + (weather.forecast.next?.[0] ?? "—") + "°"
        localStyle: weather.module.typography || ({})
        font.family: Theme.sans
        font.pixelSize: Math.min(18, height * .85)
        color: weather.ink
        fitNatural: true
        horizontalAlignment: Text.AlignHCenter
    }
}
