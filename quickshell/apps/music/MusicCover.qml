pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import Quickshell.Widgets
import M3Shapes

ClippingRectangle {
    id: cover
    required property var item
    property bool current: false
    property bool large: false
    property string url: ""
    readonly property string key: item?.uri || ""
    readonly property string revision: item?.stamp || ""
    readonly property int variant: Theme.identityIndex(item?.album || item?.title || "Aura")
    property int pixels: large ? (Music.prefs.economy ? 420 : 840) : width > 100 ? 300 : 96
    radius: Math.min(width * .18, 22)
    color: Theme.mix(MusicPalette.floor, [MusicPalette.accent, MusicPalette.alt, MusicPalette.contrast][variant], .23)
    function load() {
        if (!current)
            url = Music.askCover(key, revision);
    }
    onKeyChanged: Qt.callLater(load)
    onRevisionChanged: Qt.callLater(load)
    Component.onCompleted: load()
    Connections {
        target: Music
        enabled: !cover.current
        function onArtwork(uri, url) {
            if (uri === cover.key)
                cover.url = url;
        }
    }
    Item {
        anchors.fill: parent
        visible: art.opacity < 1
        MaterialShape {
            anchors.centerIn: parent
            width: parent.width * .79
            height: width
            shape: [MaterialShape.SoftBurst, MaterialShape.Cookie9Sided, MaterialShape.Clover4Leaf][cover.variant]
            color: [MusicPalette.accent, MusicPalette.alt, MusicPalette.contrast][cover.variant]
            animationDuration: Music.transition
        }
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * .32
            height: width
            radius: width / 2
            color: MusicPalette.base
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * .30
                height: width
                radius: width / 2
                color: MusicPalette.ink
            }
        }
    }
    Image {
        id: art
        anchors.fill: parent
        asynchronous: true
        source: cover.current ? Music.cover : cover.url
        sourceSize: Qt.size(cover.pixels, cover.pixels)
        fillMode: Image.PreserveAspectCrop
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Music.transition
            }
        }
    }
}
