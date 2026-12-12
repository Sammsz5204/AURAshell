pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import M3Shapes

FloatingWindow {
    id: win
    title: "Aura Music"
    color: MusicPalette.base
    minimumSize: Qt.size(560, 510)
    implicitWidth: 1120
    implicitHeight: 755
    visible: Music.opened && !Notices.locked
    onClosed: Music.close()
    AppNavigation {
        id: navigation
        available: win.width
        breakpoint: 890
        expandedWidth: 185
        railWidth: 50
    }
    readonly property bool wide: !navigation.rail
    readonly property bool immersive: fullscreen && Music.page === "playing"
    readonly property bool shown: visible && !minimized
    onShownChanged: Music.displaying = shown
    Component.onCompleted: Music.displaying = shown
    Connections {
        target: Music
        function onRaiseWindow() {
            win.minimized = false;
            Qt.callLater(() => stage.Window.window?.requestActivate());
        }
        function onPageChanged() {
            win.fullscreen = false;
            if (Music.page !== "search") {
                search.text = "";
                stage.forceActiveFocus();
            }
        }
    }
    Shortcut {
        sequence: "Ctrl+F"
        onActivated: {
            Music.mini = false;
            Music.navigate("search");
            search.forceActiveFocus();
        }
    }
    Shortcut {
        sequence: "Ctrl+M"
        onActivated: Music.open("playing", !Music.mini)
    }
    Shortcut {
        sequence: "F11"
        enabled: !Music.mini
        onActivated: {
            Music.page = "playing";
            win.fullscreen = !win.fullscreen;
        }
    }
    Shortcut {
        sequence: "Ctrl+Right"
        onActivated: Music.transport("next")
    }
    Shortcut {
        sequence: "Ctrl+Left"
        onActivated: Music.transport("prev")
    }
    Shortcut {
        sequence: "Ctrl+Space"
        onActivated: Music.transport("toggle")
    }
    Shortcut {
        sequence: "Ctrl+W"
        onActivated: Music.close()
    }
    FocusScope {
        id: stage
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: {
            if (win.fullscreen)
                win.fullscreen = false;
            else if (Music.mini)
                Music.open("playing");
            else if (Music.drawer && Music.page === "playing")
                Music.drawer = "";
            else if (Music.group)
                Music.group = null;
            else
                Music.navigate("home");
        }
        Keys.onSpacePressed: Music.transport("toggle")
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: win.immersive ? 18 : 12
            spacing: 10
            RowLayout {
                visible: !win.immersive
                Layout.fillWidth: true
                Layout.preferredHeight: 49
                Layout.maximumHeight: 49
                spacing: 6
                Item {
                    Layout.preferredWidth: win.wide ? 196 : 49
                    Layout.maximumWidth: win.wide ? 196 : 49
                    Layout.fillHeight: true
                    MaterialShape {
                        anchors.left: parent.left
                        anchors.leftMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        width: 40
                        height: 40
                        color: MusicPalette.accent
                        shape: Music.play ? MaterialShape.Cookie9Sided : MaterialShape.SoftBurst
                        animationDuration: Music.transition
                        MusicLabel {
                            anchors.centerIn: parent
                            text: "󰝚"
                            color: MusicPalette.accentInk
                            font.family: Theme.mono
                            font.pixelSize: 21
                        }
                    }
                    MusicLabel {
                        visible: win.wide
                        anchors.left: parent.left
                        anchors.leftMargin: 54
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Aura Music"
                        font.pixelSize: 23
                        font.weight: Font.Bold
                    }
                    DragHandler {
                        target: null
                        onActiveChanged: if (active)
                            win.startSystemMove()
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 535
                    Layout.maximumWidth: 635
                    Layout.preferredHeight: 45
                    radius: 23
                    color: MusicPalette.raised
                    border.width: search.activeFocus ? 2 : 0
                    border.color: MusicPalette.accent
                    MusicLabel {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: Theme.mono
                        text: "󰍉"
                        font.pixelSize: 20
                        color: MusicPalette.sub
                    }
                    AuraSearchField {
                        id: search
                        function takeTitle() { if(Music.searchTitle){text=Music.searchTitle;Music.searchTitle=""} }
                        Component.onCompleted:takeTitle()
                        Connections {target: Music; function onSearchTitleChanged(){if(Music.searchTitle)Qt.callLater(search.takeTitle)}}
                        anchors.fill: parent
                        anchors.leftMargin: 44
                        anchors.rightMargin: 42
                        font.pixelSize: 15
                        color: MusicPalette.ink
                        placeholderTextColor: MusicPalette.sub
                        placeholderText: "Buscar músicas, artistas, álbuns e playlists"
                        Accessible.name: "Buscar músicas"
                        onTextEdited: {
                            if (Music.page !== "search" || Music.group)
                                Music.navigate("search");
                        }
                        onActiveFocusChanged: if (activeFocus && Music.page !== "search")
                            Music.navigate("search")
                        Keys.onDownPressed: Music.searchKey(1)
                        Keys.onUpPressed: Music.searchKey(-1)
                        onAccepted: Music.searchKey(0)
                    }
                    MusicButton {
                        anchors.right: parent.right
                        anchors.rightMargin: 3
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !!search.text
                        glyph: "×"
                        flat: true
                        hint: "Limpar busca"
                        onClicked: {
                            search.clear();
                            search.forceActiveFocus();
                        }
                    }
                }
                Item {
                    Layout.fillWidth: true
                    Layout.maximumWidth: win.width > 960 ? 65535 : 2
                    Layout.preferredWidth: 40
                    Layout.fillHeight: true
                    DragHandler {
                        target: null
                        onActiveChanged: if (active)
                            win.startSystemMove()
                    }
                }
                MusicButton {
                    glyph: "󰕮"
                    flat: true
                    hint: "Minirreprodutor"
                    onClicked: Music.open("", true)
                }
                MusicButton {
                    glyph: "×"
                    flat: true
                    hint: "Fechar"
                    onClicked: Music.close()
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 650
                Layout.minimumHeight: 0
                spacing: win.wide ? 16 : 8
                ColumnLayout {
                    visible: !win.immersive
                    Layout.preferredWidth: navigation.extent
                    Layout.maximumWidth: navigation.extent
                    Layout.minimumWidth: navigation.extent
                    Layout.alignment: Qt.AlignTop
                    Layout.fillHeight: true
                    spacing: 6
                    Repeater {
                        model: [["home", "󰋜", "Início"], ["library", "󰲸", "Biblioteca"], ["playlists", "󰐍", "Playlists"], ["favorite", "󰋑", "Favoritas"], ["playing", "󰓃", "Tocando"], ["search", "󰍉", "Buscar"]]
                        AbstractButton {
                            id: nav
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 48
                            hoverEnabled: true
                            readonly property bool chosen: Music.page === modelData[0]
                            Accessible.name: modelData[2]
                            Accessible.selected: chosen
                            background: SegmentFace {
                                outer: nav.chosen ? 24 : 14
                                color: Theme.stateLayer(nav.chosen ? MusicPalette.panel : MusicPalette.base, MusicPalette.ink, nav.hovered || nav.visualFocus, nav.down)
                                pressed: nav.down
                            }
                            contentItem: RowLayout {
                                spacing: 12
                                MusicLabel {
                                    Layout.leftMargin: win.wide ? 15 : 0
                                    Layout.alignment: Qt.AlignCenter
                                    text: nav.modelData[1]
                                    font.family: Theme.mono
                                    font.pixelSize: 21
                                    color: nav.chosen ? MusicPalette.accent : MusicPalette.sub
                                }
                                MusicLabel {
                                    visible: win.wide
                                    Layout.fillWidth: true
                                    text: nav.modelData[2]
                                    font.weight: nav.chosen ? Font.Bold : Font.Medium
                                    color: nav.chosen ? MusicPalette.accent : MusicPalette.ink
                                }
                            }
                            onClicked: {
                                stage.forceActiveFocus();
                                Music.navigate(modelData[0]);
                                if (Music.page === "search")
                                    search.forceActiveFocus();
                            }
                            ToolTip.visible: !win.wide && hovered
                            ToolTip.text: modelData[2]
                        }
                    }
                    Item {
                        Layout.fillHeight: true
                    }
                    MusicButton {
                        Layout.fillWidth: true
                        flat: true
                        chosen: Music.page === "settings"
                        text: win.wide ? "Configurações" : ""
                        hint: "Configurações"
                        glyph: "󰒓"
                        onClicked: Music.navigate("settings")
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: 700
                    Layout.minimumHeight: 0
                    spacing: 9
                    Rectangle {
                        visible: !Music.online || Music.indexing || !!Music.now.updating
                        Layout.fillWidth: true
                        implicitHeight: 39
                        radius: 14
                        color: MusicPalette.panel
                        MusicLabel {
                            anchors.left: parent.left
                            anchors.leftMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: !Music.online ? "MPD indisponível" : "Atualizando biblioteca…"
                        }
                        MusicButton {
                            visible: !Music.online
                            anchors.right: parent.right
                            text: "Reconectar"
                            onClicked: Music.retry()
                        }
                    }
                    Loader {
                        id: view
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumWidth: 0
                        Layout.minimumHeight: 0
                        focus: true
                        sourceComponent: Music.page === "playing" ? player : Music.page === "home" ? landing : Music.page === "settings" ? settings : browse
                        onLoaded: if (Music.motion)
                            fade.restart()
                        NumberAnimation {
                            id: fade
                            target: view
                            property: "opacity"
                            from: .45
                            to: 1
                            duration: Music.transition
                        }
                        Component {
                            id: player
                            MusicPlayer {
                                immersive: win.immersive
                                onExpand: win.fullscreen = !win.fullscreen
                            }
                        }
                        Component {
                            id: landing
                            MusicHome {}
                        }
                        Component {
                            id: settings
                            MusicSettings {}
                        }
                        Component {
                            id: browse
                            MusicBrowser {
                                searchText: Music.page === "search" ? search.text : ""
                            }
                        }
                    }
                }
            }
            Loader {
                Layout.fillWidth: true
                Layout.preferredHeight: 82
                Layout.maximumHeight: 82
                visible: active
                active: !Music.mini && Music.page !== "playing" && !!Music.uri
                sourceComponent: MusicMini {}
            }
        }
        MusicPlaylistDialog {}
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Music.page !== "playing" && Music.uri ? 105 : 16
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(stage.width - 30, feedback.implicitWidth + 34)
            height: 40
            radius: 20
            color: MusicPalette.ink
            visible: !!Music.message
            MusicLabel {
                id: feedback
                anchors.centerIn: parent
                width: parent.width - 24
                text: Music.message
                color: MusicPalette.base
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
