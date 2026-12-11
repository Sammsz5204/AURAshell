pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: menu
    required property var desk
    readonly property var spec: Files.menu || ({})
    readonly property var pane: Files.current
    readonly property var item: spec.item || pane.chosen
    readonly property bool once: !!spec.item || pane.selected.length === 1
    readonly property string wallpaper: Appearance.data.walls?.[Files.output] || ""
    readonly property var entries: {
        if (spec.sort)
            return [["sort-name", "Nome", "󰬴"], ["sort-size", "Tamanho", "󰋊"], ["sort-kind", "Tipo", "󰈔"], ["sort-time", "Data", "󰃭"]];
        if (spec.tab)
            return [["duplicateTab", "Duplicar aba", "󰆏"], ["closeTab", "Fechar aba", "×"], ["reopen", "Reabrir aba", "󰁯", pane.closed.length]];
        if (spec.background)
            return [["wall", "Papel de parede na pasta", "󰈟", !!wallpaper], ["mkdir", "Nova pasta", "󰉋", pane.local, "Ctrl Shift N"], ["touch", "Novo arquivo", "󰈔", pane.local, "Ctrl N"], ["paste", "Colar", "󰆒", pane.local, "Ctrl V"], ["terminal", "Abrir terminal", "󰆍", pane.local], ["pin", Files.prefs.favorites.includes(pane.path) ? "Desafixar pasta" : "Fixar pasta", "󰐃", pane.local], ["undo", "Desfazer", "󰁯", Files.undoCount > 0, "Ctrl Z"], ["refresh", "Atualizar", "󰑐", true, "F5"], ["hidden", Files.prefs.showHidden ? "Ocultar arquivos ocultos" : "Mostrar arquivos ocultos", "󰈈", true, "Ctrl H"], ["address", "Editar endereço", "󰏫", true, "Ctrl L"], ["details", Files.prefs.details ? "Ocultar detalhes" : "Exibir detalhes", "󰋼", !Files.split && desk.width > 915], ["newTab", "Nova aba", "+", true, "Ctrl T"], ["duplicateTab", "Duplicar aba", "󰆏"], ["reopen", "Reabrir aba", "󰁯", pane.closed.length], ["settings", "Preferências", "󰒓"]];
        if (pane.trash)
            return [["restore", "Restaurar", "󰁯"], ["info", "Propriedades", "󰋼", once], ["purge", "Excluir para sempre", "󰆴"]];
        return [["open", "Abrir", "󰋜", once, "Enter"], ["apps", "Abrir com…", "󰀻", once && !item?.dir && !item?.broken], ["newTab", "Abrir em nova aba", "󰓩", once && !!item?.dir], ["pin", Files.prefs.favorites.includes(item?.path) ? "Desafixar" : "Fixar pasta", "󰐃", once && !!item?.dir], ["reveal", "Mostrar na pasta", "󰉋", !!spec.item || pane.searching], ["cut", "Recortar", "󰆐", true, "Ctrl X"], ["copy", "Copiar", "󰆏", true, "Ctrl C"], ["send", "Copiar para outro painel", "󰁔", Files.split && Files.other.local], ["moveTo", "Mover para outro painel", "󰁔", Files.split && Files.other.local], ["duplicate", "Duplicar", "󰆏", pane.local, "Ctrl D"], ["pasteLink", "Criar link simbólico", "󰌷", pane.local], ["rename", "Renomear", "󰏫", once && !spec.item, "F2"], ["copyPath", "Copiar caminho", "󰌷"], ["copyName", "Copiar nome", "󰬴"], ["info", "Propriedades", "󰋼", once, "Espaço"], ["trash", "Mover à lixeira", "󰆴", !spec.item, "Del"], ["delete", "Excluir para sempre", "󰆴", !spec.item]];
    }
    function choose(op) {
        const path = item?.path, bg = spec.background, home = spec.item;
        Files.menu = null;
        if (op.startsWith("sort-"))
            pane.order(op.slice(5));
        else
            switch (op) {
            case "open":
                pane.openItem(home || pane.chosen);
                break;
            case "wall":
                Files.resolve(wallpaper, true);
                break;
            case "reveal":
                Files.resolve(path, true);
                break;
            case "pin":
                Files.star(bg ? pane.path : path);
                break;
            case "address":
                desk.address();
                break;
            case "newTab":
                pane.add(!bg && path ? path : pane.path);
                break;
            case "duplicateTab":
                pane.add(pane.path, Object.assign({}, pane.tab));
                break;
            case "closeTab":
                pane.closeTab();
                break;
            case "reopen":
                pane.reopen();
                break;
            case "refresh":
                pane.load();
                break;
            case "hidden":
                Files.set("showHidden", !Files.prefs.showHidden);
                break;
            case "details":
                Files.set("details", !Files.prefs.details);
                break;
            case "settings":
                Files.close();
                Utilities.settings(11);
                break;
            case "info":
                Files.inspect(path);
                break;
            case "apps":
                Files.send("apps", {
                    path
                });
                break;
            default:
                Files.action(op, home ? [path] : null);
            }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: Files.menu = null
    }
    Rectangle {
        width: Math.min(276, parent.width - 20)
        height: Math.min(parent.height - 24, items.contentHeight + 18)
        x: Math.max(10, Math.min(parent.width - width - 10, menu.spec.x || 0))
        y: Math.max(10, Math.min(parent.height - height - 10, menu.spec.y || 0))
        radius: 23
        color: Theme.highest
        ListView {
            id: items
            anchors.fill: parent
            anchors.margins: 9
            clip: true
            model: menu.entries.filter(r => r.length < 4 || !!r[3])
            ScrollBar.vertical: ScrollBar {}
            delegate: AbstractButton {
                id: opt
                required property var modelData
                hoverEnabled: true
                Accessible.name: modelData[1]
                width: items.width
                height: 35
                background: Rectangle {
                    radius: 15
                    color: opt.hovered || opt.visualFocus ? Theme.primaryContainer : "transparent"
                }
                contentItem: RowLayout {
                    spacing: 12
                    FileLabel {
                        Layout.leftMargin: 10
                        text: opt.modelData[2]
                        font.family: Theme.mono
                        font.pixelSize: 16
                        color: ["delete", "purge"].includes(opt.modelData[0]) ? Theme.error : Theme.primary
                    }
                    FileLabel {
                        Layout.fillWidth: true
                        text: opt.modelData[1]
                        font.pixelSize: 13
                    }
                    FileLabel {
                        Layout.rightMargin: 10
                        text: opt.modelData[4] || ""
                        color: Theme.variant
                        font.pixelSize: 11
                    }
                }
                onClicked: menu.choose(modelData[0])
            }
        }
    }
}
