pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import M3Shapes

Rectangle {
    id: deck
    required property bool watching
    property bool samplePreview: false
    readonly property bool available: MediaSession.available || samplePreview
    readonly property bool hasPlayer: MediaSession.available
    readonly property bool playing: hasPlayer && MediaSession.playing
    readonly property var prefs: DesktopPrefs.values.media
    readonly property string cover: watching && prefs.artwork && hasPlayer ? MediaSession.art : ""
    property color coverSeed: Theme.tertiary
    readonly property bool tinted: prefs.tint && cover.startsWith("file:") && coverSeed.hslHue >= 0
    readonly property color tone: tinted ? Qt.hsla(coverSeed.hslHue, .34, Theme.light ? .88 : .195, 1) : Theme.tertiaryContainer
    readonly property color accent: tinted ? Qt.hsla(coverSeed.hslHue, .62, Theme.light ? .265 : .81, 1) : Theme.tertiary
    readonly property color accentInk: tinted ? Qt.hsla(coverSeed.hslHue, .35, Theme.light ? .98 : .11, 1) : Theme.tertiaryInk
    readonly property color ink: tinted ? Qt.hsla(coverSeed.hslHue, .36, Theme.light ? .13 : .93, 1) : Theme.tertiaryText
    property string sampleKey: prefs.tint && cover.startsWith("file:") && art.status === Image.Ready ? cover : ""
    onSampleKeyChanged: coverSeed = MediaSession.artColors.get(sampleKey) || Theme.tertiary
    ColorQuantizer {
        id: sampler
        source: deck.sampleKey && !MediaSession.artColors.has(deck.sampleKey) ? deck.sampleKey : ""
        depth: 2
        rescaleSize: 24
        onColorsChanged: {
            if (!deck.sampleKey || !colors.length || source.toString() !== deck.sampleKey)
                return;
            const c = Array.from(colors).sort((a, b) => b.hslSaturation - a.hslSaturation)[0];
            if (MediaSession.artColors.size >= 16)
                MediaSession.artColors.delete(MediaSession.artColors.keys().next().value);
            MediaSession.artColors.set(deck.sampleKey, c);
            deck.coverSeed = c;
        }
    }
    visible: watching && available
    implicitHeight: 139 + Theme.desktopGap - 8
    radius: Theme.desktopCorner
    color: tone
    MediaWatch {
        active: deck.watching
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 13
        spacing: 4
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12
            Item {
                Layout.preferredWidth: deck.width < 350 ? 40 : 58
                Layout.preferredHeight: deck.width < 350 ? 40 : 58
                MaterialShape {
                    anchors.fill: parent
                    visible: art.status !== Image.Ready
                    shape: deck.playing ? MaterialShape.Cookie6Sided : MaterialShape.SoftBurst
                    color: deck.accent
                    animationDuration: Motion.effectsFast
                }
                Text {
                    visible: art.status !== Image.Ready
                    anchors.centerIn: parent
                    text: "♫"
                    font.pixelSize: 24
                    color: deck.accentInk
                }
                TapHandler { enabled: !deck.samplePreview; onTapped: Music.open("playing") }
                Image {
                    id: art
                    anchors.fill: parent
                    visible: status === Image.Ready
                    source: deck.cover
                    asynchronous: true
                    sourceSize: Qt.size(104, 104)
                    fillMode: Image.PreserveAspectCrop
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                AbstractButton {
                    id: sourceButton
                    Layout.maximumWidth: parent.width
                    implicitHeight: 19
                    enabled: MediaSession.players.length + (MediaSession.mpd.title ? 1 : 0) > 1
                    Accessible.name: "Alternar reprodutor"
                    contentItem: Text {
                        text: (deck.hasPlayer ? (MediaSession.player?.identity || "Aura Music") : "Música") + (sourceButton.enabled ? "  ⇄" : "")
                        font.family: Theme.sans
                        font.pixelSize: 12
                        elide: Text.ElideRight
                        color: deck.ink
                    }
                    onClicked: MediaSession.chooseSource()
                }
                RoleLabel {
                    Layout.fillWidth: true
                    Layout.maximumHeight: 29
                    scope: "media"
                    role: "title"
                    font.pixelSize: 20
                    text: deck.hasPlayer ? MediaSession.title : "Título da faixa"
                    color: deck.ink
                }
                RoleLabel {
                    Layout.fillWidth: true
                    Layout.maximumHeight: 20
                    scope: "media"
                    role: "body"
                    text: deck.hasPlayer ? MediaSession.artist : "Artista"
                    color: deck.ink
                }
            }
            RowLayout {
                spacing: 2
                Repeater {
                    model: 3
                    delegate: AbstractButton {
                        id: key
                        required property int index
                        readonly property bool main: index === 1
                        readonly property string glyph: index === 0 ? "󰒮" : index === 2 ? "󰒭" : deck.playing ? "󰏤" : "󰐊"
                        Accessible.name: index === 0 ? "Faixa anterior" : index === 2 ? "Próxima faixa" : deck.playing ? "Pausar" : "Reproduzir"
                        enabled: deck.hasPlayer && (!MediaSession.player || [MediaSession.player.canGoPrevious, MediaSession.player.canTogglePlaying, MediaSession.player.canGoNext][index])
                        onClicked: MediaSession.act(["prev", "toggle", "next"][index])
                        implicitWidth: main ? (deck.width < 350 ? 32 : 45) : (deck.width < 350 ? 21 : 28)
                        implicitHeight: 38
                        opacity: enabled ? 1 : Theme.disabledOpacity
                        background: SegmentFace {
                            first: key.index === 0
                            last: key.index === 2
                            outer: 20
                            selected: key.main && deck.playing
                            pressed: key.down
                            color: Theme.stateLayer(key.main ? deck.accent : Theme.mix(deck.tone, deck.accent, .14), deck.ink, key.hovered, key.down)
                            border.width: key.visualFocus ? 2 : 0
                            border.color: deck.ink
                        }
                        contentItem: Item {
                            scale:key.down ? .85 : key.hovered ? 1.06 : 1
                            Behavior on scale {enabled:Motion.allowed("selections");PanelSpring {epsilon:.002}}
                            Loader {anchors.fill:parent;active:key.main;sourceComponent: PlaybackGlyph {playing:deck.playing;ink:deck.accentInk;motionGroup:"selections"}}
                            Text {
                            anchors.fill:parent;visible:!key.main
                            text: key.glyph
                            color: key.main ? deck.accentInk : deck.ink
                            font.family: Theme.mono
                            font.pixelSize: key.main ? 20 : 16
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        }
                        SurfaceHint {
                            owner: key
                            showing: key.hovered
                            label: key.Accessible.name
                        }
                    }
                }
            }
        }
        SeekStrip {
            id: seek
            Layout.fillWidth: true
            Layout.preferredHeight: 25
            elapsed: deck.hasPlayer ? MediaSession.position : 34
            duration: deck.hasPlayer ? MediaSession.duration : 120
            enabled: deck.hasPlayer && duration > 0 && (!MediaSession.player || (MediaSession.player.canSeek && MediaSession.player.positionSupported))
            accent: deck.accent
            remainder: Theme.mix(deck.tone, deck.accent, .25)
            onSeek: seconds => MediaSession.seek(seconds)
        }
        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: seek.format(seek.elapsed)
                font.family: Theme.sans
                font.pixelSize: 11
                color: deck.ink
            }
            Text {
                text: seek.format(seek.duration)
                font.family: Theme.sans
                font.pixelSize: 11
                color: deck.ink
            }
        }
    }
}
