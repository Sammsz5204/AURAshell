pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Item {
    id: surface
    required property var pane
    required property var desk
    readonly property bool tight: width < 590
    readonly property bool tiny: height < 320
    function activate() {
        Files.active = pane.slot;
        desk.focusDesk();
    }
    function menu(button, bg = true) {
        activate();
        desk.menuAt(button, 0, button.height, bg);
    }
    Rectangle {
        visible: Files.split && surface.pane.slot === 1
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: surface.desk.denseSplit ? parent.width : 1
        height: surface.desk.denseSplit ? 1 : parent.height
        color: surface.desk.denseSplit ? "transparent" : Theme.outlineVariant
    }
    TapHandler {
        onPressedChanged: if (pressed)
            Files.active = surface.pane.slot
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Files.split && surface.pane.slot ? 7 : 0
        anchors.rightMargin: Files.split && !surface.pane.slot ? 7 : 0
        spacing: surface.tiny ? 2 : 6
        RowLayout {
            visible: !surface.tiny || surface.pane.tabs.length > 1
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            Layout.maximumHeight: 34
            spacing: 4
            ListView {
                id: tabs
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                orientation: ListView.Horizontal
                spacing: 4
                clip: true
                model: surface.pane.tabs
                boundsBehavior: Flickable.StopAtBounds
                currentIndex: surface.pane.current
                function ensureTab() {
                    if (currentIndex >= 0 && width > 0)
                        positionViewAtIndex(currentIndex, ListView.Contain);
                }
                onCurrentIndexChanged: Qt.callLater(ensureTab)
                onWidthChanged: Qt.callLater(ensureTab)
                onContentWidthChanged: Qt.callLater(ensureTab)
                highlightMoveDuration: Motion.effectsDefault
                delegate: Rectangle {
                    id: tab
                    required property int index
                    required property var modelData
                    width: Math.min(tabs.width, Math.max(98, Math.min(171, Math.floor((tabs.width - 4 * (tabs.count - 1)) / Math.max(1, tabs.count)), label.implicitWidth + 74)))
                    height: 33
                    radius: 16
                    color: drop.containsDrag || reorder.containsDrag ? Theme.tertiaryContainer : index === surface.pane.current ? (surface.pane.focused ? Theme.primaryContainer : Theme.highest) : touch.containsMouse ? Theme.high : "transparent"
                    Behavior on color {
                        ColorAnimation {
                            duration: Motion.effectsFast
                        }
                    }
                    FileLabel {
                        id: label
                        x: 13
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 46
                        text: Files.name(tab.modelData.path)
                        font.pixelSize: 13
                        color: Theme.textColor
                    }
                    MouseArea {
                        id: touch
                        anchors.fill: parent
                        anchors.rightMargin: 31
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        hoverEnabled: true
                        onClicked: m => {
                            surface.activate();
                            if (m.button === Qt.MiddleButton)
                                surface.pane.closeTab(tab.index);
                            else {
                                surface.pane.switchTo(tab.index);
                                if (m.button === Qt.RightButton)
                                    Files.menu = {
                                        x: mapToItem(surface.desk, m.x, m.y).x,
                                        y: 90,
                                        tab: true
                                    };
                            }
                        }
                        drag.target: ghost
                        drag.axis: Drag.XAxis
                        onPressed: {
                            Files.tabDrag = tab.index;
                            Files.tabPane = surface.pane;
                        }
                        onReleased: {
                            if (ghost.Drag.active)
                                ghost.Drag.drop();
                            ghost.x = 0;
                            Files.tabDrag = -1;
                        }
                        Item {
                            id: ghost
                            width: 1
                            height: 1
                            y: 12
                            Drag.active: touch.drag.active
                            Drag.keys: ["aura-tab"]
                            Drag.hotSpot.x: -20
                        }
                    }
                    FileButton {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30
                        height: 30
                        glyph: "×"
                        hint: "Fechar aba"
                        onClicked: {
                            surface.activate();
                            surface.pane.closeTab(tab.index);
                        }
                    }
                    FileDrop {
                        id: drop
                        destination: tab.modelData.path
                    }
                    DropArea {
                        id: reorder
                        anchors.fill: parent
                        keys: ["aura-tab"]
                        onDropped: d => {
                            if (Files.tabPane === surface.pane)
                                surface.pane.reorder(Files.tabDrag, tab.index);
                            d.acceptProposedAction();
                        }
                    }
                }
            }
            FileButton {
                glyph: "+"
                hint: "Nova aba"
                onClicked: {
                    surface.activate();
                    surface.pane.add();
                }
            }
            FileButton {
                visible: !surface.tight
                glyph: "󰑐"
                hint: "Atualizar"
                onClicked: {
                    surface.activate();
                    surface.pane.load();
                }
            }
            FileButton {
                glyph: "󰕰"
                hint: "Dividir painel"
                selected: Files.split
                onClicked: {
                    surface.activate();
                    Files.split = !Files.split;
                }
            }
            FileButton {
                glyph: "󰍜"
                hint: "Mais opções"
                onClicked: surface.menu(this)
            }
        }
        RowLayout {
            visible: !surface.pane.selected.length
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            Layout.maximumHeight: 40
            spacing: 4
            FileButton {
                glyph: "󰁍"
                hint: "Voltar"
                enabled: !!surface.pane.tab.back.length
                onClicked: {
                    surface.activate();
                    surface.pane.history(true);
                }
            }
            FileButton {
                visible: !surface.tight
                glyph: "󰁔"
                hint: "Avançar"
                enabled: !!surface.pane.tab.forward.length
                onClicked: {
                    surface.activate();
                    surface.pane.history(false);
                }
            }
            FileButton {
                visible: surface.pane.local
                glyph: "󰁝"
                hint: "Pasta superior"
                onClicked: {
                    surface.activate();
                    surface.pane.parent();
                }
            }
            ListView {
                id: crumbs
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                Layout.minimumWidth: 0
                clip: true
                orientation: ListView.Horizontal
                boundsBehavior: Flickable.StopAtBounds
                model: {
                    const path = surface.pane.path;
                    if (!surface.pane.local)
                        return [path];
                    if (path === Files.home || path.startsWith(Files.home + "/")) {
                        let list = [Files.home], v = Files.home;
                        for (const part of path.slice(Files.home.length).split("/").filter(Boolean)) {
                            v += "/" + part;
                            list.push(v);
                        }
                        return list;
                    }
                    let list = ["/"], value = "";
                    for (const part of path.split("/").filter(Boolean)) {
                        value += "/" + part;
                        list.push(value);
                    }
                    return list;
                }
                onCountChanged: Qt.callLater(positionViewAtEnd)
                onWidthChanged: Qt.callLater(positionViewAtEnd)
                onContentWidthChanged: Qt.callLater(positionViewAtEnd)
                delegate: AbstractButton {
                    id: crumb
                    required property string modelData
                    required property int index
                    readonly property bool finalItem: index === crumbs.count - 1
                    width: Math.max(1, Math.min(crumbs.width, txt.implicitWidth + 16))
                    height: 39
                    hoverEnabled: true
                    Accessible.name: modelData
                    contentItem: FileLabel {
                        id: txt
                        text: (crumb.modelData === Files.home ? "Pasta pessoal" : Files.name(crumb.modelData)) + (crumb.finalItem ? "" : "   ›")
                        font.weight: crumb.finalItem ? Font.Bold : Font.Medium
                        font.pixelSize: crumb.finalItem ? (surface.tight ? 18 : 23) : 14
                        color: crumb.finalItem ? Theme.textColor : Theme.variant
                        horizontalAlignment: Text.AlignHCenter
                    }
                    background: Rectangle {
                        color: crumb.hovered ? Theme.high : "transparent"
                        radius: 14
                    }
                    onClicked: {
                        surface.activate();
                        if (finalItem && surface.pane.local)
                            surface.desk.address();
                        else
                            surface.pane.go(modelData);
                    }
                    FileDrop {
                        destination: crumb.modelData
                    }
                }
            }
            FileButton {
                visible: !surface.tight
                glyph: "󰏫"
                hint: "Editar endereço"
                onClicked: {
                    surface.activate();
                    surface.desk.address();
                }
            }
            FileButton {
                visible: surface.pane.trash
                glyph: "󰆴"
                danger: true
                hint: "Esvaziar lixeira"
                enabled: !!surface.pane.rows.length
                onClicked: {
                    surface.activate();
                    Files.action("empty");
                }
            }
            FileButton {
                visible: surface.pane.local && !surface.tight
                glyph: "+"
                text: "Novo"
                selected: true
                onClicked: surface.menu(this)
            }
            RowLayout {
                spacing: 2
                visible: !surface.pane.home
                Repeater {
                    model: ["󰕰", "󰍜", "󰕴"]
                    FileButton {
                        required property int index
                        required property string modelData
                        glyph: modelData
                        hint: ["Grade", "Lista", "Compacto"][index]
                        solid: true
                        selected: surface.pane.tab.view === index
                        first: index === 0
                        last: index === 2
                        implicitWidth: surface.tight ? 30 : 36
                        onClicked: {
                            surface.activate();
                            surface.pane.view(index);
                        }
                    }
                }
            }
            FileButton {
                visible: surface.pane.home
                glyph: "󰝖"
                hint: "Seções da página inicial"
                onClicked: {
                    Files.close();
                    Utilities.settings(11);
                }
            }
            FileButton {
                visible: surface.tiny
                glyph: "󰍜"
                hint: "Mais opções"
                onClicked: surface.menu(this)
            }
        }
        RowLayout {
            visible: surface.pane.selected.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            Layout.maximumHeight: 40
            spacing: 2
            FileButton {
                glyph: "×"
                text: surface.tight ? String(surface.pane.selected.length) : surface.pane.selected.length + (surface.pane.selected.length === 1 ? " selecionado" : " selecionados")
                hint: "Limpar seleção"
                solid: true
                onClicked: surface.pane.select(-1)
            }
            Item {
                Layout.fillWidth: true
            }
            Repeater {
                model: surface.pane.trash ? [["restore", "󰁯", "Restaurar"], ["purge", "󰆴", "Excluir para sempre"]] : [["cut", "󰆐", "Recortar"], ["copy", "󰆏", "Copiar"], ["rename", "󰏫", "Renomear"], ["trash", "󰆴", "Lixeira"], ["info", "󰋼", "Visualizar"], ["send", "󰁔", "Copiar para outro painel"]]
                FileButton {
                    required property var modelData
                    visible: modelData[0] === "send" ? Files.split && Files.other.local : modelData[0] === "rename" ? surface.pane.selected.length === 1 : !(modelData[0] === "info" && surface.tight)
                    glyph: modelData[1]
                    hint: modelData[2]
                    implicitWidth: surface.tight ? 31 : 36
                    onClicked: {
                        surface.activate();
                        Files.action(modelData[0]);
                    }
                }
            }
            FileButton {
                glyph: "󰇙"
                hint: "Ações da seleção"
                onClicked: surface.menu(this, false)
            }
        }
        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            Layout.minimumWidth: 0
            sourceComponent: surface.pane.home ? home : browser
            Component {
                id: home
                FileHome {
                    desk: surface.desk
                    pane: surface.pane
                }
            }
            Component {
                id: browser
                FileBrowser {
                    desk: surface.desk
                    pane: surface.pane
                }
            }
        }
        RowLayout {
            visible: !surface.tiny && (!surface.pane.home || surface.pane.busy)
            Layout.fillWidth: true
            Layout.preferredHeight: 20
            FileLabel {
                Layout.fillWidth: true
                font.pixelSize: 12
                color: Theme.variant
                text: (surface.pane.busy ? "Buscando · " : "") + surface.pane.rows.length + (surface.pane.rows.length === 1 ? " item" : " itens") + (surface.pane.selected.length ? "    " + surface.pane.selected.length + (surface.pane.selected.length === 1 ? " selecionado" : " selecionados") : "")
            }
            FileButton {
                visible: surface.pane.busy
                glyph: "×"
                height: 21
                hint: "Cancelar busca"
                onClicked: surface.pane.cancel()
            }
            FileButton {
                visible: !surface.pane.busy && !surface.pane.home
                implicitHeight: 24
                glyph: surface.pane.tab.desc ? "↓" : "↑"
                text: ({
                        name: "Nome",
                        size: "Tamanho",
                        time: "Data",
                        kind: "Tipo"
                    })[surface.pane.tab.sort]
                onClicked: {
                    surface.activate();
                    Files.menu = {
                        sort: true,
                        x: mapToItem(surface.desk, 0, 0).x,
                        y: mapToItem(surface.desk, 0, 0).y
                    };
                }
            }
        }
    }
}
