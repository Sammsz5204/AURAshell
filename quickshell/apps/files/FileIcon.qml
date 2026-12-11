import qs.core
import QtQuick
import Quickshell.Widgets

Item {
    id: icon
    required property var item
    property bool small: false
    property bool allowThumb: true
    property string source: ""
    readonly property string cacheKey: item ? item.path + "#" + item.revision : ""
    readonly property bool show: visible && allowThumb && Files.prefs.thumbnails && !small && [2,3,5].includes(type)
    readonly property int type: !item ? 0 : item.dir ? 1 : item.mime.startsWith("image/") ? 2 : item.mime.startsWith("video/") ? 3 : item.mime.startsWith("audio/") ? 4 : item.mime === "application/pdf" ? 5 : item.mime.startsWith("text/") ? 6 : /zip|tar|compressed/.test(item.mime) ? 7 : 0
    readonly property color ink: [Theme.variant, [Theme.primary, Theme.secondary, Theme.tertiary][Theme.identityIndex(item?.name || "")], Theme.tertiary, Theme.secondary, Theme.tertiary, Theme.error, Theme.secondary, Theme.warning][type]
    property string subscribed: ""
    function load() {
        const next = show ? cacheKey : "";
        if (subscribed === next) return;
        Files.releaseThumbnail(subscribed);
        subscribed = next;
        source = show ? Files.thumbnail(item) : "";
    }
    Component.onDestruction: Files.releaseThumbnail(subscribed)
    onCacheKeyChanged: Qt.callLater(load)
    onShowChanged: Qt.callLater(load)
    Component.onCompleted: load()
    Connections {
        target: Files
        enabled: icon.show
        function onPhoto(key, url) {
            if (key === icon.cacheKey)
                icon.source = url;
        }
    }
    Item {
        anchors.centerIn: parent
        width: Math.min(parent.height, parent.width)
        height: width
        visible: !icon.source || pic.status !== Image.Ready
        Item {
            visible: icon.type === 1 && !icon.small
            width: parent.width * .93
            height: width * .77
            anchors.centerIn: parent
            Rectangle {
                width: parent.width * .54
                height: parent.height * .65
                radius: height * .24
                color: icon.ink
            }
            Rectangle {
                y: parent.height * .14
                width: parent.width
                height: parent.height * .85
                radius: height * .2
                color: Theme.mix(icon.ink, Theme.base, .35)
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * .24
                width: parent.width * .82
                height: parent.height * .51
                radius: height * .21
                color: Theme.textColor
            }
            Rectangle {
                y: parent.height * .32
                width: parent.width
                height: parent.height * .68
                radius: height * .23
                topRightRadius: height * .12
                color: icon.ink
            }
        }
        FileLabel {
            anchors.centerIn: parent
            visible: icon.type !== 1 || icon.small
            text: ["󰈔", "󰉋", "󰈟", "󰈫", "󰈣", "󰈦", "󰈙", "󰗄"][icon.type]
            font.family: Theme.mono
            font.pixelSize: Math.max(10, Math.floor(parent.height * .82))
            color: icon.ink
        }
    }
    ClippingRectangle {
        anchors.fill: parent
        radius: Math.min(17, width * .15)
        visible: !!icon.source
        color: "transparent"
        Image {
            id: pic
            anchors.fill: parent
            source: icon.source
            sourceSize: Qt.size(256, 256)
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.effectsDefault
                }
            }
        }
    }
    Rectangle {
        visible: !!icon.item?.link
        width: Math.min(24, Math.max(13, parent.height * .34))
        height: width
        radius: width / 2
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        color: icon.item?.broken ? Theme.errorContainer : Theme.highest
        FileLabel {
            anchors.centerIn: parent
            text: icon.item?.broken ? "!" : "↗"
            font.pixelSize: parent.height * .82
        }
    }
}
