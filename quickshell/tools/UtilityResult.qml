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
    visible: !Notices.locked
    color: "transparent"
    anchors.right: true
    anchors.bottom: true
    margins.right: 12
    margins.bottom: 16
    implicitWidth: Math.min(390, (modelData?.width || 25) - 24)
    implicitHeight: body.implicitHeight + 24
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aura-utility-result"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    Timer {
        interval: 10000
        running: win.visible && !hover.hovered
        onTriggered: Utilities.page = ""
    }
    Rectangle {
        anchors.fill: parent
        color: Theme.high
        radius: Theme.desktopCorner
        HoverHandler {
            id: hover
        }
        ColumnLayout {
            id: body
            x: 12
            y: 12
            width: parent.width - 24
            RowLayout {
                Rectangle {
                    implicitWidth: 32
                    implicitHeight: 32
                    radius: 10
                    color: Utilities.colorSample?.hex || "transparent"
                }
                RoleLabel {
                    Layout.fillWidth: true
                    role: "title"
                    text: (Utilities.colorSample?.hex || "") + " · Copiado"
                }
                IconButton {
                    glyph: Utilities.prefs.favoriteColors.includes(Utilities.colorSample?.hex) ? "★" : "☆"
                    hint: "Favoritar cor"
                    onClicked: Utilities.remember("favoriteColors", Utilities.colorSample.hex)
                }
                IconButton {
                    glyph: "×"
                    hint: "Fechar"
                    onClicked: Utilities.page = ""
                }
            }
            RowLayout {
                Repeater {
                    model: ["hex", "rgb", "hsl"]
                    ChoiceButton {
                        required property string modelData
                        text: modelData.toUpperCase()
                        onClicked: Utilities.copyText(Utilities.colorSample[modelData])
                    }
                }
            }
        }
    }
}
