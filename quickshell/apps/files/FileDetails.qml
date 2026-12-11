pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Flickable {
    id: details
    required property var pane
    property var item: pane.chosen
    property bool full: false
    clip: true
    contentHeight: stack.implicitHeight + 8
    contentWidth: width
    ColumnLayout {
        id: stack
        width: details.width - 8
        spacing: 11
        FileLabel {
            Layout.fillWidth: true
            text: "Detalhes"
            font.pixelSize: 19
            font.weight: Font.Bold
        }
        FileIcon {
            visible: !!details.item && !details.full
            item: details.item
            Layout.fillWidth: true
            Layout.preferredHeight: 130
        }
        FileLabel {
            Layout.fillWidth: true
            text: details.item?.name || "Selecione um arquivo"
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 4
            font.weight: Font.Bold
        }
        Repeater {
            model: details.item ? [["Tipo", details.item.mime], ["Tamanho", details.item.dir ? "—" : Files.bytes(details.item.size)], ["Modificado", details.item.date], ["Local", details.item.path], ["Origem", details.item.origin], ["Excluído", details.item.deleted], ["Link", details.item.target], ["Proprietário", details.item.owner], ["Permissões", details.item.mode + "  " + details.item.octal]] : []
            ColumnLayout {
                required property var modelData
                visible: !!modelData[1]
                Layout.fillWidth: true
                spacing: 3
                FileLabel {
                    Layout.fillWidth: true
                    text: modelData[0]
                    color: Theme.primary
                    font.pixelSize: 12
                }
                FileLabel {
                    Layout.fillWidth: true
                    text: modelData[1] || ""
                    wrapMode: Text.WrapAnywhere
                    maximumLineCount: 5
                    font.pixelSize: 13
                }
            }
        }
        FileButton {
            visible: !!details.item?.owned && !details.pane.trash
            text: "Editar permissões"
            solid: true
            onClicked: {
                const f = details.item;
                Files.dismiss();
                Files.pending = {
                    kind: "permissions",
                        stamps: Files.revisions([f.path]),
                    name: f.octal,
                    paths: [f.path],
                    dest: ""
                };
            }
        }
    }
    ScrollBar.vertical: ScrollBar {}
}
