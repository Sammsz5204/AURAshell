pragma ComponentBehavior: Bound
import qs.core
import "../../core/Drafts.js" as Drafts
import qs.design
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell

Flickable {
    id: settings
    readonly property var prefs: Files.prefs
    clip: true
    contentWidth: width
    contentHeight: stack.implicitHeight + 15
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
    component Heading: FileLabel {
        Layout.fillWidth: true
        Layout.topMargin: 10
        font.pixelSize: 19
        font.weight: Font.Bold
        color: Theme.primary
    }
    component Options: ColumnLayout {
        id: opts
        required property var rows
        spacing: 3
        Layout.fillWidth: true
        Repeater {
            model: opts.rows
            SettingSwitch {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                first: index === 0
                last: index === opts.rows.length - 1
                text: modelData[1]
                checked: settings.prefs[modelData[0]]
                onClicked: Files.set(modelData[0], checked)
            }
        }
    }
    component Measures: ColumnLayout {
        id: values
        required property var rows
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: values.rows
            RowLayout {
                id: measure
                required property var modelData
                readonly property string key: modelData[0]
                Layout.fillWidth: true
                FileLabel {
                    Layout.fillWidth: true
                    text: measure.modelData[1]
                }
                FileButton {
                    glyph: "−"
                    hint: "Diminuir " + measure.modelData[1]
                    onClicked: Files.set(measure.key, settings.prefs[measure.key] - measure.modelData[2])
                }
                FileLabel {
                    Layout.preferredWidth: 75
                    horizontalAlignment: Text.AlignHCenter
                    text: settings.prefs[measure.key] + (measure.modelData[3] || " px")
                }
                FileButton {
                    glyph: "+"
                    hint: "Aumentar " + measure.modelData[1]
                    onClicked: Files.set(measure.key, settings.prefs[measure.key] + measure.modelData[2])
                }
            }
        }
    }
    ColumnLayout {
        id: stack
        width: Math.min(780, settings.width - 14)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 7
        RowLayout {
            Layout.fillWidth: true
            FileLabel {
                Layout.fillWidth: true
                text: "Aura Files"
                font.pixelSize: 26
                font.weight: Font.Bold
            }
            FileButton {
                glyph: "󰉋"
                text: "Abrir arquivos"
                selected: true
                onClicked: Files.open()
            }
        }
        Heading {
            text: "Navegação"
        }
        Options {
            rows: [["restore", "Restaurar abas ao reiniciar"], ["perFolder", "Lembrar a visualização de cada pasta"], ["single", "Abrir pastas com um clique"], ["showHidden", "Mostrar arquivos ocultos"], ["confirmTrash", "Confirmar antes de mover à lixeira"]]
        }
        FileLabel {
            Layout.fillWidth: true
            text: "Pasta inicial · use @home para a página inicial ou um caminho absoluto"
            wrapMode: Text.Wrap
            color: Theme.variant
        }
        RowLayout {
            Layout.fillWidth: true
            AuraSearchField {
                id: start
                Layout.fillWidth: true
                implicitHeight: 40
                font.pixelSize: 14
                color: Theme.textColor
                text: settings.prefs.start
                Component.onCompleted: {
                    const draft = Drafts.take("fileStart")
                    if (draft !== undefined) text = draft
                }
                Component.onDestruction: if (text !== settings.prefs.start) Drafts.keep("fileStart", text)
                leftPadding: 11
                background: Rectangle {
                    radius: 13
                    color: Theme.surface
                }
            }
            FileButton {
                text: "Salvar"
                solid: true
                enabled: start.text !== settings.prefs.start && (start.text === "@home" || start.text.startsWith("/"))
                onClicked: Files.set("start", start.text)
            }
        }
        RowLayout {
            Layout.fillWidth: true
            FileLabel {
                Layout.fillWidth: true
                text: "Visualização inicial"
            }
            TypeSelector {
                model: ["Grade", "Lista", "Compacto"]
                currentIndex: settings.prefs.defaultView
                onActivated: i => Files.set("defaultView", i)
            }
            TypeSelector {
                model: ["Espaçosa", "Padrão", "Densa"]
                currentIndex: settings.prefs.density
                onActivated: i => Files.set("density", i)
            }
        }
        Heading {
            text: "Aparência e prévias"
        }
        Options {
            rows: [["dynamic", "Tonalidade de destaque do papel de parede"], ["rail", "Barra lateral compacta"], ["barButton", "Botão de arquivos na barra"], ["storage", "Mostrar dispositivos"], ["owners", "Exibir dono e permissões nas listas largas"], ["thumbnails", "Gerar miniaturas de imagens, vídeos e PDFs"], ["autoPreview", "Mostrar detalhes ao abrir a prévia"], ["details", "Manter painel de detalhes em telas largas"]]
        }
        Measures {
            rows: [["iconSize", "Tamanho dos ícones", 8], ["sidebarWidth", "Largura da barra lateral", 8], ["transparency", "Transparência externa", 5, " %"], ["animation", "Animação de abertura", 10, " %"]]
        }
        Heading {
            text: "Tamanho e posição"
        }
        Measures {
            rows: [["panelW", "Largura", 40], ["panelH", "Altura", 30], ["minW", "Largura mínima", 40], ["minH", "Altura mínima", 30], ["maxW", "Largura máxima", 100], ["maxH", "Altura máxima", 100]]
        }
        RowLayout {
            FileButton {
                text: "Centralizar"
                solid: true
                onClicked: {
                    Files.set("panelX", -1);
                    Files.set("panelY", -1);
                }
            }
            FileButton {
                text: "Canto esquerdo"
                solid: true
                onClicked: {
                    Files.set("panelX", 10);
                    Files.set("panelY", 0);
                }
            }
        }
        Heading {
            text: "Seções do início"
        }
        Repeater {
            model: settings.prefs.sections
            RowLayout {
                id: section
                required property string modelData
                required property int index
                Layout.fillWidth: true
                function move(n) {
                    const list = settings.prefs.sections.slice();
                    list.splice(index + n, 0, list.splice(index, 1)[0]);
                    Files.set("sections", list);
                }
                SettingSwitch {
                    Layout.fillWidth: true
                    text: ({
                            suggested: "Pastas sugeridas",
                            recent: "Abertos recentemente",
                            modified: "Modificados recentemente",
                            favorites: "Fixadas",
                            devices: "Dispositivos",
                            common: "Locais"
                        })[section.modelData] || ""
                    checked: !settings.prefs.disabled.includes(section.modelData)
                    onClicked: Files.toggleList("disabled", section.modelData)
                }
                FileButton {
                    glyph: "↑"
                    enabled: section.index > 0
                    onClicked: section.move(-1)
                }
                FileButton {
                    glyph: "↓"
                    enabled: section.index < settings.prefs.sections.length - 1
                    onClicked: section.move(1)
                }
            }
        }
        Heading {
            text: "Integração"
        }
        Options {
            rows: [["dbus", "Registrar FileManager1 nesta sessão se estiver livre"]]
        }
        FileLabel {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: Files.busStatus + " · As associações de arquivos permanecem inalteradas."
            color: Theme.variant
        }
        FileButton {
            text: "Atalhos em Utilitários"
            glyph: "󰌌"
            solid: true
            onClicked: Utilities.settings(10, "Atalhos")
        }
    }
}
