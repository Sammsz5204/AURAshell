pragma ComponentBehavior: Bound
import qs.core
import qs.design
import qs.shell.notifications
import qs.shell.panels
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Flickable {
    id: page
    required property string section
    required property bool watching
    property bool previewOn: true
    readonly property var info: ({
            components: {
                title: "Componentes",
                caption: "Forma e espaçamento",
                symbol: "󰆧"
            },
            media: {title:"Reprodutor",caption:"Capa e cores da faixa",symbol:"󰝚"},
            motion: {
                title: "Movimento",
                caption: "Ritmo das transições",
                symbol: "󰄭"
            },
            audio: {
                title: "Espectro de áudio",
                caption: "Resposta do espectro",
                symbol: "󰝚"
            },
            notices: {
                title: "Notificações",
                caption: "Banners e histórico",
                symbol: "󰂚"
            }
        })[section]
    readonly property var values: DesktopPrefs.values[section]
    readonly property var fields: ({
            components: [["shape", "Forma", ["Expressiva", "Suave", "Ampla"]], ["density", "Densidade", ["Padrão", "Compacta", "Confortável"]],["wallStyle","Troca de papel",["Dissolver","Deslizar","Instantânea"]],["scheme","Paleta da interface",["Escura","Clara","Do sistema"]]],
            media: [["artwork","Mostrar capa do álbum"],["tint","Usar cores da capa local"]],
            motion: [["reduce", "Reduzir movimento"], ["speed", "Velocidade", 50, 150, "%"], ["intensity", "Intensidade", 0, 100, "%"],["response","Resposta da mola",60,160,"%"],["overshoot","Elasticidade",0,100,"%"],["panels","Painéis"],["selections","Seleção e botões"],["widgets","Widgets"],["notifications","Notificações"],["wallpaper","Papel e paleta"]],
            audio: [["bars", "Barras", 6, 32, ""], ["sensitivity", "Sensibilidade", 40, 180, "%"], ["attack", "Ataque", 8, 100, " ms"], ["decay", "Decaimento", 32, 320, " ms"], ["spacing", "Espaçamento", 0, 8, " px"], ["thickness","Espessura",25,100,"%"],["rounding","Arredondamento",0,100,"%"],["style", "Estilo", ["Centralizado", "Base", "Blocos","Pontos","Onda"]], ["mirror", "Espelhar frequências"], ["smooth", "Suavizar movimento"]],
            notices: [["dnd", "Não perturbe"], ["position", "Posição", ["Superior direita", "Superior esquerda", "Inferior direita", "Inferior esquerda"]], ["seconds", "Duração padrão", 1, 20, " s"], ["maximum", "Banners simultâneos", 1, 4, ""], ["history", "Itens no histórico", 0, 500, ""], ["sounds", "Som ao receber"], ["deferPrivate", "Guardar em silêncio durante o bloqueio"], ["animation", "Animação dos banners", 0, 100, "%"]]
        })[section]
    function set(key, value) {
        DesktopPrefs.set(section, key, value);
    }
    readonly property bool listen: section === "audio" && watching && visible
    property bool held: false
    function syncLease() {
        if (held === listen)
            return;
        held = listen;
        LockData.spectra += held ? 1 : -1;
    }
    onListenChanged: syncLease()
    Component.onDestruction: if (held)
        LockData.spectra--
    MediaWatch {
        active: page.listen
    }
    onSectionChanged: {
        contentY = 0;
        previewOn = true;
    }
    clip: true
    contentWidth: width
    contentHeight: grid.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
    GridLayout {
        id: grid
        width: Math.min(1000, page.width - 12)
        x: Math.max(0, (page.width - width) / 2)
        columns: page.width < 650 ? 1 : 2
        rowSpacing: 14
        columnSpacing: 18
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredWidth: 340
            Layout.alignment: Qt.AlignTop
            implicitHeight: preview.implicitHeight + 36
            color: Theme.primaryContainer
            radius: Theme.desktopCorner
            ColumnLayout {
                id: preview
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 18
                spacing: 10
                Text {
                    text: page.info.symbol
                    font.family: Theme.mono
                    font.pixelSize: 30
                    color: Theme.primary
                }
                GlyphLabel {
                    scope: "settings"
                    role: "headline"
                    Layout.fillWidth: true
                    text: page.info.title
                    font.pixelSize: 27
                    font.weight: Font.DemiBold
                    color: Theme.primaryText
                    elide: Text.ElideRight
                }
                Text {
                    text: page.info.caption
                    color: Theme.primaryText
                    font.family: Theme.sans
                    font.pixelSize: 14
                }
                Loader {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    sourceComponent: page.section==="media" ? playerPreview : page.section === "audio" ? spectrum : page.section === "notices" ? example : tile
                }
                ChoiceButton {
                    visible: page.section === "media"
                    Layout.fillWidth: true
                    text: "Configurar Aura Music"
                    glyph: "󰝚"
                    onClicked: Music.open("settings")
                }
                Component {
                    id: playerPreview
                    MediaDeck {watching:page.watching;samplePreview:true}
                }
                Component {
                    id: tile
                    ControlTile {
                        text: page.section === "motion" ? "Testar transição" : "Conexões"
                        detail: page.previewOn ? "Ativo" : "Desativado"
                        symbol: "󰖩"
                        expanded: page.previewOn
                        tone: page.previewOn ? Theme.secondaryContainer : Theme.surface
                        ink: page.previewOn ? Theme.secondaryText : Theme.variant
                        onClicked: page.previewOn = !page.previewOn
                    }
                }
                Component {
                    id: spectrum
                    SpectrumBars {
                        implicitHeight: 96
                        ink: Theme.primary
                        sample: LockData.spectrumActive ? LockData.bars : demo
                        animateLevels: page.listen && LockData.spectrumActive
                    }
                }
                Component {
                    id: example
                    NoticeCard {
                        record: ({
                                key: "example",
                                app: "Agenda",
                                title: "Revisão de projeto",
                                body: "A reunião começa em dez minutos.",
                                stamp: Date.now(),
                                urgency: 1
                            })
                        enabled: false
                    }
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 490
            Layout.alignment: Qt.AlignTop
            spacing: Theme.desktopGap
            TypeSelector {
                visible:page.section==="motion"
                Layout.fillWidth:true
                model:["Expressivo","Equilibrado","Ágil","Mínimo"]
                readonly property var profiles:[[100,100,110,85,false],[85,100,100,50,false],[65,140,150,15,false],[0,140,120,0,true]]
                readonly property var keys:["intensity","speed","response","overshoot","reduce"]
                currentIndex:profiles.findIndex(p=>keys.every((k,j)=>page.values[k]===p[j]))
                displayText:currentIndex<0?"Movimento personalizado":currentText
                onActivated:i=>keys.forEach((k,j)=>page.set(k,profiles[i][j]))
            }
            Repeater {
                model: page.fields
                delegate: Loader {
                    id: field
                    required property var modelData
                    readonly property string key: modelData[0]
                    Layout.fillWidth: true
                    sourceComponent: modelData.length === 2 ? toggle : modelData.length === 3 ? choice : range
                    Component {
                        id: toggle
                        SettingSwitch {
                            text: field.modelData[1]
                            checked: !!page.values[field.key]
                            onClicked: page.set(field.key, checked)
                        }
                    }
                    Component {
                        id: choice
                        ColumnLayout {
                            spacing: 4
                            Text {
                                text: field.modelData[1]
                                color: Theme.variant
                                font.family: Theme.sans
                                font.pixelSize: 13
                            }
                            TypeSelector {
                                Layout.fillWidth: true
                                Accessible.name: field.modelData[1]
                                model: field.modelData[2]
                                currentIndex: page.values[field.key] ?? 0
                                onActivated: i => page.set(field.key, i)
                            }
                        }
                    }
                    Component {
                        id: range
                        ColumnLayout {
                            spacing: 1
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    Layout.fillWidth: true
                                    text: field.modelData[1]
                                    color: Theme.textColor
                                    font.family: Theme.sans
                                    font.pixelSize: 14
                                }
                                Text {
                                    text: (page.values[field.key] ?? field.modelData[2]) + field.modelData[4]
                                    color: Theme.secondary
                                    font.family: Theme.mono
                                    font.pixelSize: 12
                                }
                            }
                            AuraSlider {
                                Layout.fillWidth: true
                                style: AuraSlider.Thin
                                from: field.modelData[2]
                                to: field.modelData[3]
                                step: 1
                                continuous: false
                                name: field.modelData[1]
                                value: page.values[field.key] ?? from
                                format: v => Math.round(v) + field.modelData[4]
                                onAdjusted: v => page.set(field.key, Math.round(v))
                            }
                        }
                    }
                }
            }
            Repeater {
                model: page.section === "notices" ? Array.from(new Set([...Notices.apps, ...Notices.prefs.mutedApps])) : []
                SettingSwitch {
                    required property string modelData
                    Layout.fillWidth: true
                    text: "Banners · " + modelData
                    checked: !Notices.prefs.mutedApps.includes(modelData)
                    onClicked: Notices.mute(modelData)
                }
            }
            ChoiceButton {
                Layout.alignment: Qt.AlignRight
                Layout.topMargin: 8
                text: "Restaurar padrão"
                onClicked: DesktopPrefs.reset(page.section)
            }
        }
    }
}
