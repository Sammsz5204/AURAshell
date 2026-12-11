import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

AbstractButton {
    id: card
    required property var item
    property bool selected: false
    property bool selectionMode: false
    signal mark
    hoverEnabled: true
    Accessible.name: item.title
    contentItem: ColumnLayout {
        spacing: 3
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            MusicCover {
                anchors.fill: parent
                item: card.item
                radius: card.hovered ? Math.min(34, width * .25) : Math.min(21, width * .18)
                Behavior on radius {
                    enabled: Music.motion
                    PanelSpring {}
                }
                scale: card.down ? .95 : 1
                Behavior on scale {
                    enabled: Music.motion
                    PanelSpring {
                        epsilon: .002
                    }
                }
            }
            MusicButton {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 6
                visible: card.selectionMode && (card.hovered || card.selected || hovered)
                glyph: card.selected ? "󰄬" : "󰄱"
                chosen: card.selected
                hint: "Selecionar " + card.item.title
                onClicked: card.mark()
            }
        }
        MusicLabel {
            Layout.fillWidth: true
            Layout.topMargin: 4
            text: card.item.title
            font.weight: Font.DemiBold
            color: card.selected ? MusicPalette.accent : MusicPalette.ink
        }
        MusicLabel {
            Layout.fillWidth: true
            color: MusicPalette.sub
            font.pixelSize: 13
            text: card.item.artist || (card.item.kind ? card.item.count + (card.item.count === 1 ? " faixa" : " faixas") : card.item.album || Music.time(card.item.length))
        }
    }
}
