pragma ComponentBehavior: Bound
import qs.core
import qs.design
import qs.shell.bar
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: root
    readonly property var prefs: Utilities.prefs
    readonly property var sections: ["Capturas", "Histórico", "Gravação", "Cores", "Relógios", "Atalhos", "Sistema"]
    property int tab: Math.max(0, sections.indexOf(Utilities.section))
    property int screenIndex: Math.max(0, Quickshell.screens.findIndex(s => s.name === Utilities.currentScreen()))
    property int recordMode: 0
    property var capabilities: ({})
    function scan(args) {
        if (caps.running)
            return;
        caps.command = ["python3", "-B", Utilities.path("capabilities"), ...args];
        caps.running = true;
    }
    onTabChanged: if (tab === 6)
        scan([])
    Component.onCompleted: if (tab === 6)
        scan([])
    Process {
        id: caps
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.capabilities = JSON.parse(text);
                } catch (e) {}
            }
        }
    }
    component Label: RoleLabel {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
    }
    component Toggle: SettingSwitch {
        required property string pref
        Layout.fillWidth: true
        checked: root.prefs[pref]
        onClicked: Utilities.set(pref, checked)
    }
    component Field: AuraSearchField {
        required property string pref
        Layout.fillWidth: true
        color: Theme.textColor
        placeholderTextColor: Theme.variant
        font.pixelSize: 15
        text: String(root.prefs[pref])
        selectByMouse: true
        onEditingFinished: {
            const number = typeof root.prefs[pref] === "number";
            Utilities.set(pref, number ? Number(text) : text);
            if (number)
                text = Qt.binding(() => String(root.prefs[pref]));
        }
    }
    component Heading: RoleLabel {
        role: "title"
        Layout.fillWidth: true
    }
    TypeSelector {
        Layout.fillWidth: true
        model: root.sections
        currentIndex: root.tab
        onActivated: i => {
            Utilities.section = root.sections[i];
            root.tab = i;
        }
    }
    ScrollView {
        id: view
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentWidth: availableWidth
        ColumnLayout {
            width: view.availableWidth
            spacing: 7
            ColumnLayout {
                visible: root.tab === 0
                Layout.fillWidth: true
                Heading {
                    text: "Capturar"
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                    spacing: 4
                    Repeater {
                        model: ["Região", "Janela", "Monitor", "Desktop", "Com atraso"]
                        ChoiceButton {
                            required property int index
                            required property string modelData
                            text: modelData
                            onClicked: Utilities.capture(["region", "window", "monitor", "desktop", "region"][index], index === 2 ? Quickshell.screens[root.screenIndex]?.name : "", index === 4 ? root.prefs.delay : 0)
                        }
                    }
                }
                TypeSelector {
                    Layout.fillWidth: true
                    model: Quickshell.screens.map(s => s.name)
                    currentIndex: root.screenIndex
                    onActivated: i => root.screenIndex = i
                }
                Toggle {
                    text: "Copiar PNG automaticamente"
                    pref: "autoCopy"
                }
                Toggle {
                    text: "Salvar arquivo automaticamente"
                    pref: "autoSave"
                }
                Heading {
                    text: "Pasta e formato do nome"
                }
                Field {
                    pref: "directory"
                    placeholderText: "~/Pictures/Screenshots"
                }
                Field {
                    pref: "filename"
                    placeholderText: "%Y-%m-%d_%H-%M-%S"
                }
                TypeSelector {
                    Layout.fillWidth: true
                    model: ["Prévia · superior direita", "Prévia · superior esquerda", "Prévia · inferior direita", "Prévia · inferior esquerda"]
                    currentIndex: root.prefs.previewPosition
                    onActivated: i => Utilities.set("previewPosition", i)
                }
                Label {
                    text: "Duração da prévia (s)"
                }
                Field {
                    pref: "previewSeconds"
                }
                Label {
                    text: "Atraso da captura (s)"
                }
                Field {
                    pref: "delay"
                }
                Toggle {
                    text: "Incluir cursor"
                    pref: "cursor"
                }
                Toggle {
                    text: "Som de captura"
                    pref: "sound"
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.tab === 1
                Toggle {
                    text: "Histórico local de texto e imagens"
                    pref: "history"
                }
                Label {
                    text: "Máximo de itens (5–200)"
                }
                Field {
                    pref: "retention"
                }
                Label {
                    text: "Excluir aplicativos pela classe da janela ativa (separar por vírgula)"
                }
                Field {
                    pref: "exclusions"
                    placeholderText: "org.keepassxc.KeePassXC, Bitwarden"
                }
                ChoiceButton {
                    text: "Abrir histórico"
                    onClicked: Utilities.open("clipboard")
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.tab === 2
                TypeSelector {
                    Layout.fillWidth: true
                    model: ["Leve · 720p30", "Equilibrada · 1080p60", "Alta · 1080p60", "Personalizada"]
                    currentIndex: root.prefs.recordPreset
                    onActivated: i => Utilities.set("recordPreset", i)
                }
                RowLayout {
                    visible: root.prefs.recordPreset === 3
                    Label {
                        text: "Altura / FPS / kbit/s"
                    }
                    Field {
                        pref: "videoHeight"
                    }
                    Field {
                        pref: "fps"
                    }
                    Field {
                        pref: "bitrate"
                    }
                }
                TypeSelector {
                    Layout.fillWidth: true
                    model: ["Monitor", "Região", "Janela ativa"]
                    currentIndex: root.recordMode
                    onActivated: i => root.recordMode = i
                }
                TypeSelector {
                    Layout.fillWidth: true
                    visible: root.recordMode === 0
                    model: Quickshell.screens.map(s => s.name)
                    currentIndex: root.screenIndex
                    onActivated: i => root.screenIndex = i
                }
                Toggle {
                    text: "Áudio do sistema"
                    pref: "systemAudio"
                }
                Toggle {
                    text: "Incluir microfone"
                    pref: "microphone"
                }
                Label {
                    text: "Pasta dos vídeos"
                }
                Field {
                    pref: "videoDirectory"
                    placeholderText: "~/Videos/AURA"
                }
                ChoiceButton {
                    text: Utilities.recorderActive ? "Parar gravação" : "Iniciar gravação"
                    chosen: true
                    onClicked: if (Utilities.recorderActive)
                        Utilities.stopRecord()
                    else
                        Utilities.startRecord(["monitor", "region", "window"][root.recordMode], root.recordMode === 0 ? Quickshell.screens[root.screenIndex]?.name : "")
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.tab === 3
                ChoiceButton {
                    text: "Selecionar cor na tela"
                    chosen: true
                    onClicked: Utilities.pickColor()
                }
                Repeater {
                    model: ["favoriteColors", "recentColors"]
                    ColumnLayout {
                        id: group
                        required property string modelData
                        Layout.fillWidth: true
                        Heading {
                            text: group.modelData === "recentColors" ? "Recentes" : "Favoritas"
                        }
                        Flow {
                            Layout.fillWidth: true
                            Layout.preferredHeight: implicitHeight
                            spacing: 4
                            Repeater {
                                model: root.prefs[group.modelData]
                                ChoiceButton {
                                    required property string modelData
                                    text: modelData
                                    onClicked: Utilities.copyText(modelData)
                                }
                            }
                        }
                    }
                }
            }
            Loader {
                Layout.fillWidth: true
                active: root.tab === 4
                visible: active
                source: active ? "TimerDesk.qml" : ""
            }
            Loader {
                Layout.fillWidth: true
                active: root.tab === 5
                visible: active
                source: active ? "KeyStudio.qml" : ""
            }
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.tab === 6
                ChoiceButton { text: "Aura Monitor · Preferências"; onClicked: Monitor.open("settings") }
                Label {
                    text: Quickshell.screens.map(s => s.name + " · " + s.width + " × " + s.height).join("\n")
                }
                Label {
                    text: root.capabilities.summary || "Verificando utilitários…"
                }
                Resources {}
                Repeater {
                    model: ["sink", "source", "profile"]
                    ColumnLayout {
                        id: device
                        required property string modelData
                        readonly property var options: root.capabilities[modelData] || []
                        Layout.fillWidth: true
                        visible: options.length > 0
                        Label {
                            text: device.modelData === "sink" ? "Saída de áudio" : device.modelData === "source" ? "Entrada de áudio" : "Perfil de energia"
                        }
                        TypeSelector {
                            Layout.fillWidth: true
                            model: device.options.map(d => d.label)
                            currentIndex: device.options.findIndex(d => d.name === root.capabilities["current" + device.modelData])
                            onActivated: i => root.scan([device.modelData, device.options[i].name])
                        }
                    }
                }
                Toggle {
                    text: "Busca universal de arquivos sem prefixo"
                    pref: "fileSearch"
                }
            }
        }
    }
}
