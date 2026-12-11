pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: player
    required property bool immersive
    signal expand
    readonly property bool side: width >= 760
    readonly property bool horizontal: width >= 680 && (side || !Music.drawer)
    readonly property bool small: height < 580 || width < 540
    readonly property bool favorite: Music.favorites.includes(Music.uri)
    readonly property bool spectrum: horizontal && !small && Music.prefs.spectrum && !Music.prefs.economy && !Motion.reduced && Music.presented && !Music.mini && Music.play && !Music.drawer
    radius: 32
    color: MusicPalette.floor
    clip: true
    DataLease {
        key: "spectra"
        active: player.spectrum
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: player.small ? 12 : 22
        spacing: player.small ? 6 : 14
        RowLayout {
            Layout.fillWidth: true
            spacing: 3
            MusicButton {
                text: "Faixa"
                chosen: !Music.drawer
                first: true
                last: false
                onClicked: Music.drawer = ""
            }
            MusicButton {
                text: "Fila" + (Music.now.total ? "  " + Music.now.total : "")
                chosen: Music.drawer === "queue"
                first: false
                last: false
                onClicked: Music.drawer = chosen ? "" : "queue"
            }
            MusicButton {
                text: "Letra"
                chosen: Music.drawer === "lyrics"
                first: false
                onClicked: Music.drawer = chosen ? "" : "lyrics"
            }
            Item {
                Layout.fillWidth: true
            }
            MusicButton {
                flat: true
                glyph: "󰐕"
                hint: "Adicionar à playlist"
                enabled: !!Music.uri
                onClicked: Music.editList("insert", null, [Music.uri])
            }
            MusicButton {
                flat: true
                glyph: player.immersive ? "󰊔" : "󰊓"
                hint: "Tela cheia"
                onClicked: player.expand()
            }
        }
        GridLayout {
            id: main
            columns: player.horizontal ? 2 : 1
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            Layout.minimumHeight: 0
            columnSpacing: player.immersive ? 55 : 22
            rowSpacing: 6
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 450
                Layout.preferredHeight: 300
                Layout.minimumHeight: 0
                Layout.minimumWidth: 0
                Loader {
                    anchors.centerIn: parent
                    width: Math.max(1, Math.min(parent.width, parent.height, 720))
                    height: width
                    active: !Music.drawer
                    sourceComponent: MusicArtwork {}
                    onLoaded: artIntro.restart()
                    NumberAnimation {
                        id: artIntro
                        target: parent
                        property: "opacity"
                        from: .4
                        to: 1
                        duration: Music.transition
                    }
                }
                Loader {
                    id: drawer
                    anchors.fill: parent
                    active: !!Music.drawer
                    sourceComponent: Music.drawer === "queue" ? queue : lyrics
                    onLoaded: reveal.restart()
                    transform: Translate {
                        id: slide
                    }
                    ParallelAnimation {
                        id: reveal
                        NumberAnimation {
                            target: drawer
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: Music.transition
                        }
                        NumberAnimation {
                            target: slide
                            property: "x"
                            from: -14
                            to: 0
                            duration: Music.transition
                            easing.type: Easing.OutCubic
                        }
                    }
                    Component {
                        id: queue
                        MusicQueue {}
                    }
                    Component {
                        id: lyrics
                        MusicLyrics {}
                    }
                }
            }
            ColumnLayout {
                id: controls
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredWidth: 420
                Layout.maximumWidth: player.immersive ? 630 : 555
                Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter
                spacing: player.small ? 3 : 12
                SpectrumBars {
                    Layout.preferredHeight: 60
                    Layout.fillWidth: true
                    visible: player.spectrum
                    sample: LockData.bars
                    ink: MusicPalette.alt
                    animateLevels: Music.motion
                }
                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 4
                        MusicLabel {
                            Layout.fillWidth: true
                            maximumLineCount: player.small ? 1 : 2
                            wrapMode: Text.Wrap
                            text: Music.now.title || "Escolha uma faixa"
                            font.pixelSize: player.small ? 24 : player.immersive ? 46 : 34
                            font.weight: Font.Bold
                        }
                        MusicLabel {
                            Layout.fillWidth: true
                            color: MusicPalette.sub
                            font.pixelSize: player.small ? 15 : 18
                            text: [Music.now.artist, Music.now.album].filter(v => !!v).join("  ·  ") || (Music.uri ? "Artista desconhecido" : "Biblioteca local")
                        }
                    }
                    MusicButton {
                        flat: true
                        enabled: !!Music.uri
                        iconSize: 25
                        glyph: player.favorite ? "󰋑" : "󰋕"
                        ink: player.favorite ? MusicPalette.contrast : MusicPalette.ink
                        hint: player.favorite ? "Remover das favoritas" : "Favoritar"
                        onClicked: Music.favorite(Music.uri)
                    }
                }
                SeekStrip {
                    id: seek
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    elapsed: Music.position
                    duration: Music.length
                    enabled: duration > 0
                    waveMotion: Music.presented && Music.motion && Music.play
                    accent: MusicPalette.accent
                    remainder: Theme.mix(MusicPalette.accent, MusicPalette.floor, .72)
                    onSeek: seconds => Music.seek(seconds)
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: player.small ? -5 : -12
                    MusicLabel {
                        text: Music.time(seek.dragging ? seek.preview * Music.length : Music.position)
                        color: MusicPalette.sub
                        font.pixelSize: 13
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    MusicLabel {
                        text: "−" + Music.time(Music.length - (seek.dragging ? seek.preview * Music.length : Music.position))
                        color: MusicPalette.sub
                        font.pixelSize: 13
                    }
                }
                MusicTransport {
                    Layout.fillWidth: true
                    Layout.maximumWidth: player.small ? 340 : 426
                    Layout.alignment: Qt.AlignHCenter
                    big: true
                    tight: player.small || (player.horizontal && player.width < 855)
                }
                MusicVolume {
                    Layout.fillWidth: true
                    Layout.maximumWidth: 310
                    Layout.alignment: Qt.AlignHCenter
                }
                MusicButton {
                    visible: !Music.uri
                    chosen: true
                    Layout.alignment: Qt.AlignHCenter
                    text: "Abrir biblioteca"
                    onClicked: Music.navigate("library")
                }
            }
        }
    }
}
