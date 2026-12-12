pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.design
import qs.apps.music

Rectangle {
    id: player
    required property bool presented
    readonly property bool watching: visible && presented
    readonly property bool canSample: presented && spectrum && width > 640 && MediaSession.playing
    // A fresh CAVA process used most of a CPU for its first second. Keep an
    // existing capture through a quick type/erase burst, never across dismissal.
    // Hide the graph and detach playback progress immediately.
    Timer { id: warmCapture; interval: 680 }
    onWatchingChanged: {
        if (watching) warmCapture.stop();
        else if (canSample) warmCapture.restart();
    }
    onCanSampleChanged: if (!canSample) warmCapture.stop()
    DataLease {
        key: "spectra"
        active: player.canSample && (player.watching || warmCapture.running)
    }
    property bool spectrum: false
    implicitHeight: 74
    radius: 22
    color: Theme.tertiaryContainer
    readonly property color ink: Theme.tertiaryText
    MediaWatch {
        active: player.watching
    }
    RowLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 10
        Item {
            Layout.preferredWidth: 54
            Layout.preferredHeight: 54
            MusicCover {
                anchors.fill: parent
                visible: !MediaSession.player
                item: Music.now
                current: true
            }
            Image {
                anchors.fill: parent
                visible: !!MediaSession.player
                source: visible && MediaSession.art.startsWith("file:") ? MediaSession.art : ""
                sourceSize: Qt.size(108, 108)
                asynchronous: true
                fillMode: Image.PreserveAspectFit
            }
            MouseArea {
                anchors.fill: parent
                onClicked: Music.open("playing")
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 0
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: MediaSession.title + "   ·   " + MediaSession.artist
                color: player.ink
                font.family: Theme.sans
                font.pixelSize: 14
                font.weight: 600
                textFormat: Text.PlainText
                elide: Text.ElideRight
            }
            SeekStrip {
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                elapsed: player.watching ? MediaSession.position : 0
                waveInterval: 40
                duration: MediaSession.duration
                waveMotion: player.watching && MediaSession.playing && LauncherConfig.options.motion
                onSeek: seconds => MediaSession.seek(seconds)
            }
        }
        Loader {
            active: player.watching && player.canSample
            visible: active
            Layout.preferredWidth: 82
            Layout.preferredHeight: 42
            sourceComponent: SpectrumBars {
                sample: LockData.bars
                animateLevels: visible && player.watching
                ink: player.ink
            }
        }
        IconButton {
            glyph: "󰒮"
            ink: player.ink
            hint: "Anterior"
            onClicked: MediaSession.act("prev")
        }
        IconButton {
            hint: MediaSession.playing ? "Pausar" : "Reproduzir"
            implicitWidth: 44
            implicitHeight: 44
            background: Rectangle {
                radius: MediaSession.playing ? 14 : 22
                color: Theme.tertiary
                Behavior on radius {
                    enabled: !Motion.reduced
                    PanelSpring {}
                }
            }
            contentItem: Item {
                PlaybackGlyph {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    playing: MediaSession.playing
                    ink: Theme.tertiaryInk
                }
            }
            onClicked: MediaSession.act("toggle")
        }
        IconButton {
            glyph: "󰒭"
            ink: player.ink
            hint: "Próxima"
            onClicked: MediaSession.act("next")
        }
        IconButton {
            visible: player.width > 490
            glyph: "󰝚"
            ink: player.ink
            hint: "Aura Music"
            onClicked: Music.open("playing")
        }
    }
}
