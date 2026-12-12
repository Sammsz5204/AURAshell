pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.core
import "../../core/Drafts.js" as Drafts
import qs.design
import "../../core/LauncherRegistry.js" as Registry

ColumnLayout {
    id: root
    readonly property var opts: LauncherConfig.options
    readonly property var entries: LauncherConfig.providers
    readonly property var source: LauncherConfig.get(selected)
    readonly property var available: entries.filter(p => p.enabled)
    property string selected: entries[0].id
    property int tab: LauncherConfig.settingsPage
    readonly property bool narrow: width < 555
    readonly property var pages: ["Fontes", "Início", "Aparência", "Busca e atalhos", "Marcadores"]
    property var prefixes: Drafts.take("prefixes") || ({})
    Component.onDestruction: {
        if (Object.keys(prefixes).length) Drafts.keep("prefixes",prefixes)
        LauncherConfig.settingsPage = 0
    }
    function setPrefix(value) {
        delete prefixes[selected]
        LauncherConfig.change(selected, "prefix", value)
        prefix.text = Qt.binding(() => root.prefixes[root.selected] ?? root.source.prefix)
    }
    component Label: RoleLabel {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
    }
    component Reset: IconButton {
        glyph: "󰑓"
        hint: "Restaurar padrão"
    }
    component Range: RowLayout {
        id: range
        required property string label
        required property string pref
        property bool perSource: false
        property int low: 0
        required property int high
        property int step: 1
        property string unit: ""
        Layout.fillWidth: true
        Label {
            text: range.label
            Layout.preferredWidth: 140
            Layout.fillWidth: false
            Layout.maximumWidth: root.narrow ? 95 : 140
        }
        AuraSlider {
            id: slider
            Layout.fillWidth: true
            Layout.preferredHeight: 38
            style: AuraSlider.Thin
            continuous: false
            from: range.low
            to: range.high
            step: range.step
            value: (range.perSource ? root.source : root.opts)[range.pref]
            onAdjusted: next => {
                if (range.perSource)
                    LauncherConfig.change(root.selected, range.pref, Math.round(next));
                else
                    LauncherConfig.set(range.pref, Math.round(next));
            }
        }
        Label {
            Layout.fillWidth: false
            Layout.preferredWidth: 58
            horizontalAlignment: Text.AlignRight
            text: slider.value + range.unit
            color: Theme.primary
        }
        Reset {
            onClicked: if (range.perSource)
                LauncherConfig.change(root.selected, range.pref, undefined)
            else
                LauncherConfig.set(range.pref, LauncherConfig.defaults[range.pref])
        }
    }
    component Pick: RowLayout {
        id: pick
        required property string label
        required property string pref
        required property var choices
        Layout.fillWidth: true
        Label {
            text: pick.label
        }
        TypeSelector {
            Layout.preferredWidth: root.narrow ? 166 : 222
            model: pick.choices
            currentIndex: root.opts[pick.pref]
            onActivated: i => LauncherConfig.set(pick.pref, i)
        }
        Reset {
            onClicked: LauncherConfig.set(pick.pref, LauncherConfig.defaults[pick.pref])
        }
    }
    component Toggle: SettingSwitch {
        required property string pref
        Layout.fillWidth: true
        checked: root.opts[pref]
        onClicked: LauncherConfig.set(pref, checked)
    }
    component Order: RowLayout {
        id: order
        required property int at
        required property int count
        required property string group
        spacing: 0
        IconButton {
            glyph: "󰁝"
            hint: "Subir"
            enabled: order.at > 0
            onClicked: LauncherConfig.move(order.group, order.at, -1)
        }
        IconButton {
            glyph: "󰁅"
            hint: "Descer"
            enabled: order.at + 1 < order.count
            onClicked: LauncherConfig.move(order.group, order.at, 1)
        }
    }
    component Page: Flickable {
        default property alias rows: col.data
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentHeight: col.implicitHeight + 10
        ScrollBar.vertical: ScrollBar {}
        ColumnLayout {
            id: col
            width: parent.width - 12
            spacing: 6
        }
    }
    TypeSelector {
        visible: root.narrow
        Layout.fillWidth: true
        model: root.pages
        currentIndex: root.tab
        onActivated: i => root.tab = i
    }
    RowLayout {
        visible: !root.narrow
        Layout.fillWidth: true
        spacing: 3
        Repeater {
            model: root.pages
            ChoiceButton {
                required property int index
                required property string modelData
                Layout.fillWidth: true
                first: index === 0
                last: index === root.pages.length - 1
                text: modelData
                chosen: index === root.tab
                onClicked: root.tab = index
            }
        }
    }
    RowLayout {
        visible: root.tab === 0
        Layout.fillHeight: true
        Layout.fillWidth: true
        spacing: 18
        Page {
            visible: !root.narrow
            Layout.preferredWidth: 236
            Layout.fillWidth: false
            Repeater {
                model: root.entries.length
                RowLayout {
                    id: item
                    required property int index
                    readonly property var info: root.entries[index]
                    Layout.fillWidth: true
                    spacing: 2
                    ChoiceButton {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        implicitHeight: 38
                        chosen: root.selected === item.info.id
                        opacity: item.info.enabled ? 1 : .55
                        text: item.info.name
                        glyph: item.info.icon
                        onClicked: root.selected = item.info.id
                    }
                    Order {
                        at: item.index
                        count: root.entries.length
                        group: "order"
                    }
                }
            }
        }
        Page {
            RowLayout {
                visible: root.narrow
                Layout.fillWidth: true
                TypeSelector {
                    Layout.fillWidth: true
                    model: root.entries.map(p => p.name)
                    currentIndex: root.entries.findIndex(p => p.id === root.selected)
                    onActivated: i => root.selected = root.entries[i].id
                }
                Order {
                    at: root.entries.findIndex(p => p.id === root.selected)
                    count: root.entries.length
                    group: "order"
                }
            }
            Label {
                role: "title"
                text: root.source.name
            }
            Label {
                text: root.source.description
                color: Theme.variant
                wrapMode: Text.Wrap
            }
            SettingSwitch {
                Layout.fillWidth: true
                text: "Ativar fonte"
                checked: root.source.enabled
                onClicked: LauncherConfig.change(root.selected, "enabled", checked)
            }
            SettingSwitch {
                Layout.fillWidth: true
                text: "Incluir na busca universal"
                checked: root.source.universal
                onClicked: LauncherConfig.change(root.selected, "universal", checked)
            }
            RowLayout {
                Layout.fillWidth: true
                Label {
                    text: "Prefixo"
                }
                AuraSearchField {
                    id: prefix
                    Layout.preferredWidth: 102
                    maximumLength: 12
                    background: Rectangle {
                        radius: 14
                        color: Theme.high
                    }
                    text: root.prefixes[root.selected] ?? root.source.prefix
                    onTextEdited: {
                        if (text === root.source.prefix) delete root.prefixes[root.selected]
                        else root.prefixes[root.selected] = text
                    }
                    selectByMouse: true
                    color: valid ? Theme.textColor : Theme.error
                    readonly property bool valid: LauncherConfig.prefixOK(root.selected, text.toLowerCase())
                    onAccepted: if (valid)
                        root.setPrefix(text.toLowerCase())
                }
                Label {
                    text: ":"
                    Layout.fillWidth: false
                }
                ChoiceButton {
                    text: "Aplicar"
                    enabled: prefix.valid && prefix.text !== root.source.prefix
                    chosen: enabled
                    onClicked: root.setPrefix(prefix.text.toLowerCase())
                }
                Reset {
                    enabled: LauncherConfig.prefixOK(root.selected, Registry.find(root.selected).prefix)
                    onClicked: root.setPrefix(undefined)
                }
            }
            Label {
                visible: !prefix.valid
                text: "Prefixo em uso ou inválido. Comece com uma letra de a a z."
                color: Theme.error
                wrapMode: Text.Wrap
            }
            Range {
                label: "Prioridade"
                pref: "priority"
                low: -20
                high: 40
                perSource: true
            }
            Range {
                label: "Mínimo universal"
                pref: "min"
                high: 10
                perSource: true
            }
            Range {
                label: "Resultados"
                pref: "limit"
                low: 1
                high: 48
                perSource: true
                visible: root.selected !== "calc"
            }
            RowLayout {
                visible: ["apps", "files"].includes(root.selected)
                Label {
                    text: "Ação principal"
                }
                TypeSelector {
                    Layout.preferredWidth: root.narrow ? 166 : 222
                    model: ["Abrir", root.selected === "apps" ? "Nova instância" : "Mostrar no Aura Files"]
                    currentIndex: root.source.primary
                    onActivated: i => LauncherConfig.change(root.selected, "primary", i)
                }
            }
            Range {
                visible: root.selected === "calc"
                label: "Dígitos de precisão"
                pref: "precision"
                low: 1
                high: 15
            }
            Pick {
                visible: root.selected === "music"
                label: "Ação principal"
                pref: "queue"
                choices: ["Tocar e manter fila", "Tocar a seguir", "Adicionar à fila", "Substituir fila e tocar"]
            }
            Label {
                visible: root.selected === "music" && root.opts.queue === 3
                color: Theme.error
                text: "Enter substituirá a fila atual."
                wrapMode: Text.Wrap
            }
            ColumnLayout {
                visible: root.selected === "files"
                Layout.fillWidth: true
                SettingSwitch {
                    Layout.fillWidth: true
                    text: "Permitir busca de arquivos sem prefixo"
                    checked: Utilities.prefs.fileSearch
                    onClicked: Utilities.set("fileSearch", checked)
                }
                Label {
                    text: "Pastas de busca · uma por linha. Em branco usa as pastas pessoais padrão."
                    wrapMode: Text.Wrap
                    color: Theme.variant
                }
                TextArea {
                    id: roots
                    Layout.fillWidth: true
                    Layout.preferredHeight: 90
                    clip: true
                    text: root.opts.roots
                    placeholderText: "~/Documentos"
                    font.family: Theme.sans
                    color: Theme.textColor
                    background: Rectangle {
                        color: Theme.surface
                        radius: 12
                    }
                    onEditingFinished: LauncherConfig.set("roots", text.trim())
                }
                AuraSearchField {
                    Layout.fillWidth: true
                    placeholderText: "Excluir pastas por nome, separadas por vírgula"
                    text: root.opts.exclude
                    color: Theme.textColor
                    placeholderTextColor: Theme.variant
                    onEditingFinished: LauncherConfig.set("exclude", text.trim())
                }
            }
            Label {
                visible: root.selected === "clipboard"
                wrapMode: Text.Wrap
                color: Theme.variant
                text: Utilities.prefs.history ? "O histórico pode conter dados privados. Prefira o prefixo dedicado." : "Ative o histórico em Utilitários para pesquisar textos."
            }
            ChoiceButton {
                visible: root.selected === "clipboard"
                text: "Privacidade e histórico"
                onClicked: Utilities.settings(10, "Histórico")
            }
        }
    }
    Page {
        visible: root.tab === 1
        Label {
            role: "title"
            text: "Ao abrir"
        }
        TypeSelector {
            Layout.fillWidth: true
            model: ["Busca universal", ...root.available.map(p => p.name)]
            currentIndex: 1 + root.available.findIndex(p => p.id === root.opts.start)
            onActivated: i => LauncherConfig.set("start", i ? root.available[i - 1].id : "")
        }
        Toggle {
            text: "Mostrar reprodução atual"
            pref: "playing"
        }
        Toggle {
            text: "Espectro ao reproduzir"
            pref: "spectrum"
            enabled: root.opts.playing
        }
        Label {
            role: "title"
            text: "Seções da página inicial"
        }
        Repeater {
            model: LauncherConfig.sections.length
            RowLayout {
                id: section
                required property int index
                readonly property string key: LauncherConfig.sections[index]
                Layout.fillWidth: true
                SettingSwitch {
                    Layout.fillWidth: true
                    text: Registry.home.find(h => h[0] === section.key)[1]
                    checked: !root.opts.hidden.includes(section.key)
                    onClicked: LauncherConfig.set("hidden", checked ? root.opts.hidden.filter(x => x !== section.key) : [...root.opts.hidden, section.key])
                }
                Order {
                    group: "home"
                    at: section.index
                    count: LauncherConfig.sections.length
                }
            }
        }
        ChoiceButton {
            text: "Restaurar ordem"
            onClicked: LauncherConfig.set("home", LauncherConfig.defaults.home)
        }
    }
    Page {
        visible: root.tab === 2
        Pick {
            label: "Posição"
            pref: "position"
            choices: ["Esquerda", "Topo", "Direita", "Centro"]
        }
        Range {
            label: "Largura"
            pref: "width"
            low: 400
            high: 1400
            step: 10
            unit: " px"
        }
        Range {
            label: "Altura máxima"
            pref: "height"
            low: 340
            high: 1080
            step: 10
            unit: " px"
        }
        Range {
            label: "Linhas visíveis"
            pref: "visibleRows"
            low: 3
            high: 18
        }
        Pick {
            label: "Densidade"
            pref: "density"
            choices: ["Compacta", "Normal", "Confortável"]
        }
        Pick {
            label: "Resultados"
            pref: "layout"
            choices: ["Título", "Título e descrição"]
        }
        Pick {
            label: "Fontes"
            pref: "chips"
            choices: ["Menu", "Ícones e nomes", "Ícones"]
        }
        Range {
            label: "Miniaturas"
            pref: "thumb"
            low: 24
            high: 56
            unit: " px"
        }
        Pick {
            label: "Indicadores"
            pref: "shape"
            choices: ["Expressivos", "Círculo", "Trevo"]
        }
        Range {
            label: "Cantos"
            pref: "radius"
            high: 52
            unit: " px"
        }
        Range {
            label: "Opacidade"
            pref: "opacity"
            low: 60
            high: 100
            unit: "%"
        }
        Toggle {
            text: "Usar destaques da paleta"
            pref: "color"
        }
        Toggle {
            text: "Animações"
            pref: "motion"
        }
        Toggle {
            text: "Prévia lateral em painéis largos"
            pref: "preview"
        }
        ChoiceButton {
            text: "Tipografia da Aura"
            onClicked: Utilities.settings(3)
        }
    }
    Page {
        visible: root.tab === 3
        Toggle {
            text: "Agrupar resultados por fonte"
            pref: "grouped"
        }
        Range {
            label: "Espera da busca"
            pref: "debounce"
            low: 30
            high: 500
            step: 10
            unit: " ms"
        }
        Toggle {
            text: "Usar itens recentes na classificação"
            pref: "recent"
        }
        Range {
            label: "Peso de uso"
            pref: "bonus"
            high: 40
        }
        Range {
            label: "Histórico local"
            pref: "history"
            high: 256
            step: 8
        }
        Label {
            color: Theme.variant
            wrapMode: Text.Wrap
            text: "Zero apaga e desativa o histórico de uso do lançador. As buscas digitadas não são salvas. Música, arquivos, emoji e área de transferência mantêm seus próprios ajustes."
        }
        ChoiceButton {
            text: "Limpar histórico de uso"
            enabled: LauncherConfig.usage.length > 0
            onClicked: LauncherConfig.save("usage", [])
        }
        Label {
            role: "title"
            text: "Teclado"
        }
        Pick {
            label: "Segunda ação"
            pref: "modifier"
            choices: ["Ctrl + Enter", "Alt + Enter", "Shift + Enter"]
        }
        Label {
            text: "Tab troca a fonte ou completa um prefixo. Ctrl + J abre as ações. Ctrl + K seleciona a busca. Ctrl + U volta ao início."
            wrapMode: Text.Wrap
            color: Theme.variant
        }
        ChoiceButton {
            text: "Atalhos do sistema"
            onClicked: Utilities.settings(10, "Atalhos")
        }
    }
    Loader {
        Layout.fillWidth: true
        Layout.fillHeight: true
        active: root.tab === 4
        visible: active
        source: active ? "BookmarkEditor.qml" : ""
    }
}
