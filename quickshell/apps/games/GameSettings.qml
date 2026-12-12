pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.design
import qs.core

ScrollView {
    id: editor
    clip: true
    contentWidth: availableWidth
    readonly property var games: GameLibrary.entries
    readonly property var game: games.find(v=>v.id===Gaming.selectedId)
    readonly property var rule: Gaming.profiles.find(v=>v.id===Gaming.selectedId)
    readonly property var policies: ["default","quiet","hud","off"]
    readonly property var apps: AppCatalog.apps.map(v=>v.entry)
    Component.onCompleted: GameLibrary.ensure()

    component Field: TextField {
        Layout.fillWidth:true
        Layout.minimumWidth: 60
        implicitHeight: 38
        leftPadding:14
        rightPadding:14
        selectByMouse:true
        font.family:Theme.sans
        color:Theme.textColor
        placeholderTextColor:Theme.variant
        background:Rectangle {
            color:Theme.surface
            radius: 14
            border.width:parent.activeFocus?2:0
            border.color:Theme.primary
        }
    }
    component Heading: RoleLabel {
        Layout.topMargin: 8
        Layout.fillWidth: true
        font.pixelSize: 19
        font.bold:true
        role:"title"
    }
    component Option: SettingSwitch {
        required property string name
        Layout.fillWidth:true
        checked: !!Gaming.prefs[name]
        onClicked: Gaming.set(name,checked)
    }
    component Line: RowLayout {
        required property string name
        required property string title
        required property string help
        Layout.fillWidth:true
        RoleLabel { text:parent.title; Layout.preferredWidth:Math.min(182,editor.availableWidth*.31) }
        Field {
            id: entry
            text: Gaming.prefs[parent.name]
            placeholderText: parent.help
            onTextEdited: Gaming.set(parent.name,text)
        }
    }
    ColumnLayout {
        width:editor.availableWidth
        spacing:6
        RowLayout {
            Heading {
                text: Gaming.active ? "Modo de jogo · ativo" : "Modo de jogo"
                color: Theme.primary
            }
            ChoiceButton {text:"Game Hub";glyph:"󰊗";onClicked:Gaming.hub()}
            ChoiceButton {text:"Automático";visible:Gaming.manual!==0;onClicked:Gaming.follow()}
            ChoiceButton {text:Gaming.active?"Desativar":"Ativar";chosen:Gaming.active;onClicked:Gaming.toggle()}
        }
        RoleLabel {Layout.fillWidth:true; text:Gaming.manual ? "Controle manual" : Gaming.match ? "Aplicativo · "+Gaming.match.key : "O modo de jogo ajusta apenas a Aura";color:Theme.variant}
        Option {name:"auto";text:"Detectar jogos pelas janelas visíveis"}
        Option {name:"steam";text:"Reconhecer a classe steam_app_ID";enabled:Gaming.prefs.auto}
        Option {name:"fullscreen";text:"Exigir tela cheia por padrão";enabled:Gaming.prefs.auto}
        Line {name:"include";title:"Incluir classes";help:"IDs de janela, separados por vírgula"}
        Line {name:"exclude";title:"Excluir classes";help:"A exclusão tem prioridade"}
        Heading {text:"Biblioteca e perfis"}
        RowLayout {
            TypeSelector {
                id: available
                Layout.fillWidth:true
                model:editor.apps.map(e=>e.name)
                Accessible.name:"Aplicativo instalado"
            }
            ChoiceButton {
                readonly property var app:editor.apps[available.currentIndex]
                enabled:!!app
                text:app && Gaming.store.registered.includes(app.id) ? "Remover atalho" : "Adicionar jogo"
                onClicked:GameLibrary.toggle("registered",app.id)
            }
        }
        TypeSelector {
            Layout.fillWidth:true
            model:["Escolher jogo para configurar"].concat(editor.games.map(v=>v.title))
            currentIndex:editor.games.findIndex(v=>v.id===Gaming.selectedId)+1
            onActivated:i=>Gaming.selectedId=editor.games[i-1]?.id || ""
        }
        ColumnLayout {
            visible: !!editor.game
            Layout.fillWidth:true
            RowLayout {
                Field {
                    id: appId
                    placeholderText:"Classe da janela"
                    text:editor.rule?.app || editor.game?.app || ""
                }
                TypeSelector {
                    id: mode
                    Layout.preferredWidth: 172
                    model:["Padrão","Silencioso","Exibir HUD","Nunca ativar"]
                    currentIndex: Math.max(0,editor.policies.indexOf(editor.rule?.mode))
                }
            }
            RowLayout {
                SettingSwitch {id: windowed;Layout.fillWidth:true;text:"Também em janela";checked:!!editor.rule?.windowed}
                ChoiceButton { text:"Limpar";enabled:!!editor.rule;onClicked:Gaming.saveRule(Gaming.selectedId,"","",false) }
                ChoiceButton {
                    text:"Aplicar perfil"
                    enabled:!!appId.text.trim()
                    chosen:true
                    onClicked:Gaming.saveRule(Gaming.selectedId,appId.text,editor.policies[mode.currentIndex],windowed.checked)
                }
            }
        }
        RowLayout {
            RoleLabel {text:"Capas";Layout.fillWidth:true}
            TypeSelector {
                model:["Arredondadas","Cápsula","Assimétricas"]
                currentIndex:Gaming.prefs.art
                onActivated:i=>Gaming.set("art",i)
            }
        }
        Option {name:"history";text:"Lembrar os últimos 30 jogos iniciados pela Aura"}
        ChoiceButton {visible:Gaming.store.recent.length>0;text:"Limpar recentes";onClicked:DesktopPrefs.set("gaming","recent",[])}
        SettingSwitch {
            Layout.fillWidth:true
            text:"Jogos na busca sem prefixo"
            checked:LauncherConfig.get("games").universal
            onClicked:LauncherConfig.change("games","universal",checked)
        }
        Heading {text:"Durante a partida"}
        Option {name:"frame";text:"Ocultar moldura"}
        Line {name:"bars";title:"Ocultar barras";help:"1, 2 ou * para todas"}
        Line {name:"groups";title:"Ocultar ilhas";help:"Barra.ilha, por exemplo 1.2, 2.1"}
        Option {name:"widgets";text:"Pausar widgets da área de trabalho"}
        Option {name:"overlays";text:"Ocultar avisos de volume e dispositivos"}
        Option {name:"quiet";text:"Não perturbe temporário"}
        Option {name:"critical";text:"Permitir avisos críticos durante o jogo"}
        Line {name:"allow";title:"Permitir avisos";help:"Nomes de aplicativos, separados por vírgula"}
        Option {name:"motion";text:"Reduzir animações, efeitos e prévias"}
        Option {name:"telemetry";text:"Reduzir amostragem em segundo plano"}
        Option {name:"hud";text:"HUD de desempenho · sem captura do mouse"}
        Line {name:"metrics";title:"Métricas do HUD";help:"cpu, gpu, ram, temp, gtemp, clock"}
        RoleLabel {Layout.fillWidth:true;text:DesktopPrefs.saveError;visible:!!text;color:Theme.error}
    }
}
