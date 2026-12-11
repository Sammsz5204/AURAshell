import qs.core
import QtQuick
import "../core/TypeStyle.js" as Styles

Item {
    id: box
    property string role: Styles.roleFor(scope)
    property string scope: "widgets"
    property var localStyle: ({})
    property var style: Typography.effective(scope, localStyle, role)
    property font font
    property real lineHeight: 1
    property bool fitNatural: false
    property int fontSizeMode: Text.FixedSize
    property alias minimumPixelSize: glyph.minimumPixelSize
    property alias maximumLineCount: glyph.maximumLineCount
    property alias text: glyph.text
    property alias color: glyph.color
    property alias horizontalAlignment: glyph.horizontalAlignment
    property alias verticalAlignment: glyph.verticalAlignment
    property alias wrapMode: glyph.wrapMode
    property alias textFormat: glyph.textFormat
    property alias elide: glyph.elide
    readonly property alias truncated: glyph.truncated
    readonly property bool customized: Object.keys(style).length > 0
    readonly property string family: style.family && Theme.families.includes(style.family) ? style.family : font.family || Theme.sans
    FontInfo {
        id: info
        font.family: box.family
        font.weight: box.style.weight ?? box.font.weight
    }
    readonly property var widthAxis: style.width !== undefined ? Styles.axis(info.variableAxes, "wdth") : null
    readonly property var weightAxis: style.weight !== undefined ? Styles.axis(info.variableAxes, "wght") : null
    readonly property real sx: (style.xScale ?? 100) / 100 * (widthAxis ? 1 : (style.width ?? 100) / 100)
    readonly property real sy: (style.yScale ?? 100) / 100
    // Qt's multiline Fit can overlook extra line height. Measure the complete
    // unwrapped run, then fit its transformed footprint inside the caller's slot.
    readonly property real fit: fitNatural ? Math.min(1,
        width / Math.max(1, glyph.implicitWidth * sx),
        height / Math.max(1, glyph.implicitHeight * sy)) : 1
    implicitWidth: Math.ceil(glyph.implicitWidth * sx)
    implicitHeight: Math.ceil(glyph.implicitHeight * sy)
    Text {
        id: glyph
        // Fit in glyph coordinates first. The scale then maps this box into its allocated slot.
        width: box.fitNatural ? implicitWidth : box.width / box.sx
        height: box.fitNatural ? implicitHeight : box.height / box.sy
        x: box.fitNatural ? (box.width - width * box.sx * box.fit) * (horizontalAlignment === Text.AlignRight ? 1 : horizontalAlignment === Text.AlignHCenter ? .5 : 0) : 0
        y: box.fitNatural ? (box.height - height * box.sy * box.fit) / 2 : 0
        transform: Scale { xScale: box.sx * box.fit; yScale: box.sy * box.fit }
        textFormat: Text.PlainText
        verticalAlignment: Text.AlignVCenter
        font.family: box.family
        font.weight: box.style.weight ?? box.font.weight
        font.pixelSize: Math.max(1, box.style.size ?? box.font.pixelSize)
        font.letterSpacing: box.style.spacing ?? box.font.letterSpacing
        font.capitalization: box.font.capitalization
        font.variableAxes: {
            const axes = {}
            if (box.widthAxis) axes.wdth = Math.max(box.widthAxis.minimumValue, Math.min(box.widthAxis.maximumValue, box.style.width))
            if (box.weightAxis) axes.wght = Math.max(box.weightAxis.minimumValue, Math.min(box.weightAxis.maximumValue, box.style.weight))
            if (box.style.axes) for (const a of info.variableAxes) {
                const tag=String(a.tag), value=box.style.axes[tag]
                if (Number.isFinite(value) && tag!=="wght" && tag!=="wdth")
                    axes[tag]=Math.max(a.minimumValue,Math.min(a.maximumValue,value))
            }
            return axes
        }
        lineHeight: box.style.leading ?? box.lineHeight
        fontSizeMode: box.fitNatural ? Text.FixedSize : box.customized ? Text.Fit : box.fontSizeMode
        minimumPixelSize: 1
    }
}
