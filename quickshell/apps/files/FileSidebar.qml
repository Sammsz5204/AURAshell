pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import M3Shapes

Flickable {
    id: rail
    required property bool compact
    readonly property var pane: Files.current
    readonly property var locations: [["@home", "Início", "󰋜"], [Files.home, "Pasta pessoal", "󰉋"], ["@recent", "Recentes", "󰥔"], ...Files.places.slice(0, 6).map(r => [r.path, r.name, ({
                        DOWNLOAD: "󰇚",
                        DESKTOP: "󰇄",
                        MUSIC: "󰝚",
                        PICTURES: "󰉏",
                        VIDEOS: "󰕧",
                        DOCUMENTS: "󰈙"
                    })[r.tag]]), ["@trash", "Lixeira", "󰆴"]]
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentHeight: stack.implicitHeight + 8
    contentWidth: width
    ScrollBar.vertical: ScrollBar {}
    component Place: AbstractButton {
        id: place
        required property string path
        required property string iconText
        property var device: null
        property bool star: false
        readonly property bool chosen: !!path && path === rail.pane.path
        readonly property string sizeInfo: device?.total ? Files.bytes(device.total - device.free) + " de " + Files.bytes(device.total) + " · " + Files.bytes(device.free) + " livres" : ""
        focusPolicy: Qt.TabFocus
        hoverEnabled: true
        Layout.fillWidth: true
        implicitHeight: sizeInfo && !rail.compact ? 51 : 39
        Accessible.name: text
        Accessible.selected: chosen
        onClicked: {
            if (path)
                rail.pane.go(path);
            else if (device?.mount)
                Files.send("device", {
                    action: "mount",
                    key: device.key,
                    name: device.name
                });
        }
        enabled: !!path || !!device?.mount
        background: SegmentFace {
            color: Theme.stateLayer(place.chosen || target.containsDrag ? Theme.primaryContainer : Theme.low, Theme.primaryText, place.hovered || place.visualFocus, place.down)
            outer: 21
            selected: place.chosen
            pressed: place.down
            opacity: place.chosen || place.hovered || place.down || place.visualFocus || target.containsDrag ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.selectionMs
                }
            }
        }
        contentItem: RowLayout {
            spacing: 8
            FileLabel {
                Layout.leftMargin: rail.compact ? 0 : 13
                Layout.alignment: Qt.AlignCenter
                text: place.iconText
                font.family: Theme.mono
                font.pixelSize: 19
                color: place.chosen ? Theme.primary : Theme.variant
            }
            ColumnLayout {
                visible: !rail.compact
                spacing: 0
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                FileLabel {
                    Layout.fillWidth: true
                    text: place.text
                    color: place.chosen ? Theme.primaryText : Theme.textColor
                    font.weight: place.chosen ? Font.Bold : Font.Medium
                }
                FileLabel {
                    Layout.fillWidth: true
                    visible: !!place.sizeInfo
                    text: place.sizeInfo
                    font.pixelSize: 11
                    color: Theme.variant
                }
            }
            FileButton {
                visible: !rail.compact && place.device?.unmount === true && place.device?.eject === true
                Layout.preferredWidth: 28
                glyph: "󰆨"
                hint: "Desmontar"
                onClicked: Files.send("device", {
                    key: place.device.key,
                    name: place.device.name,
                    action: "unmount"
                })
            }
            FileButton {
                visible: !rail.compact && (place.star || !!place.device?.unmount || !!place.device?.eject)
                Layout.preferredWidth: 30
                glyph: place.star ? "×" : "󰇪"
                hint: place.star ? "Desafixar" : "Remover com segurança"
                onClicked: if (place.star)
                    Files.star(place.path)
                else
                    Files.send("device", {
                        key: place.device.key,
                        name: place.device.name,
                        action: place.device.eject ? "eject" : "unmount"
                    })
            }
        }
        ToolTip.visible: hovered
        ToolTip.delay: 600
        ToolTip.text: text + (sizeInfo ? " · " + sizeInfo : "")
        FileDrop {
            id: target
            destination: place.path
        }
    }
    ColumnLayout {
        id: stack
        width: rail.width - 4
        spacing: 3
        Repeater {
            model: rail.locations
            Place {
                required property var modelData
                path: modelData[0]
                text: modelData[1]
                iconText: modelData[2]
            }
        }
        FileLabel {
            visible: !!Files.prefs.favorites.length && !rail.compact
            Layout.leftMargin: 13
            Layout.topMargin: 15
            text: "Fixadas"
            color: Theme.secondary
            font.weight: Font.Bold
            font.pixelSize: 13
        }
        Repeater {
            model: Files.prefs.favorites
            Place {
                required property string modelData
                path: modelData
                text: Files.name(path)
                iconText: "󰐃"
                star: true
            }
        }
        FileLabel {
            visible: Files.prefs.storage && !rail.compact
            Layout.topMargin: 15
            Layout.leftMargin: 13
            text: "Armazenamento"
            color: Theme.secondary
            font.weight: Font.Bold
            font.pixelSize: 13
        }
        Repeater {
            model: Files.prefs.storage ? Files.devices : []
            Place {
                required property var modelData
                path: modelData.path
                text: modelData.name
                iconText: path ? "󰋊" : "󰕓"
                device: modelData
            }
        }
    }
}
