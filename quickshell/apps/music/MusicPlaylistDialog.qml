pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Popup {
    id: dialog
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(374, (parent?.width || 440) - 30)
    padding: 19
    modal: true
    focus: true
    property string action: ""
    property var targetList: null
    property var paths: []
    function save() {
        if (action !== "delete" && !name.text.trim())
            return;
        Music.send(action, {
            id: targetList?.key,
            name: name.text.trim(),
            uris: paths
        });
        close();
    }
    Connections {
        target: Music
        function onEditList(mode, list, uris) {
            dialog.action = mode;
            dialog.targetList = list;
            dialog.paths = uris;
            name.text = list?.title || "";
            dialog.open();
            if (mode !== "insert" && mode !== "delete") {
                name.forceActiveFocus();
                name.selectAll();
            }
        }
    }
    background: Rectangle {
        color: MusicPalette.raised
        radius: 27
    }
    contentItem: ColumnLayout {
        spacing: 12
        MusicLabel {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: 21
            font.weight: Font.Bold
            text: dialog.action === "delete" ? 'Excluir “' + (dialog.targetList?.title || "") + '”?' : dialog.action === "insert" ? "Adicionar à playlist" : dialog.action === "create" ? "Criar playlist" : "Renomear playlist"
        }
        AuraSearchField {
            id: name
            visible: dialog.action === "create" || dialog.action === "rename"
            Layout.fillWidth: true
            implicitHeight: 46
            color: MusicPalette.ink
            placeholderTextColor: MusicPalette.sub
            font.pixelSize: 16
            leftPadding: 12
            maximumLength: 90
            placeholderText: "Nome da playlist"
            Accessible.name: placeholderText
            background: Rectangle {
                color: MusicPalette.floor
                radius: 13
            }
            onAccepted: dialog.save()
        }
        ListView {
            visible: dialog.action === "insert" && count > 0
            Layout.fillWidth: true
            implicitHeight: Math.min(250, count * 44)
            clip: true
            spacing: 4
            model: Music.lists
            delegate: MusicButton {
                required property var modelData
                width: ListView.view.width
                text: modelData.title
                fill: MusicPalette.floor
                onClicked: {
                    Music.send("insert", {
                        id: modelData.key,
                        uris: dialog.paths
                    });
                    dialog.close();
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            MusicButton {
                text: "Cancelar"
                flat: true
                onClicked: dialog.close()
            }
            Item {
                Layout.fillWidth: true
            }
            MusicButton {
                chosen: true
                enabled: dialog.action === "delete" || dialog.action === "insert" || !!name.text.trim()
                text: dialog.action === "insert" ? "+ Nova playlist" : dialog.action === "delete" ? "Excluir" : "Salvar"
                onClicked: if (dialog.action === "insert") {
                    dialog.action = "create";
                    name.forceActiveFocus();
                } else
                    dialog.save()
            }
        }
    }
}
