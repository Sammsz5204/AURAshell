pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import M3Shapes

Flickable {
    id: home
    contentWidth: width
    contentHeight: stack.implicitHeight + 14
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
    readonly property var shelves: {
        // Keep sparse history below the fuller shelves. The hero already shows the current track.
        const rows = Music.home.filter(s => s.items.length > 1 || s.items[0].uri !== Music.uri || s.title === "Adicionadas recentemente");
        return rows.sort((a, b) => Number(a.items.length < 3) - Number(b.items.length < 3));
    }
    readonly property var feature: Music.uri ? Music.now : Music.home[0]?.items[0] || null
    ColumnLayout {
        id: stack
        width: home.width - 10
        spacing: 18
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(255, Math.max(180, home.width * .27))
            color: MusicPalette.panel
            radius: 34
            bottomLeftRadius: 11
            RowLayout {
                anchors.fill: parent
                anchors.margins: 15
                spacing: Math.max(12, home.width * .032)
                ColumnLayout {
                    Layout.leftMargin: Math.max(3, home.width * .019)
                    Layout.fillWidth: true
                    Layout.minimumWidth: 80
                    spacing: 6
                    MusicLabel {
                        Layout.fillWidth: true
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: MusicPalette.accent
                        text: Music.uri ? (Music.play ? "TOCANDO AGORA" : "CONTINUE OUVINDO") : "SUA BIBLIOTECA"
                        font.letterSpacing: 1.3
                    }
                    MusicLabel {
                        Layout.fillWidth: true
                        font.weight: Font.Bold
                        font.pixelSize: Math.min(43, Math.max(24, home.width * .05))
                        text: home.feature?.title || (Music.indexing ? "Buscando músicas…" : "Sua música começa aqui")
                        maximumLineCount: 2
                        wrapMode: Text.Wrap
                        lineHeight: .98
                    }
                    MusicLabel {
                        Layout.fillWidth: true
                        color: MusicPalette.sub
                        text: home.feature?.artist || home.feature?.album || (Music.count + " faixas")
                    }
                    MusicButton {
                        Layout.topMargin: 5
                        chosen: true
                        text: Music.uri ? "Abrir player" : home.feature ? "Reproduzir" : "Configurar biblioteca"
                        glyph: Music.uri ? "󰓃" : home.feature ? "󰐊" : "󰒓"
                        onClicked: {
                            if (Music.uri)
                                Music.navigate("playing");
                            else if (home.feature)
                                Music.activate(home.feature);
                            else
                                Music.navigate("settings");
                        }
                    }
                }
                Item {
                    Layout.preferredHeight: parent.height
                    Layout.preferredWidth: Math.min(parent.height * 1.35, home.width * .37)
                    MaterialShape {
                        anchors.centerIn: parent
                        width: Math.min(parent.height, parent.width)
                        height: width
                        color: MusicPalette.alt
                        shape: MaterialShape.Cookie9Sided
                        rotation: Music.play ? 12 : 0
                        Behavior on rotation {
                            enabled: Music.motion
                            PanelSpring {}
                        }
                    }
                    MusicCover {
                        anchors.centerIn: parent
                        current: !!Music.uri
                        item: home.feature
                        width: Math.min(parent.height, parent.width) * .83
                        height: width
                        radius: width * .26
                        layer.enabled: !Music.prefs.economy
                        layer.smooth: true
                        rotation: -6
                        TapHandler {
                            onTapped: if (Music.uri)
                                Music.navigate("playing")
                            else if (home.feature)
                                Music.activate(home.feature)
                        }
                    }
                }
            }
        }
        Repeater {
            model: home.shelves
            ColumnLayout {
                id: shelf
                required property var modelData
                Layout.fillWidth: true
                spacing: 7
                RowLayout {
                    Layout.fillWidth: true
                    MusicLabel {
                        Layout.fillWidth: true
                        text: shelf.modelData.title
                        font.pixelSize: 22
                        font.weight: Font.Bold
                    }
                    MusicButton {
                        visible: lane.contentWidth > lane.width
                        glyph: "‹"
                        hint: "Voltar"
                        flat: true
                        enabled: !lane.atXBeginning
                        onClicked: lane.flick(1450, 0)
                    }
                    MusicButton {
                        visible: lane.contentWidth > lane.width
                        glyph: "›"
                        hint: "Avançar"
                        flat: true
                        enabled: !lane.atXEnd
                        onClicked: lane.flick(-1450, 0)
                    }
                }
                ListView {
                    id: lane
                    Layout.fillWidth: true
                    Layout.preferredHeight: cell + 60
                    readonly property int cell: Math.floor((width - 12 * (Math.max(2, Math.floor(width / 160)) - 1)) / Math.max(2, Math.floor(width / 160)))
                    // Keep delegates viewport-bound when the window switches to mini mode.
                    cacheBuffer: 0
                    orientation: ListView.Horizontal
                    spacing: 12
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: shelf.modelData.items
                    delegate: MusicCard {
                        required property var modelData
                        item: modelData
                        width: lane.cell
                        height: lane.height
                        onClicked: Music.activate(item)
                    }
                }
            }
        }
    }
}
