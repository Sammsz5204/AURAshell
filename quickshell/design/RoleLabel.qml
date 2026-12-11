import qs.core
import QtQuick
import "../core/TypeStyle.js" as Styles

GlyphLabel {
    id: label
    readonly property var metrics: Styles.metrics[role] || Styles.metrics.body
    font.family: role === "mono" ? Theme.mono : Theme.sans
    font.pixelSize: metrics[0]
    font.weight: metrics[1]
    font.letterSpacing: metrics[2]
    color: Theme.textColor
    elide: Text.ElideRight
}
