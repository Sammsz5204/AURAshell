import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: mini
    property bool compact: false
    radius: compact ? 0 : 26
    color: MusicPalette.panel
    implicitHeight: compact ? 98 : 82
    RowLayout {
        anchors.fill: parent
        anchors.margins: mini.compact ? 10 : 12
        spacing: mini.compact ? 6 : 14
        MusicCover {
            visible: !mini.compact || Music.prefs.compactArt
            item: Music.now
            current: true
            Layout.preferredWidth: mini.compact ? 48 : 56
            Layout.preferredHeight: Layout.preferredWidth
            TapHandler {
                onTapped: Music.open("playing")
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 40
            Layout.preferredWidth: 240
            Layout.maximumWidth: mini.compact ? 450 : 380
            spacing: 1
            MusicLabel {
                Layout.fillWidth: true
                text: Music.now.title || "Aura Music"
                font.pixelSize: mini.compact ? 15 : 17
                font.weight: Font.Bold
            }
            MusicLabel {
                Layout.fillWidth: true
                text: Music.now.artist || Music.now.album || "Biblioteca"
                font.pixelSize: 13
                color: MusicPalette.sub
            }
            TapHandler {
                onTapped: Music.open("playing")
            }
        }
        ColumnLayout {
            visible: !mini.compact && mini.width > 860
            Layout.fillWidth: true
            Layout.preferredWidth: 330
            spacing: 0
            SeekStrip {
                Layout.fillWidth: true
                Layout.preferredHeight: 22
                elapsed: Music.position
                duration: Music.length
                accent: MusicPalette.accent
                remainder: MusicPalette.raised
                onSeek: seconds => Music.seek(seconds)
            }
            RowLayout {
                Layout.fillWidth: true
                MusicLabel {
                    text: Music.time(Music.position)
                    font.pixelSize: 11
                    color: MusicPalette.sub
                }
                Item {
                    Layout.fillWidth: true
                }
                MusicLabel {
                    text: Music.time(Music.length)
                    font.pixelSize: 11
                    color: MusicPalette.sub
                }
            }
        }
        MusicTransport {
            Layout.maximumWidth: 141
        }
        MusicVolume {
            visible: mini.width > 760
            Layout.preferredWidth: 166
            Layout.maximumWidth: 196
        }
        MusicButton {
            flat: true
            glyph: mini.compact ? "󰊓" : "󰕮"
            hint: mini.compact ? "Expandir" : "Minirreprodutor"
            onClicked: Music.open("playing", !mini.compact)
        }
        MusicButton {
            visible: mini.compact
            flat: true
            glyph: "×"
            hint: "Fechar"
            onClicked: Music.close()
        }
    }
    SeekStrip {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 36
        height: 20
        visible: mini.compact
        elapsed: Music.position
        duration: Music.length
        accent: MusicPalette.accent
        remainder: MusicPalette.raised
        onSeek: seconds => Music.seek(seconds)
    }
}
