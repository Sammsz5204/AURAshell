pragma ComponentBehavior: Bound
import QtQuick
import M3Shapes
import qs.core
import qs.design
import qs.apps.music

Item {
    id: art
    required property var row
    property string preview: ""
    property bool large: false
    readonly property int face: LauncherConfig.options.shape
    readonly property bool animate: LauncherConfig.options.motion && Motion.allowed("selections")
    readonly property bool music: !!row?.art && !!row?.data?.uri
    MaterialShape {
        visible: !art.music && !art.preview
        anchors.fill: parent
        color: art.row?.provider === "calc" ? Theme.tertiaryContainer : Theme.secondaryContainer
        shape: art.face === 1 ? MaterialShape.Circle : art.face === 2 ? MaterialShape.Clover4Leaf : [MaterialShape.Cookie9Sided, MaterialShape.Square, MaterialShape.PuffyDiamond, MaterialShape.Cookie6Sided][Theme.identityIndex(art.row?.provider || "") % 4]
        animationDuration: art.animate ? Motion.effectsDefault : 0
    }
    Loader {
        anchors.fill: parent
        active: art.music && art.visible
        sourceComponent: Component {
            MusicCover {
                item: art.row?.data || ({})
                large: art.large
                // Launcher artwork tops out at 154 logical px, even in the
                // detail column. Keep decode size fixed while layouts animate.
                pixels: art.large ? 320 : 96
            }
        }
    }
    Loader {
        anchors.fill: parent
        active: !!art.row?.entry && !art.preview
        sourceComponent: Component {
            ApplicationIcon {
                entry: art.row?.entry
                size: Math.round(art.width * .72)
                scale: .74
            }
        }
    }
    Image {
        anchors.fill: parent
        source: art.preview
        asynchronous: true
        sourceSize: Qt.size(340, 340)
        fillMode: Image.PreserveAspectFit
    }
    Text {
        anchors.centerIn: parent
        visible: !art.row?.entry && !art.music && !art.preview
        text: art.row?.emoji || art.row?.glyph || ""
        textFormat: Text.PlainText
        color: art.row?.provider === "calc" ? Theme.tertiaryText : Theme.secondaryText
        font.family: art.row?.emoji ? "Noto Color Emoji" : Theme.mono
        font.pixelSize: Math.max(12, art.width * (art.row?.emoji ? .61 : .49))
    }
}
