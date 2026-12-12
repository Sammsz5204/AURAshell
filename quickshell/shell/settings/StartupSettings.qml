pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import M3Shapes
import qs.core
import qs.design
import qs.shell.bar
import "../../core/ShapeStyle.js" as Shapes
import "../../core/Drafts.js" as Drafts

ColumnLayout {
    id: studio
    property bool watching: false
    property int section: 0
    property int slot: 0
    property var draft: Drafts.take("startup") || DesktopPrefs.values.startup
    readonly property bool dirty: !Drafts.equal(draft, DesktopPrefs.values.startup)
    readonly property bool narrow: width < 660
    readonly property bool valid: [draft.indicatorHex, draft.backgroundHex].every(s => /^#[a-f0-9]{6}$/i.test(s))
        && new Set(draft.sequence).size > 1
    Component.onDestruction: if (dirty) Drafts.keep("startup", draft)

    function change(key, value) {
        draft = Object.assign({}, draft, {[key]:value})
    }
    function reset() {
        slot = 0
        draft = DesktopPrefs.defaults.startup
    }
    function replaceShape(name) {
        const next = draft.sequence.slice()
        next[slot] = name
        change("sequence", next)
    }
    component Toggle: SettingSwitch {
        required property string field
        Layout.fillWidth: true
        checked: studio.draft[field]
        onToggled: studio.change(field, checked)
    }
    component Range: ColumnLayout {
        id: row
        required property string field
        required property string label
        property string suffix: " ms"
        Layout.fillWidth: true
        spacing: 1
        RowLayout {
            Layout.fillWidth: true
            RoleLabel { Layout.fillWidth: true; scope: "settings"; role: "body"; text: row.label }
            RoleLabel { scope: "settings"; role: "body"; color: Theme.primary; text: studio.draft[row.field] + row.suffix }
        }
        AuraSlider {
            Layout.fillWidth: true
            Layout.preferredHeight: 30
            style: AuraSlider.Thin
            name: row.label
            from: DesktopPrefs.limits[row.field][0]
            to: DesktopPrefs.limits[row.field][1]
            step: row.field === "indicatorSize" ? 2 : 10
            value: studio.draft[row.field]
            format: v => Math.round(v) + row.suffix
            onAdjusted: v => studio.change(row.field, Math.round(v))
        }
    }
    component ColorRole: ColumnLayout {
        id: option
        required property string field
        required property string title
        required property var names
        Layout.fillWidth: true
        RoleLabel { scope: "settings"; role: "body"; text: option.title }
        RowLayout {
            TypeSelector {
                Accessible.name: option.title
                Layout.fillWidth: true
                model: option.names
                currentIndex: studio.draft[option.field + "Role"]
                onActivated: i => {
                    if (!hex.acceptableInput)
                        studio.change(option.field + "Hex", DesktopPrefs.values.startup[option.field + "Hex"])
                    studio.change(option.field + "Role", i)
                }
            }
            TextField {
                id: hex
                visible: studio.draft[option.field + "Role"] === option.names.length - 1
                Accessible.name: option.title + " em hexadecimal"
                Layout.preferredWidth: 110
                font.family: Theme.mono
                color: acceptableInput ? Theme.textColor : Theme.error
                background: Rectangle { radius: 12; color: Theme.high; border.width: hex.activeFocus ? 2 : 0; border.color: Theme.primary }
                text: studio.draft[option.field + "Hex"]
                validator: RegularExpressionValidator { regularExpression: /#[a-fA-F0-9]{6}/ }
                onTextEdited: studio.change(option.field + "Hex", text)
                onEditingFinished: if (!acceptableInput) studio.change(option.field + "Hex", DesktopPrefs.values.startup[option.field + "Hex"])
            }
        }
    }

    Flickable {
        id: scroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentHeight: body.implicitHeight
        contentWidth: width
        ScrollBar.vertical: ScrollBar {}
        GridLayout {
            id: body
            width: scroll.width - 10
            columns: studio.narrow ? 1 : 2
            columnSpacing: 20
            rowSpacing: 12
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                Layout.fillWidth: true
                Layout.preferredWidth: 320
                Layout.minimumWidth: 0
                spacing: 10
                RoleLabel { scope: "settings"; role: "title"; text: "Inicialização" }
                StartupSplash {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(280, width * .66)
                    radius: Theme.desktopCorner
                    unit: Math.min(.8, width / 540)
                    settings: Object.assign({}, studio.draft, {
                        indicatorHex: DesktopPrefs.clean("indicatorHex", studio.draft.indicatorHex, "#b9dcca"),
                        backgroundHex: DesktopPrefs.clean("backgroundHex", studio.draft.backgroundHex, "#14161a")
                    })
                    animate: studio.watching
                }
                Toggle { text: "Tela de inicialização"; field: "enabled" }
                RoleLabel {
                    Layout.fillWidth: true
                    scope: "settings"; role: "body"
                    color: Theme.variant
                    wrapMode: Text.WordWrap
                    text: Motion.reduced ? "Movimento reduzido ativo" : "A prévia mostra o indicador. O desktop aparece assim que estiver pronto."
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 388
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignTop
                spacing: 12
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Repeater {
                        model: ["Exibição", "Indicador", "Cores"]
                        ChoiceButton {
                            required property int index
                            required property string modelData
                            Layout.fillWidth: true
                            text: modelData
                            first: index === 0
                            last: index === 2
                            chosen: studio.section === index
                            onClicked: studio.section = index
                        }
                    }
                }
                ColumnLayout {
                    visible: studio.section === 0
                    spacing: 3
                    Toggle { text: "Início da sessão"; field: "session"; last: false }
                    Toggle { text: "Reinício manual"; field: "restart"; first: false; last: false }
                    Toggle { text: "Recarga da configuração"; field: "reload"; first: false }
                    Toggle { Layout.topMargin: 8; text: "Transição para o desktop"; field: "reveal"; last: false }
                    Toggle { text: "Animar barras e moldura"; field: "barsEnter"; first: false; last: false; enabled: studio.draft.reveal }
                    Toggle { text: "Animar widgets"; field: "widgetsEnter"; first: false; enabled: studio.draft.reveal }
                    RoleLabel { Layout.topMargin: 8; scope: "settings"; role: "body"; text: "Com movimento reduzido" }
                    TypeSelector {
                        Layout.fillWidth: true
                        Accessible.name: "Com movimento reduzido"
                        model: ["Indicador estático", "Pular inicialização"]
                        currentIndex: studio.draft.skipReduced ? 1 : 0
                        onActivated: i => studio.change("skipReduced", i === 1)
                    }
                }
                ColumnLayout {
                    visible: studio.section === 1
                    spacing: 7
                    RoleLabel { scope: "settings"; role: "title"; text: "Sequência de formas" }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Repeater {
                            model: studio.draft.sequence.length
                            AbstractButton {
                                id: shapeButton
                                required property int index
                                readonly property string name: studio.draft.sequence[index] || "Circle"
                                Accessible.name: (index + 1) + " · " + Shapes.label(name)
                                Layout.fillWidth: true
                                Layout.minimumWidth: 22
                                Layout.preferredWidth: 34
                                implicitHeight: 40
                                onClicked: studio.slot = index
                                background: Rectangle {
                                    radius: 14
                                    color: studio.slot === shapeButton.index ? Theme.primaryContainer : shapeButton.hovered || shapeButton.visualFocus ? Theme.high : Theme.surface
                                    MaterialShape {
                                        anchors.centerIn: parent
                                        width: Math.min(26, parent.width - 4)
                                        height: width
                                        shape: MaterialShape[shapeButton.name]
                                        color: studio.slot === shapeButton.index ? Theme.primaryText : Theme.variant
                                    }
                                }
                            }
                        }
                    }
                    RowLayout {
                        TypeSelector {
                            Layout.fillWidth: true
                            Accessible.name: "Alterar forma selecionada"
                            model: Shapes.catalog.slice(1).map(Shapes.label)
                            currentIndex: Shapes.catalog.indexOf(studio.draft.sequence[studio.slot]) - 1
                            onActivated: i => studio.replaceShape(Shapes.catalog[i + 1])
                        }
                        IconButton {
                            glyph: "󰐕"; hint: "Acrescentar forma"
                            enabled: studio.draft.sequence.length < 8
                            onClicked: {
                                studio.change("sequence", studio.draft.sequence.concat(["Flower"]))
                                studio.slot = studio.draft.sequence.length - 1
                            }
                        }
                        IconButton {
                            glyph: "󰍴"; hint: "Remover forma"
                            enabled: studio.draft.sequence.length > 2
                            onClicked: {
                                const next = studio.draft.sequence.slice()
                                next.splice(studio.slot, 1)
                                studio.slot = Math.min(studio.slot, next.length - 1)
                                studio.change("sequence", next)
                            }
                        }
                    }
                    Range { field: "indicatorSize"; label: "Tamanho"; suffix: " px" }
                    Range { field: "turnMs"; label: "Tempo por volta" }
                    Range { field: "morphMs"; label: "Tempo por forma" }
                    TypeSelector {
                        Layout.fillWidth: true
                        Accessible.name: "Curva de transformação"
                        model: ["Suave", "Desacelerada", "Linear"]
                        currentIndex: studio.draft.curve
                        onActivated: i => studio.change("curve", i)
                    }
                }
                ColumnLayout {
                    visible: studio.section === 2
                    spacing: 12
                    ColorRole { title: "Fundo"; field: "background"; names: ["Base da paleta", "Superfície", "Personalizado"] }
                    ColorRole { title: "Indicador"; field: "indicator"; names: ["Primária", "Secundária", "Terciária", "Personalizado"] }
                    Toggle { text: "Mostrar marca AURAshell"; field: "branding" }
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        ChoiceButton { text: "Restaurar padrão"; onClicked: studio.reset() }
        RoleLabel {
            Layout.fillWidth: true
            scope: "settings"; role: "body"
            color: studio.valid ? Theme.variant : Theme.error
            text: !studio.valid ? "Confira as cores e use duas formas diferentes" : studio.dirty ? "Alterações pendentes" : ""
        }
        ChoiceButton {
            id: save
            text: DesktopPrefs.writing ? "Salvando…" : "Salvar"
            chosen: true
            enabled: studio.valid && studio.dirty && !DesktopPrefs.writing
            onClicked: DesktopPrefs.applyStartup(studio.draft)
        }
    }
}
