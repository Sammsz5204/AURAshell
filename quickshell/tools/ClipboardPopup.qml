pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    visible: Utilities.page === "clipboard" && !Notices.locked && modelData?.name === Utilities.output
    implicitWidth: Math.min(480, (modelData?.width || 25) - 24)
    implicitHeight: Math.min(485, (modelData?.height || 66) - 65)
    anchors.top: true
    anchors.right: true
    margins.top: 55
    margins.right: 12
    color: "transparent"
    WlrLayershell.namespace: "aura-clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    readonly property var hits: ClipboardHistory.rows.filter(r => r.label.toLowerCase().includes(search.text.toLowerCase()))
    onVisibleChanged: if (visible) {
        ClipboardHistory.refresh();
        Qt.callLater(() => search.forceActiveFocus());
    }
    function choose(i) {
        if (hits[i]) {
            ClipboardHistory.act("copy", hits[i].key);
            Utilities.page = "";
        }
    }
    Rectangle {
        anchors.fill: parent
        color: Theme.low
        radius: Theme.desktopCorner
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 15
            RowLayout {
                RoleLabel {
                    Layout.fillWidth: true
                    text: "Área de transferência"
                    role: "headline"
                }
                IconButton {
                    glyph: "×"
                    hint: "Fechar"
                    onClicked: Utilities.page = ""
                }
            }
            AuraSearchField {
                id: search
                Layout.fillWidth: true
                color: Theme.textColor
                placeholderTextColor: Theme.variant
                placeholderText: "Buscar texto ou imagem"
                Keys.onEscapePressed: Utilities.page = ""
                Keys.onDownPressed: list.currentIndex = Math.min(win.hits.length - 1, list.currentIndex + 1)
                Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
                Keys.onReturnPressed: win.choose(list.currentIndex)
            }
            RoleLabel {
                visible: !win.hits.length
                Layout.fillWidth: true
                text: ClipboardHistory.error || (Utilities.prefs.history ? "Nenhum item" : "Histórico desativado")
            }
            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 3
                model: win.hits
                onModelChanged: currentIndex = count ? 0 : -1
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    width: list.width
                    height: 56
                    radius: Theme.smallCorner
                    color: index === list.currentIndex ? Theme.secondaryContainer : Theme.surface
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 6
                        Image {
                            visible: !!row.modelData.thumb
                            source: Appearance.url(row.modelData.thumb)
                            Layout.preferredWidth: 64
                            Layout.fillHeight: true
                            asynchronous: true
                            fillMode: Image.PreserveAspectFit
                        }
                        AbstractButton {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            contentItem: RoleLabel {
                                text: row.modelData.label
                                elide: Text.ElideRight
                            }
                            onClicked: win.choose(row.index)
                        }
                        IconButton {
                            glyph: row.modelData.pinned ? "★" : "☆"
                            hint: "Fixar"
                            onClicked: ClipboardHistory.act("pin", row.modelData.key)
                        }
                        IconButton {
                            glyph: "×"
                            hint: "Excluir"
                            onClicked: ClipboardHistory.act("delete", row.modelData.key)
                        }
                    }
                }
            }
            RowLayout {
                SettingSwitch {
                    Layout.fillWidth: true
                    text: "Guardar histórico"
                    checked: Utilities.prefs.history
                    onClicked: DesktopPrefs.set("utilities", "history", checked)
                }
                ChoiceButton {
                    property bool confirm: false
                    text: confirm ? "Confirmar" : "Limpar"
                    enabled: ClipboardHistory.rows.length > 0
                    onClicked: {
                        if (confirm)
                            ClipboardHistory.act("clear", "");
                        confirm = !confirm;
                    }
                }
            }
        }
    }
}
