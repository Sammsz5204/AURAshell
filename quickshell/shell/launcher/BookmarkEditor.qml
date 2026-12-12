pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.core
import qs.design
import "Actions.js" as Actions

ColumnLayout {
    id: editor
    property string editing: ""
    readonly property var kinds: ["site", "path", "file", "app", "action"]
    readonly property string kind: kinds[types.currentIndex]
    readonly property var commands: Actions.commands.concat(Actions.tools.filter(a => !Actions.commands.some(c => c[0] === a[0])))
    readonly property var items: LauncherConfig.bookmarks
    readonly property string target: kind === "action" ? commands[command.currentIndex]?.[0] || "" : link.text.trim()
    function edit(b) {
        editing = b?.id || "";
        name.text = b?.title || "";
        types.currentIndex = Math.max(0, kinds.indexOf(b?.kind));
        link.text = b?.target || "";
        command.currentIndex = Math.max(0, commands.findIndex(c => c[0] === b?.target));
        name.forceActiveFocus();
    }
    function apply() {
        const row = {
            id: editing || String(Date.now()),
            title: name.text.trim(),
            target,
            kind
        };
        LauncherConfig.save("bookmarks", editing ? items.map(b => b.id === editing ? row : b) : items.concat([row]));
        edit(null);
    }
    component Field: AuraSearchField {
        Layout.fillWidth: true
        Layout.minimumWidth: 54
        color: Theme.textColor
        placeholderTextColor: Theme.variant
        selectByMouse: true
        background: Rectangle {
            color: Theme.surface
            radius: 15
        }
    }
    RowLayout {
        Layout.fillWidth: true
        TypeSelector {
            id: types
            Layout.preferredWidth: 145
            model: ["Site", "Pasta", "Arquivo", "Aplicativo", "Ação"]
        }
        Field {
            id: name
            placeholderText: "Nome do marcador"
            maximumLength: 80
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Field {
            id: link
            visible: editor.kind !== "action"
            maximumLength: 2048
            placeholderText: ["https://…", "/caminho/da/pasta", "/caminho/do/arquivo", "ID do aplicativo · ex. kitty", ""][types.currentIndex]
        }
        TypeSelector {
            id: command
            visible: editor.kind === "action"
            Layout.fillWidth: true
            model: editor.commands.map(c => c[1])
        }
        ChoiceButton {
            chosen: enabled
            text: editor.editing ? "Salvar" : "Adicionar"
            enabled: !!name.text.trim() && (!!editor.editing || editor.items.length < 128) && Actions.validBookmark(editor.kind, editor.target)
            onClicked: editor.apply()
        }
        IconButton {
            visible: !!editor.editing
            glyph: "󰅖"
            hint: "Cancelar"
            onClicked: editor.edit(null)
        }
    }
    RoleLabel {
        Layout.fillWidth: true
        color: Theme.variant
        text: editor.items.length + " / 128   ·   Somente neste dispositivo"
    }
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 4
        model: editor.items
        ScrollBar.vertical: ScrollBar {}
        delegate: RowLayout {
            id: bookmark
            required property var modelData
            required property int index
            width: list.width - 12
            spacing: 3
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                RoleLabel {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    textFormat: Text.PlainText
                    text: bookmark.modelData.title
                }
                RoleLabel {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    textFormat: Text.PlainText
                    color: Theme.variant
                    text: bookmark.modelData.target
                }
            }
            IconButton {
                glyph: "󰁝"
                hint: "Subir"
                enabled: bookmark.index > 0
                onClicked: LauncherConfig.move("bookmarks", bookmark.index, -1)
            }
            IconButton {
                glyph: "󰁅"
                hint: "Descer"
                enabled: bookmark.index + 1 < list.count
                onClicked: LauncherConfig.move("bookmarks", bookmark.index, 1)
            }
            IconButton {
                glyph: "󰏫"
                hint: "Editar"
                onClicked: editor.edit(bookmark.modelData)
            }
            IconButton {
                glyph: "󰆴"
                hint: "Remover"
                onClicked: {
                    if (editor.editing === bookmark.modelData.id)
                        editor.edit(null);
                    LauncherConfig.save("bookmarks", editor.items.filter(b => b.id !== bookmark.modelData.id));
                }
            }
        }
    }
}
