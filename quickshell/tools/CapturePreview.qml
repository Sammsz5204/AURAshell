import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    readonly property int position: Utilities.prefs.previewPosition
    anchors {
        left: win.position % 2 === 1
        right: win.position % 2 === 0
        top: win.position < 2
        bottom: win.position >= 2
    }
    margins {
        left: 12
        right: 12
        top: 54
        bottom: 16
    }
    implicitWidth: Math.min(365, (modelData?.width || 25) - 24)
    implicitHeight: card.implicitHeight
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aura-capture-preview"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    visible: !Notices.locked && !Utilities.editing && Utilities.output === modelData?.name && (!!Utilities.shot || !!Utilities.message)
    Timer {
        interval: Math.max(1, Utilities.prefs.previewSeconds) * 1000
        running: win.visible && !hover.hovered && !Utilities.busy
        onTriggered: Utilities.dismiss()
    }
    Rectangle {
        id: card
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity {
            NumberAnimation {
                duration: Motion.allowed("notifications") ? Motion.effectsFast : 0
            }
        }
        width: parent.width
        implicitHeight: body.implicitHeight + 20
        radius: Theme.desktopCorner
        color: Theme.high
        HoverHandler {
            id: hover
        }
        ColumnLayout {
            id: body
            x: 12
            y: 10
            width: parent.width - 24
            spacing: 6
            Image {
                visible: !!Utilities.shot
                Layout.fillWidth: true
                Layout.preferredHeight: 112
                source: Appearance.url(Utilities.shot?.path || "")
                sourceSize: Qt.size(540, 210)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
            RowLayout {
                RoleLabel {
                    Layout.fillWidth: true
                    scope: "notifications"
                    role: "title"
                    text: Utilities.message
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                }
                IconButton {
                    glyph: "×"
                    hint: "Fechar"
                    onClicked: Utilities.dismiss()
                }
            }
            RowLayout {
                visible: !!Utilities.shot
                ChoiceButton {
                    text: "Copiar"
                    onClicked: Utilities.again()
                }
                ChoiceButton {
                    text: "Salvar"
                    onClicked: Utilities.save()
                }
                ChoiceButton {
                    text: "Editar"
                    chosen: true
                    onClicked: Utilities.editing = true
                }
                IconButton {
                    visible: !!Utilities.shot?.saved
                    glyph: "󰉋"
                    hint: "Abrir pasta"
                    onClicked: Utilities.openFolder()
                }
            }
        }
    }
}
