pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Widgets
import M3Shapes
import qs.design
import qs.core

FocusScope {
    id: hub
    required property var owner
    readonly property bool compact: Gaming.prefs.compact
    readonly property bool narrow: width<760
    readonly property var games: owner.showingSurface || owner.forwarding ? GameLibrary.filter(query.text,section) : []
    readonly property var tabs: ["Instalados","Favoritos","Recentes","Steam","Aplicativos"]
    property int section: 0
    property string issue: ""
    function start(row) {
        if (!row) return
        if (GameLibrary.launch(row.id)) owner.requestedVisible=false
        else issue="Inicializador indisponível"
    }
    function init() {
        GameLibrary.ensure()
        query.forceActiveFocus()
    }
    Component.onCompleted: init()
    Connections {
        target: hub.owner
        function onRequestedVisibleChanged() { if (hub.owner.requestedVisible) hub.init() }
    }
    onGamesChanged: grid.currentIndex=games.length?0:-1
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 14
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            RowLayout {
                Layout.preferredWidth: hub.narrow ? 40 : 168
                MaterialShape {
                    implicitWidth: 40
                    implicitHeight: 40
                    shape: Gaming.active ? MaterialShape.Sunny : MaterialShape.Cookie6Sided
                    animationDuration: Motion.effectsDefault
                    color: Theme.primary
                    Text { anchors.centerIn:parent; text:"󰊗"; font.family:Theme.mono; font.pixelSize:22; color:Theme.primaryInk }
                }
                RoleLabel { text:"Game Hub"; role:"title"; visible:!hub.narrow; font.pixelSize:21; font.bold:true }
            }
            AuraSearchField {
                id: query
                Layout.fillWidth: true
                implicitHeight: 44
                color: Theme.textColor
                placeholderTextColor: Theme.variant
                placeholderText: "Buscar jogos"
                leftPadding: 18
                font.pixelSize: 16
                background: Rectangle {
                    color: Theme.high
                    radius: 22
                    border.width: query.activeFocus ? 2 : 0
                    border.color: Theme.primary
                }
                onAccepted: hub.start(hub.games[grid.currentIndex])
                Keys.onDownPressed: grid.forceActiveFocus()
            }
            ChoiceButton {
                text: hub.width<630 ? "" : Gaming.active ? "Modo ativo" : "Modo de jogo"
                glyph: "󰓅"
                chosen: Gaming.active
                Accessible.name: "Alternar modo de jogo"
                onClicked: Gaming.toggle()
            }
            IconButton { glyph:"󰒓"; hint:"Ajustes de jogos"; onClicked:Gaming.settings() }
            IconButton { glyph:"󰅖"; hint:"Fechar"; onClicked:hub.owner.requestedVisible=false }
        }
        RowLayout {
            spacing: 10
            ColumnLayout {
                Layout.preferredWidth: hub.narrow ? 46 : 166
                Layout.maximumWidth: hub.narrow ? 46 : 166
                Layout.minimumWidth: hub.narrow ? 46 : 166
                Layout.fillHeight: true
                spacing: 4
                Repeater {
                    model: hub.tabs
                    ChoiceButton {
                        required property int index
                        required property string modelData
                        Layout.fillWidth: true
                        implicitHeight: 42
                        text: hub.narrow ? "" : modelData
                        glyph: ["󰀻","󰓎","󰥔","󰓓","󰏘"][index]
                        Accessible.name: modelData
                        chosen: hub.section===index
                        restTone: Theme.low
                        onClicked: hub.section=index
                        SurfaceHint { owner:parent; showing:parent.hovered && hub.narrow; label:parent.modelData }
                    }
                }
                Item { Layout.fillHeight:true }
                ChoiceButton {
                    Layout.fillWidth:true
                    text: hub.narrow ? "" : "Adicionar jogo"
                    glyph: "󰐕"
                    Accessible.name:"Adicionar jogo"
                    chosen:true
                    onClicked: { Gaming.selectedId=""; Gaming.settings() }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 640
                Layout.fillHeight: true
                radius: 26
                color: Theme.surface
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    RowLayout {
                        Layout.leftMargin: 6
                        RoleLabel {
                            Layout.fillWidth: true
                            role: "headline"
                            font.pixelSize: 23
                            text: hub.tabs[hub.section] + "  ·  " + hub.games.length
                        }
                        IconButton { glyph:"󰑓"; hint:"Atualizar"; enabled:!GameLibrary.busy; onClicked:GameLibrary.ensure(true) }
                        ChoiceButton { first:true;last:false;glyph:"󰀻";Accessible.name:"Grade";chosen:!hub.compact;onClicked:Gaming.set("compact",false) }
                        ChoiceButton { first:false;last:true;glyph:"󰍜";Accessible.name:"Lista";chosen:hub.compact;onClicked:Gaming.set("compact",true) }
                    }
                    Text {
                        Layout.fillWidth:true
                        color: Theme.error
                        visible: !!text
                        text: hub.issue || GameLibrary.error
                    }
                    GridView {
                        id: grid
                        Layout.fillHeight:true
                        Layout.fillWidth:true
                        clip:true
                        cellWidth: width / Math.max(1,hub.compact ? 1 : Math.floor(width/186))
                        cellHeight: hub.compact ? 76 : Math.min(290,cellWidth*1.26)
                        model: hub.games
                        reuseItems:true
                        cacheBuffer: 0
                        boundsBehavior:Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar {}
                        Keys.onReturnPressed: hub.start(hub.games[currentIndex])
                        Keys.onEnterPressed: hub.start(hub.games[currentIndex])
                        Text {
                            anchors.centerIn: parent
                            width: Math.max(0,parent.width-20)
                            horizontalAlignment:Text.AlignHCenter
                            wrapMode:Text.Wrap
                            color: Theme.variant
                            font.family: Theme.sans
                            visible: !grid.count
                            text: GameLibrary.busy ? "Lendo a biblioteca…" : query.text ? "Nenhum jogo encontrado" : hub.section===1 ? "Marque a estrela para guardar seus favoritos" : hub.section===2 ? "Jogos iniciados pela Aura aparecem aqui" : "Nenhum jogo nesta seção. Use + para adicionar um aplicativo."
                        }
                        delegate: Item {
                            id: tile
                            required property var modelData
                            required property int index
                            readonly property var game: modelData
                            readonly property bool favorite: Gaming.store.favorites.includes(game.id)
                            readonly property bool selected: grid.activeFocus && grid.currentIndex===index
                            width: grid.cellWidth
                            height: grid.cellHeight
                            Rectangle {
                                anchors.fill:parent
                                anchors.margins:4
                                radius: 22
                                color: tile.selected ? Theme.secondaryContainer : mouse.containsMouse ? Theme.highest : Theme.high
                                Behavior on color { ColorAnimation { duration:Motion.effectsFast } }
                                MouseArea {
                                    id: mouse
                                    anchors.fill:parent
                                    hoverEnabled:true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { grid.currentIndex=tile.index;hub.start(tile.game) }
                                }
                                ClippingRectangle {
                                    id: art
                                    x: 5
                                    y: 5
                                    width: hub.compact ? 58 : parent.width-10
                                    height: hub.compact ? 58 : parent.height-89
                                    radius: Gaming.prefs.art===1 ? Math.min(width,height)/2 : 18
                                    topRightRadius: Gaming.prefs.art===2 ? Math.min(66,height/2) : radius
                                    bottomLeftRadius: topRightRadius
                                    color: [Theme.primaryContainer,Theme.tertiaryContainer,Theme.secondaryContainer][tile.index%3]
                                    MaterialShape {
                                        anchors.centerIn: parent
                                        width: Math.min(parent.width,parent.height)*.85
                                        height:width
                                        shape:[MaterialShape.Gem,MaterialShape.Sunny,MaterialShape.PuffyDiamond][tile.index%3]
                                        color: Qt.alpha(Theme.textColor,.12)
                                        visible: !picture.visible
                                    }
                                    Image {
                                        id: picture
                                        anchors.centerIn:parent
                                        width: tile.game.art ? art.width : Math.min(72,art.height*.65)
                                        height: tile.game.art ? art.height : width
                                        source: tile.game.art || (tile.game.entry ? AppCatalog.icon(tile.game.entry) : "")
                                        visible:status===Image.Ready
                                        asynchronous:true
                                        sourceSize.width: tile.game.art ? 380 : 96
                                        sourceSize.height: tile.game.art ? 400 : 96
                                        fillMode: tile.game.art ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                                        cache:false
                                        scale: mouse.pressed ? .95 : mouse.containsMouse ? 1.04 : 1
                                        Behavior on scale { NumberAnimation {duration:Motion.effectsFast} }
                                    }
                                    Text {
                                        anchors.centerIn:parent
                                        visible: !picture.visible
                                        font.family:Theme.mono
                                        font.pixelSize:Math.min(48,art.height*.5)
                                        text:tile.game.steam?"󰓓":"󰊗"
                                        color: Theme.textColor
                                    }
                                }
                                Column {
                                    x: hub.compact?76:12
                                    y: hub.compact?13:art.height+10
                                    width: Math.max(0,parent.width-x-(hub.compact?155:12))
                                    spacing: 2
                                    Text {
                                        width:parent.width
                                        text:tile.game.title
                                        textFormat:Text.PlainText
                                        color:Theme.textColor
                                        font.family:Theme.sans
                                        font.pixelSize:15
                                        font.bold:true
                                        elide:Text.ElideRight
                                    }
                                    Text {text:tile.game.source;color:Theme.variant;font.family:Theme.sans;font.pixelSize:12}
                                }
                                Row {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 9
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin:hub.compact ? 19 : 6
                                    spacing:3
                                    IconButton {glyph:"󰐊";hint:"Jogar";active:true;enabled:tile.game.available;onClicked:hub.start(tile.game)}
                                    IconButton {glyph:tile.favorite?"󰓎":"󰓏";hint:"Favoritar";active:tile.favorite;onClicked:GameLibrary.toggle("favorites",tile.game.id)}
                                    IconButton {glyph:"󰉋";hint:"Pasta do jogo";visible:!!tile.game.folder;onClicked:Files.open(tile.game.folder)}
                                    IconButton {
                                        glyph:"󰒓";hint:"Perfil do jogo"
                                        onClicked:{ Gaming.selectedId=tile.game.id; Gaming.settings() }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
