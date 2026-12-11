pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import M3Shapes

Item {
    id: face
    required property var module
    required property date moment
    required property color ink
    required property color tone
    property bool shaped: false
    property bool reduced: false
    property var typography: Typography.effective("clock", module.typography)
    readonly property int kind: module.style
    readonly property string hours: String(module.hour12 ? moment.getHours() % 12 || 12 : moment.getHours()).padStart(2, "0")
    readonly property string mins: Qt.formatTime(moment, "mm")
    readonly property string secs: Qt.formatTime(moment, "ss")
    readonly property bool stacked: kind === 0 || kind === 4
    readonly property int alignment: [Text.AlignLeft, Text.AlignHCenter, Text.AlignRight][module.align]
    readonly property string typeface: [Theme.sans, Theme.mono, "serif"][module.font]
    readonly property bool footer: module.showDate || module.hour12 || module.seconds && (stacked || kind === 2)
    Loader {
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height) * .99
        height: width
        active: !face.shaped && face.kind === 4 && face.module.back && face.module.shape === 0
        sourceComponent: MaterialShape {
            opacity: face.module.opacity
            color: face.tone
            shape: MaterialShape.Cookie9Sided
            animationDuration: face.reduced ? 0 : Motion.effectsDefault
        }
    }
    Loader {
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height) * Math.min(.98, .8 * face.module.scale)
        height: width
        active: face.kind === 3
        sourceComponent: Item {
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: face.module.back ? face.tone : "transparent"
                opacity: face.module.opacity
            }
            Repeater {
                model: 12
                Item {
                    required property int index
                    anchors.fill: parent
                    rotation: index * 30
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: parent.height * .07
                        width: parent.width * .023
                        height: parent.height * (index % 3 === 0 ? .09 : .045)
                        radius: width / 2
                        color: face.ink
                    }
                }
            }
            Repeater {
                model: face.module.seconds ? 3 : 2
                Item {
                    required property int index
                    anchors.fill: parent
                    rotation: index === 0 ? (face.moment.getHours() % 12 + face.moment.getMinutes() / 60) * 30 : index === 1 ? face.moment.getMinutes() * 6 : face.moment.getSeconds() * 6
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.verticalCenter
                        width: parent.width * (index === 2 ? .012 : .035)
                        height: parent.height * [.21, .32, .37][index]
                        radius: width / 2
                        color: face.ink
                    }
                }
            }
        }
    }
    Loader {
        anchors.fill: parent
        anchors.margins: 4
        anchors.bottomMargin: face.footer ? Math.max(14, parent.height * .14) : 4
        active: face.kind === 2
        sourceComponent: Row {
            id: pair
            spacing: 3
            Repeater {
                model: 2
                Rectangle {
                    required property int index
                    width: (pair.width - pair.spacing) / 2
                    height: pair.height
                    radius: Math.min(width, height) * .24
                    topLeftRadius: index ? 4 : radius
                    bottomLeftRadius: index ? 4 : radius
                    topRightRadius: index ? radius : 4
                    bottomRightRadius: index ? radius : 4
                    readonly property color tint: Theme.mix(face.tone, face.ink, index ? .19 : .06)
                    color: !face.shaped && face.module.back ? Qt.rgba(tint.r, tint.g, tint.b, face.module.opacity) : "transparent"
                    GlyphLabel {
                        fitNatural: true
                        implicitWidth: 0
                        implicitHeight: 0
                        style: face.typography
                        anchors.fill: parent
                        anchors.margins: 3
                        text: parent.index ? face.mins : face.hours
                        horizontalAlignment: face.alignment
                        verticalAlignment: Text.AlignVCenter
                        color: face.ink
                        font.family: face.typeface
                        font.weight: face.module.bold ? Font.Black : Font.Light
                        font.letterSpacing: face.module.tracking
                        font.pixelSize: Math.max(12, Math.min(width * .72, height * .75) * face.module.scale)
                        fontSizeMode: Text.Fit
                        minimumPixelSize: 10
                    }
                }
            }
        }
    }
    GlyphLabel {
        fitNatural: true
        implicitWidth: 0
        implicitHeight: 0
        style: face.typography
        visible: face.kind !== 3 && face.kind !== 2
        anchors.fill: parent
        anchors.margins: 4
        anchors.bottomMargin: face.footer ? Math.max(12, parent.height * .12) : 4
        text: face.stacked ? face.hours + "\n" + face.mins : face.hours + ":" + face.mins + (face.module.seconds ? ":" + face.secs : "")
        horizontalAlignment: face.alignment
        verticalAlignment: Text.AlignVCenter
        lineHeight: .81
        color: face.ink
        font.family: face.typeface
        font.weight: face.module.bold ? (face.kind === 5 ? Font.Medium : Font.Black) : Font.Light
        font.letterSpacing: face.module.tracking
        font.pixelSize: Math.max(12, Math.min(height * (face.stacked ? .55 : .8), width * (face.stacked ? .52 : face.module.seconds ? .20 : .31)) * face.module.scale)
        fontSizeMode: Text.Fit
        minimumPixelSize: 10
    }
    GlyphLabel {
        fitNatural: true
        implicitWidth: 0
        implicitHeight: 0
        style: face.typography
        anchors.left: parent.left
        anchors.right: parent.right
        horizontalAlignment: Text.AlignHCenter
        height: Math.max(10, parent.height * .12)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 3
        text: [face.module.seconds && (face.stacked || face.kind === 2) ? ":" + face.secs : "", face.module.hour12 ? (face.moment.getHours() < 12 ? "AM" : "PM") : "", face.module.showDate ? Qt.formatDate(face.moment, "ddd, d MMM") : ""].filter(Boolean).join("  ")
        color: face.ink
        font.family: Theme.sans
        font.pixelSize: Math.max(10, Math.min(18, parent.height * .1))
    }
}
