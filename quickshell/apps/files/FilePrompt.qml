pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import M3Shapes

FocusScope {
    id: prompt
    required property var request
    readonly property var spec: request || ({})
    readonly property bool conflict: spec.state === "conflict"
    readonly property bool editing: !conflict && ["rename", "permissions", "mkdir", "touch"].includes(spec.kind)
    readonly property bool permanent: !conflict && ["delete", "purge"].includes(spec.kind)
    function cancel() {
        if (conflict)
            Files.answer("cancel");
        else
            Files.pending = null;
    }
    function confirm() {
        if (conflict || !spec.kind || spec.kind === "apps")
            return;
        if (editing && (!field.text.length || field.text.includes("/") || field.text === "." || field.text === "..")) {
            Files.info("Nome inválido");
            return;
        }
        Files.job(spec.kind, spec.paths, spec.dest, field.text, permanent, spec.stamps);
        Files.pending = null;
    }
    Component.onCompleted: {
        forceActiveFocus();
        if (editing) {
            field.forceActiveFocus();
            field.selectAll();
        }
    }
    Keys.onEscapePressed: cancel()
    Rectangle {
        anchors.fill: parent
        color: "#75000000"
        radius: Theme.desktopCorner
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }
    }
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(472, parent.width - 32)
        height: Math.min(parent.height - 24, stack.implicitHeight + 44)
        color: Theme.high
        radius: 30
        ColumnLayout {
            id: stack
            anchors.fill: parent
            anchors.margins: 22
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                MaterialShape {
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 44
                    shape: MaterialShape.Cookie9Sided
                    color: prompt.permanent ? Theme.errorContainer : Theme.primaryContainer
                    FileLabel {
                        anchors.centerIn: parent
                        text: prompt.conflict ? "!" : prompt.editing ? "󰏫" : prompt.spec.kind === "apps" ? "󰀻" : "󰆴"
                        font.family: Theme.mono
                        font.pixelSize: 21
                    }
                }
                FileLabel {
                    Layout.fillWidth: true
                    font.pixelSize: 21
                    font.weight: Font.Bold
                    text: prompt.conflict ? "Já existe um item com este nome" : prompt.spec.kind === "apps" ? "Abrir com" : Files.actions[prompt.spec.kind] || ""
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                }
            }
            FileLabel {
                visible: !prompt.editing || prompt.spec.kind === "permissions"
                Layout.fillWidth: true
                wrapMode: Text.WrapAnywhere
                maximumLineCount: 5
                color: Theme.variant
                text: prompt.conflict ? prompt.spec.target + "\nAo substituir, a versão anterior irá para a lixeira." : prompt.spec.kind === "apps" ? Files.name(prompt.spec.path) : prompt.spec.kind === "permissions" ? "Modo octal · dono, grupo, outros" : (prompt.spec.paths?.length === 1 ? prompt.spec.paths[0] : prompt.spec.paths?.length + " itens") + (prompt.permanent ? "\nEsta ação é permanente e não pode ser desfeita." : "")
            }
            AuraSearchField {
                id: field
                visible: prompt.editing
                Layout.fillWidth: true
                implicitHeight: 44
                text: prompt.spec.name || ""
                leftPadding: 13
                rightPadding: 13
                Accessible.name: "Nome"
                font.pixelSize: 15
                color: Theme.textColor
                background: Rectangle {
                    radius: 13
                    color: Theme.surface
                    border.width: 2
                    border.color: Theme.primary
                }
                onAccepted: prompt.confirm()
            }
            ListView {
                id: apps
                visible: prompt.spec.kind === "apps"
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(240, count * 42)
                Layout.minimumHeight: 0
                clip: true
                spacing: 2
                model: prompt.spec.items || []
                delegate: FileButton {
                    required property var modelData
                    width: apps.width
                    text: modelData.name
                    solid: true
                    onClicked: {
                        Files.send("open", {
                            app: modelData.id,
                            path: prompt.spec.path
                        });
                        Files.pending = null;
                    }
                }
            }
            SettingSwitch {
                id: every
                visible: prompt.conflict
                Layout.fillWidth: true
                text: "Aplicar aos demais conflitos"
            }
            RowLayout {
                Layout.fillWidth: true
                FileButton {
                    text: "Cancelar"
                    onClicked: prompt.cancel()
                }
                Item {
                    Layout.fillWidth: true
                }
                FileButton {
                    visible: prompt.conflict
                    text: "Pular"
                    onClicked: Files.answer("skip", every.checked)
                }
                FileButton {
                    visible: prompt.conflict
                    text: "Substituir"
                    danger: true
                    onClicked: Files.answer("replace", every.checked)
                }
                FileButton {
                    visible: prompt.spec.kind !== "apps"
                    text: prompt.conflict ? "Manter ambos" : prompt.permanent ? "Excluir" : prompt.editing ? "Confirmar" : "Mover"
                    selected: !prompt.permanent
                    danger: prompt.permanent
                    solid: true
                    onClicked: if (prompt.conflict)
                        Files.answer("keep", every.checked)
                    else
                        prompt.confirm()
                }
            }
        }
    }
}
