pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

RowLayout {
    id: row
    property bool big: false
    property bool tight: false
    readonly property int side: big ? (tight ? 45 : 62) : 40
    spacing: big ? 5 : 3
    enabled: Music.online && !!Music.now.total
    MusicButton {
        visible: row.big
        Layout.preferredWidth: row.tight ? 38 : 48
        Layout.preferredHeight: row.side
        glyph: "󰒟"
        hint: "Aleatório"
        chosen: !!Music.now.random
        flat: true
        onClicked: Music.send("shuffle", {
            value: !Music.now.random
        })
    }
    MusicButton {
        Layout.preferredWidth: row.side
        Layout.preferredHeight: row.side
        last: false
        iconSize: row.big ? 26 : 18
        glyph: "󰒮"
        hint: "Faixa anterior"
        onClicked: Music.transport("prev")
    }
    AbstractButton {
        id: play
        Layout.fillWidth: row.big
        Layout.preferredWidth: row.big ? (row.tight ? 77 : 111) : 55
        Layout.maximumWidth: row.big ? 168 : 55
        Layout.preferredHeight: row.big ? row.side + 14 : 44
        hoverEnabled: true
        Accessible.name: Music.play ? "Pausar" : "Reproduzir"
        onClicked: Music.transport("toggle")
        background: Rectangle {
            radius: play.down ? 10 : Music.play ? height * .29 : height / 2
            color: Theme.stateLayer(MusicPalette.accent, MusicPalette.accentInk, play.hovered || play.visualFocus, play.down)
            Behavior on radius {
                enabled: Music.motion
                PanelSpring {}
            }
            border.width: play.visualFocus ? 2 : 0
            border.color: MusicPalette.ink
        }
        contentItem: PlaybackGlyph {
            playing: Music.play
            ink: MusicPalette.accentInk
            scale: (row.big ? 1.95 : 1.25) * (play.down ? .87 : 1)
            Behavior on scale {
                enabled: Music.motion
                PanelSpring {
                    epsilon: .005
                }
            }
        }
    }
    MusicButton {
        Layout.preferredWidth: row.side
        Layout.preferredHeight: row.side
        first: false
        iconSize: row.big ? 26 : 18
        glyph: "󰒭"
        hint: "Próxima faixa"
        onClicked: Music.transport("next")
    }
    MusicButton {
        visible: row.big
        Layout.preferredWidth: row.tight ? 38 : 48
        Layout.preferredHeight: row.side
        flat: true
        chosen: Music.now.repeat > 0
        glyph: Music.now.repeat === 2 ? "󰑘" : "󰑖"
        hint: ["Repetir", "Repetir fila", "Repetir faixa"][Music.now.repeat || 0]
        onClicked: Music.send("repeat", {
            value: ((Music.now.repeat || 0) + 1) % 3
        })
    }
}
