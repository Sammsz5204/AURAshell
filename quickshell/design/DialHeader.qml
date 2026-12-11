import qs.core
import qs.shell.panels
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: header
    required property date now
    required property string uptime
    required property bool editing
    signal editClicked
    signal settingsClicked
    signal closeClicked
    spacing: 7
    Rectangle {
        implicitWidth: boot.implicitWidth + 18
        implicitHeight: 31
        radius: 16
        color: Theme.surface
        Text {
            id: boot
            anchors.centerIn: parent
            text: "◷  " + header.uptime
            font.family: Theme.sans
            font.pixelSize: 12
            color: Theme.variant
        }
        HoverHandler {
            id: hover
        }
        SurfaceHint {
            owner: parent
            showing: hover.hovered
            label: "Tempo ligado · " + header.uptime
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        RoleLabel {
            Layout.fillWidth: true
            scope: "heading"
            role: "title"
            text: Qt.formatTime(header.now, "HH:mm")
            font.pixelSize: 18
            color: Theme.textColor
        }
        RoleLabel {
            Layout.fillWidth: true
            scope: "heading"
            role: "label"
            text: header.now.toLocaleDateString(Qt.locale("pt_BR"), "ddd, d MMM")
            color: Theme.variant
            font.pixelSize: 11
        }
    }
    Rectangle {
        implicitWidth: actions.implicitWidth + 6
        implicitHeight: 32
        radius: 16
        color: Theme.surface
        Row {
            id: actions
            anchors.centerIn: parent
            IconButton {
                glyph: header.editing ? "󰄬" : "󰏫"
                hint: header.editing ? "Concluir" : "Personalizar"
                active: header.editing
                onClicked: header.editClicked()
            }
            IconButton {
                id: addOrSettings
                glyph: header.editing ? "+" : "󰒓"
                hint: header.editing ? "Adicionar botão" : "AURA Settings"
                onClicked: {
                    if (header.editing) picker.open();
                    else header.settingsClicked();
                }
                PanelEditor { id: picker; anchorButton: addOrSettings }
                Connections {
                    target: header
                    function onEditingChanged() { if (!header.editing) picker.close() }
                }
            }
            IconButton {
                glyph: "×"
                hint: "Fechar"
                onClicked: header.closeClicked()
            }
        }
    }
}
