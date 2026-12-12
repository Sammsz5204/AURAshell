import QtQuick
import qs.core

Rectangle {
    property var look: ({})
    property string fallback: "low"
    property int rounding: 20
    color: Composition.color(look.tone || fallback, look.alpha)
    radius: look.radius ?? rounding
    topLeftRadius: look.tl ?? radius
    topRightRadius: look.tr ?? radius
    bottomLeftRadius: look.bl ?? radius
    bottomRightRadius: look.br ?? radius
    border.width: look.line || 0
    border.color: Composition.color(look.stroke || "primary")
    readonly property int cap: Math.max(topLeftRadius, topRightRadius, bottomLeftRadius, bottomRightRadius)
}
