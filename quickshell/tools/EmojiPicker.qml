pragma ComponentBehavior: Bound
import qs.core
import qs.design
import qs.shell.launcher
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    anchors {
        top: true
        bottom: true
        right: true
    }

    WlrLayershell.namespace: "qs-emoji"
    implicitWidth: 360
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.requestedVisible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // ---------------- mostrar/esconder (mesmo padrao dos outros popups) --
    readonly property bool requestedVisible: EmojiPickerState.requestedVisible
    property bool closing: false
    visible: requestedVisible || closing

    onRequestedVisibleChanged: {
        if (requestedVisible) {
            prepareEmojiFont();
            closing = false;
            searchInput.text = "";
            keyboardSelection = false;
            grid.currentIndex = 0;
            Qt.callLater(() => searchInput.forceActiveFocus());
        } else {
            closing = true;
        }
    }

    // ---------------- dados ----------------
    readonly property var allEmoji: EmojiPickerState.catalog
    readonly property var filteredEmoji: {
        const q = EmojiPickerState.fold(searchInput.text)
        if (!q) return allEmoji
        const words = q.split(/\s+/)
        const found = allEmoji.filter(entry => entry.e === q || words.every(w => entry.search.includes(w)))
        const exact = found.findIndex(entry => EmojiPickerState.fold(entry.n) === q)
        if (exact > 0) found.unshift(found.splice(exact, 1)[0])
        return found
    }
    property bool keyboardSelection: false
    property bool fontChecked: false
    property string emojiFamily: ""
    function prepareEmojiFont() {
        if (fontChecked) return
        fontChecked = true
        const families = Qt.fontFamilies()
        emojiFamily = ["Noto Color Emoji", "Twemoji Mozilla", "Apple Color Emoji"].find(name => families.includes(name)) || ""
        if (!emojiFamily) checkBrowserFont.running = true
    }
    // Firefox on Arch ships this font privately. Use it when system fontconfig
    // has no color emoji family. It is loaded only after the picker is opened.
    Process {
        id: checkBrowserFont
        command: ["test", "-r", "/usr/lib/firefox/fonts/TwemojiMozilla.ttf"]
        onExited: code => {
            if (code === 0) browserEmoji.source = "file:///usr/lib/firefox/fonts/TwemojiMozilla.ttf"
        }
    }
    FontLoader {
        id: browserEmoji
        onStatusChanged: if (status === FontLoader.Ready) root.emojiFamily = name
    }

    // ---------------- pill/painel ----------------
    Item {
        id: slideWrap
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.min(340, parent.width)

        property real hiddenOffset: width + 20
        x: parent.width - width + (root.requestedVisible ? 0 : hiddenOffset)
        opacity: root.requestedVisible ? 1 : 0

        // x e' "spatial" (posicao) -> mola de verdade. opacity e'
        // "effects" -> duration+easing, sem mola (ver Motion.qml).
        Behavior on x {
            enabled: !Motion.reduced
            SpringAnimation {
                spring: Motion.spatialDefault.spring
                damping: Motion.spatialDefault.damping
                mass: Motion.spatialDefault.mass
            }
        }
        Behavior on opacity {
            NumberAnimation { duration: Motion.effectsDefault; easing.type: Motion.effectsEasing }
        }

        onOpacityChanged: if (opacity === 0 && root.closing) root.closing = false

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 10
            anchors.bottomMargin: 10
            anchors.rightMargin: 10
            color: Theme.low
            radius: 19
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                // ---------------- busca (mesmo estilo do LauncherPopup) ----
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 64
                    color: Theme.inverse
                    border.color: searchInput.activeFocus ? Theme.primary : "transparent"
                    bottomLeftRadius: Theme.joined
                    border.width: searchInput.activeFocus ? 2 : 0
                    radius: Theme.corner

                    Behavior on color { ColorAnimation { duration: Motion.effectsDefault } }
                    Behavior on border.color { ColorAnimation { duration: Motion.effectsDefault } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        spacing: 12

                        Text {
                            text: "󰞅"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 18
                            color: Theme.primaryContainer
                            Behavior on color { ColorAnimation { duration: Motion.effectsDefault } }
                        }

                        AuraSearchField {
                            id: searchInput
                            Layout.fillWidth: true
                            placeholderText: "Buscar emoji"
                            Keys.onEscapePressed: EmojiPickerState.close()
                            Keys.onPressed: event => {
                                const cols = searchInput.text.length ? 3 : 5
                                let step = 0
                                if (event.key === Qt.Key_Down) step = cols
                                else if (event.key === Qt.Key_Up) step = -cols
                                else if (root.keyboardSelection && event.key === Qt.Key_Right) step = 1
                                else if (root.keyboardSelection && event.key === Qt.Key_Left) step = -1
                                else return
                                grid.currentIndex = Math.max(0,Math.min(grid.count-1,grid.currentIndex+step))
                                grid.positionViewAtIndex(grid.currentIndex, GridView.Contain)
                                root.keyboardSelection = true
                                event.accepted = true
                            }
                            onTextChanged: {root.keyboardSelection=false; grid.currentIndex=0;grid.positionViewAtBeginning()}
                            onAccepted: {
                                if (root.filteredEmoji.length > 0)
                                    EmojiPickerState.copy(root.filteredEmoji[Math.max(0,grid.currentIndex)]);
                            }
                        }

                        Text {
                            visible: searchInput.text.length > 0
                            text: "󰅖"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 16
                            color: Theme.inverseInk

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    searchInput.text = "";
                                    searchInput.forceActiveFocus();
                                }
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: EmojiPickerState.copied ? "Copiado  " + EmojiPickerState.copied : searchInput.text ? root.filteredEmoji.length + (root.filteredEmoji.length === 1 ? " resultado" : " resultados") : "Emojis"
                    font.family: Theme.sans; font.pixelSize: 15; font.bold: true
                    color: EmojiPickerState.copied ? Theme.primary : Theme.textColor
                }
                ColumnLayout {
                    visible: !searchInput.text && EmojiPickerState.recent.length > 0
                    Layout.fillWidth: true
                    Text { text: "Recentes"; color: Theme.variant; font.family: Theme.sans; font.pixelSize: 12 }
                    ListView {
                        Layout.fillWidth: true; Layout.preferredHeight: 42
                        orientation: ListView.Horizontal; clip: true; spacing: 3
                        model: root.visible ? EmojiPickerState.recent : []
                        delegate: AbstractButton {
                            id: recentButton
                            required property string modelData
                            width: 41; height: 40; Accessible.name: modelData
                            background: Rectangle { radius: 12; color: recentButton.down ? Theme.primaryContainer : Theme.surface }
                            contentItem: Text { text: recentButton.modelData; font.family: root.emojiFamily || Theme.sans; font.pixelSize: 23; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                            onClicked: EmojiPickerState.copy({ e: modelData })
                        }
                    }
                }
                Text {
                    visible: !root.filteredEmoji.length
                    text: root.allEmoji.length ? "Nenhum emoji encontrado" : EmojiPickerState.loadFailed ? "Não foi possível abrir o catálogo de emojis" : "Carregando emojis…"
                    color: Theme.variant; font.family: Theme.sans
                }
                GridView {
                    id: grid
                    visible: root.allEmoji.length > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    cellWidth: width / (searchInput.text.length ? 3 : 5)
                    cellHeight: searchInput.text.length ? 66 : cellWidth
                    model: root.visible ? root.filteredEmoji : []

                    delegate: Item {
                        id: emojiItem
                        required property var modelData
                        required property int index
                        Accessible.name: modelData.n
                        Accessible.role: Accessible.Button
                        Accessible.onPressAction: EmojiPickerState.copy(modelData)
                        width: grid.cellWidth
                        height: grid.cellHeight

                        Rectangle {
                            id: cell
                            anchors.fill: parent
                            anchors.margins: 3
                            radius: 14
                            color: cellArea.pressed
                                ? Theme.primary
                                : (root.keyboardSelection && emojiItem.index===grid.currentIndex ? Theme.primaryContainer : cellArea.containsMouse ? Theme.surface : "transparent")

                            Behavior on color { ColorAnimation { duration: Motion.effectsFast } }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.verticalCenterOffset: searchInput.text ? -7 : 0
                                text: emojiItem.modelData.e
                                font.family: root.emojiFamily || Theme.sans
                                color: Theme.textColor
                                font.pixelSize: 24
                                scale: cellArea.containsMouse ? 1.15 : 1.0
                                Behavior on scale {
                                    enabled: root.requestedVisible && !Motion.reduced
                                    SpringAnimation {
                                        spring: Motion.spatialFast.spring
                                        damping: Motion.spatialFast.damping
                                        mass: Motion.spatialFast.mass
                                    }
                                }
                            }

                            GlyphLabel {
                                scope: "emoji"
                                height: 16
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: 2
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                visible: !!searchInput.text
                                text: emojiItem.modelData.n
                                font.family: Theme.sans
                                font.pixelSize: 10
                                color: Theme.variant
                            }
                            MouseArea {
                                id: cellArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                SurfaceHint { owner: cellArea; showing: cellArea.containsMouse; label: emojiItem.modelData.n }
                                onClicked: EmojiPickerState.copy(emojiItem.modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
