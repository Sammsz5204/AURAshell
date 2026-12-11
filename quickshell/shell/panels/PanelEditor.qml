pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Popup {
    id: picker
    required property Item anchorButton
    parent: Overlay.overlay
    popupType: Popup.Item
    x: parent ? Math.max(6, Math.min(parent.width - width - 6, anchorButton.mapToItem(parent, anchorButton.width, 0).x - width)) : 0
    y: parent ? Math.min(parent.height - height - 6, anchorButton.mapToItem(parent, 0, anchorButton.height).y + 5) : 0
    width: parent ? Math.min(268, parent.width - 12) : 0
    height: parent ? Math.min(parent.height - 56, contents.implicitHeight + 20) : 0
    padding: 10
    modal: true
    dim: false
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    property bool confirmingReset: false
    onClosed: confirmingReset = false
    background: Rectangle {
        radius: 19
        color: Theme.high
        border.color: Theme.outline
        border.width: 1
    }
    contentItem: ColumnLayout {
        id: contents
        spacing: 5
        RoleLabel {
            Layout.fillWidth: true
            Layout.leftMargin: 5
            text: "Adicionar botão"
            scope: "heading"; role: "title"
            color: Theme.textColor
        }
        ListView {
            id: available
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: Math.min(215, Math.max(35, count * 37))
            model: SystemPanelState.availableToAdd
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            delegate: ChoiceButton {
                required property var modelData
                width: available.width - 6
                height: 35
                text: modelData.label
                glyph: modelData.icon
                Accessible.name: "Adicionar " + modelData.label
                onClicked: {
                    SystemPanelState.show(modelData.id);
                    picker.close();
                }
            }
            RoleLabel {
                anchors.centerIn: parent
                visible: available.count === 0
                text: "Todos os botões estão no painel"
                color: Theme.variant
            }
        }
        RowLayout {
            Layout.fillWidth: true
            RoleLabel {
                Layout.fillWidth: true
                text: "Colunas · " + SystemPanelState.gridColumns
                color: Theme.variant
            }
            IconButton {
                glyph: "−"; hint: "Menos colunas"
                enabled: SystemPanelState.gridColumns > 2
                onClicked: --SystemPanelState.gridColumns
            }
            IconButton {
                glyph: "+"; hint: "Mais colunas"
                enabled: SystemPanelState.gridColumns < 6
                onClicked: ++SystemPanelState.gridColumns
            }
        }
        ChoiceButton {
            Layout.fillWidth: true
            text: picker.confirmingReset ? "Confirmar restauração?" : "Restaurar padrão"
            onClicked: {
                if (picker.confirmingReset) {
                    SystemPanelState.resetToDefaults();
                    picker.close();
                } else picker.confirmingReset = true;
            }
        }
    }
}
