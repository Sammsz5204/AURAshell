pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import M3Shapes

Rectangle {
    id: deck
    required property bool watching
    readonly property bool available: MediaSession.available
    visible: watching && available
    implicitHeight: 104
    radius: Theme.corner
    topLeftRadius: Theme.joined
    color: Theme.tertiaryContainer
    MediaWatch { active: deck.watching }
    RowLayout {
        anchors.fill: parent
        anchors.margins: 9
        spacing: 11
        Rectangle {
            Layout.preferredWidth: 70
            Layout.preferredHeight: 70
            radius: 4
            color: Theme.tertiaryContainer
            MaterialShape {
                anchors.centerIn: parent
                width: 47
                height: 47
                shape: MaterialShape.SoftBurst
                color: Theme.tertiary
            }
            Text {
                anchors.centerIn: parent
                text: "♫"
                color: Theme.tertiaryInk
                font.pixelSize: 20
            }
            Image {
                anchors.fill: parent
                anchors.margins: 2
                source: MediaSession.art
                visible: status === Image.Ready
                sourceSize: Qt.size(112, 112)
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            AbstractButton {
                id: sourceButton
                hoverEnabled: true
                implicitHeight: 17
                enabled: MediaSession.players.length + (MediaSession.mpd.title ? 1 : 0) > 1
                contentItem: Text {
                    text: (MediaSession.player ? MediaSession.player.identity : "MPD") + (sourceButton.enabled ? "  ⇄" : "")
                    color: Theme.tertiary
                    font.family: Theme.mono
                    font.pixelSize: 10
                    font.bold: true
                }
                Accessible.name: "Alternar reprodutor"
                onClicked: MediaSession.chooseSource()
            }
            Text {
                Layout.fillWidth: true
                text: MediaSession.title
                color: Theme.tertiaryText
                font.family: Theme.sans
                font.pixelSize: 17
                font.weight: Font.Bold
                elide: Text.ElideRight
                onTextChanged: trackIn.restart()
                transform: Translate {
                    id: trackOffset
                }
                NumberAnimation {
                    id: trackIn
                    target: trackOffset
                    property: "x"
                    from: 3
                    to: 0
                    duration: Motion.effectsFast
                }
            }
            Text {
                Layout.fillWidth: true
                text: MediaSession.artist
                elide: Text.ElideRight
                color: Theme.variant
                font.family: Theme.sans
                font.pixelSize: 12
            }
            SeekStrip {
                Layout.fillWidth: true
                elapsed: MediaSession.position
                duration: MediaSession.duration
                enabled: duration > 0 && (!MediaSession.player || (MediaSession.player.canSeek && MediaSession.player.positionSupported))
                onSeek: seconds => MediaSession.seek(seconds)
            }
        }
        ColumnLayout {
            spacing: 2
            AbstractButton {
                id: play
                enabled: !MediaSession.player || MediaSession.player.canTogglePlaying
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 48
                implicitHeight: 42
                hoverEnabled: true
                Accessible.name: MediaSession.playing ? "Pausar" : "Reproduzir"
                background: MaterialShape {
                    color: Theme.tertiary
                    shape: MediaSession.playing ? MaterialShape.Cookie6Sided : MaterialShape.Pill
                    animationDuration: Motion.effectsDefault
                }
                contentItem: Text {
                    text: MediaSession.playing ? "󰏤" : "󰐊"
                    color: Theme.tertiaryInk
                    font.family: Theme.mono
                    font.pixelSize: 20
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                scale: down ? .92 : 1
                Behavior on scale {
                    PanelSpring {}
                }
                onClicked: MediaSession.act("toggle")
            }
            Row {
                spacing: Theme.seam
                ChoiceButton {
                    last: false
                    text: "◂"
                    implicitWidth: 27
                    implicitHeight: 22
                    Accessible.name: "Faixa anterior"
                    enabled: !MediaSession.player || MediaSession.player.canGoPrevious
                    onClicked: MediaSession.act("prev")
                }
                ChoiceButton {
                    first: false
                    text: "▸"
                    implicitWidth: 27
                    implicitHeight: 22
                    Accessible.name: "Próxima faixa"
                    enabled: !MediaSession.player || MediaSession.player.canGoNext
                    onClicked: MediaSession.act("next")
                }
            }
        }
    }
}
