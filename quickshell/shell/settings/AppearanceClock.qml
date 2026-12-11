import qs.core
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: face
    required property date time
    property int style: 0
    property real pixels: 76
    property color accent: Theme.primary
    property color foreground: Theme.textColor
    property color dateInk: Theme.variant
    spacing: 3
    GridLayout {
        Layout.alignment: Qt.AlignHCenter
        columns: face.style === 1 ? 1 : 2
        columnSpacing: face.style === 0 ? 5 : 0
        rowSpacing: -Math.round(face.pixels * .22)
        Repeater {
            model: 2
            Text {
                required property int index
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatTime(face.time, index === 0 ? "HH" : "mm") + (face.style === 2 && index === 0 ? ":" : "")
                color: index === 0 ? face.accent : face.foreground
                font.family: face.style === 0 ? Theme.mono : Theme.sans
                font.weight: face.style === 1 ? Font.Black : index === 0 ? Font.DemiBold : Font.Light
                font.pixelSize: face.pixels
                font.letterSpacing: face.style === 0 ? 0 : -face.pixels * .045
            }
        }
    }
    Text {
        Layout.alignment: Qt.AlignHCenter
        text: face.time.toLocaleDateString(Qt.locale("pt_BR"), "ddd, d MMM").toUpperCase()
        color: face.dateInk
        font.family: Theme.sans
        font.weight: Font.DemiBold
        font.letterSpacing: 1
        font.pixelSize: Math.max(10, Math.min(14, face.pixels * .15))
    }
}
