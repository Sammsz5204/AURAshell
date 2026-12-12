pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Flickable {
    id: settings
    clip: true
    contentWidth: width
    contentHeight: items.implicitHeight + 20
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
    ColumnLayout {
        id: items
        width: Math.min(740, settings.width - 15)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 7
        MusicLabel {
            text: "Configurações"
            font.pixelSize: 30
            font.weight: Font.Bold
        }
        ChoiceButton {
            visible: !!DesktopPrefs.saveError
            text: "Falha ao salvar · Tentar novamente"
            onClicked: DesktopPrefs.save()
        }
        MusicLabel {
            text: "Biblioteca · " + Music.count + " faixas"
            color: MusicPalette.accent
            font.pixelSize: 20
            Layout.topMargin: 10
        }
        MusicLabel {
            Layout.fillWidth: true
            text: Music.rootFolder || "MPD"
            color: MusicPalette.sub
            wrapMode: Text.WrapAnywhere
        }
        RowLayout {
            Layout.fillWidth: true
            MusicButton {
                text: "Abrir pasta"
                enabled: !!Music.rootFolder
                onClicked: Files.open(Music.rootFolder)
            }
            MusicButton {
                text: "Atualizar MPD"
                enabled: Music.online && !Music.now.updating
                onClicked: Music.send("update")
            }
            MusicButton {
                text: "Todas as pastas"
                chosen: !Music.prefs.folders.length
                onClicked: Music.set("folders", [])
            }
        }
        ListView {
            id: folders
            Layout.fillWidth: true
            implicitHeight: Math.min(168, count * 43)
            clip: true
            spacing: 2
            ScrollBar.vertical: ScrollBar {}
            model: Array.from(new Set(Music.folders.concat(Music.prefs.folders)))
            delegate: SettingSwitch {
                colors: MusicPalette
                required property string modelData
                width: folders.width - 8
                height: 41
                text: modelData === "." ? "Faixas na raiz" : modelData
                checked: Music.prefs.folders.includes(modelData)
                onClicked: {
                    const chosen = Music.prefs.folders;
                    Music.set("folders", checked ? chosen.concat([modelData]) : chosen.filter(s => s !== modelData));
                }
            }
        }
        MusicLabel {
            text: "Aparência"
            color: MusicPalette.accent
            font.pixelSize: 20
            Layout.topMargin: 12
        }
        Repeater {
            model: [["appearance", "Tema", ["Seguir AURA", "Escuro", "Claro"]], ["artShape", "Formato da capa", ["Ondulada", "Quadrada", "Disco", "Trevo"]]]
            RowLayout {
                id: option
                required property var modelData
                Layout.fillWidth: true
                MusicLabel {
                    Layout.fillWidth: true
                    text: option.modelData[1]
                }
                TypeSelector {
                    colors: MusicPalette
                    Layout.preferredWidth: 180
                    model: option.modelData[2]
                    currentIndex: Music.prefs[option.modelData[0]]
                    onActivated: i => Music.set(option.modelData[0], i)
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            MusicLabel {
                Layout.fillWidth: true
                text: "Movimento · " + Music.prefs.animation + "%"
            }
            AuraSlider {
                accent: MusicPalette.accent
                remainder: MusicPalette.raised
                name: "Movimento"
                Layout.preferredWidth: 174
                style: AuraSlider.Thin
                value: Music.prefs.animation / 100
                continuous: false
                onAdjusted: v => Music.set("animation", Math.round(v * 100))
            }
        }
        Repeater {
            model: [["dynamic", "Extrair cores da capa"], ["spectrum", "Espectro de áudio"], ["compactArt", "Capa no minirreprodutor"], ["openPlayer", "Abrir o player ao tocar"], ["history", "Salvar histórico local"], ["notifications", "Avisar quando a faixa mudar"], ["economy", "Economia de recursos · menos movimento e sem espectro"], ["onlineLyrics", "Buscar letras no LRCLIB"]]
            SettingSwitch {
                colors: MusicPalette
                required property var modelData
                Layout.fillWidth: true
                text: modelData[1]
                checked: Music.prefs[modelData[0]]
                onClicked: Music.set(modelData[0], checked)
            }
        }
        MusicLabel {
            Layout.fillWidth: true
            color: MusicPalette.sub
            wrapMode: Text.Wrap
            font.pixelSize: 13
            text: "A letra local (.lrc ou .txt) tem prioridade. Com a busca online ativa, abrir Letra envia título, artista, álbum e duração ao LRCLIB."
        }
    }
}
