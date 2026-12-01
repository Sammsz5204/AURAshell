pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import M3Shapes

PanelFrame {
    id: panel
    alignRight: true
    panelWidth: 448
    panelHeight: 400
    property bool animateLayout: false
    Behavior on panelHeight {
        enabled: panel.animateLayout && panel.requestedVisible
        NumberAnimation {
            duration: Motion.effectsDefault
            easing.type: Motion.effectsEasing
        }
    }
    WlrLayershell.namespace: "qs-control-center"
    onRequestedVisibleChanged: {
        animateLayout = false
        if (!requestedVisible) SystemPanelState.editMode = false
    }
    content: FocusScope {
        id: page
        focus: true
        Component.onCompleted: forceActiveFocus()
        property var pending: null
        property string section: "Atalhos"
        property bool showNetwork: false
        property string message: ""
        readonly property var modules: SystemPanelState.visibleModules.filter(m => m.group === section)

        Connections {
            target: panel
            function onRequestedVisibleChanged() {
                if (panel.requestedVisible) {
                    page.pending = null
                    page.section = "Atalhos"
                    page.showNetwork = false
                    page.message = ""
                    scroll.contentY = 0
                }
            }
        }
        function activate(m) {
            if (m.id === "settings") {
                ShellShortcuts.toggle("settings")
                return
            }
            if (m.confirm && pending !== m) {
                pending = m;
                return;
            }
            pending = null;
            if (m.id === "wall_random") {
                wallpaper.running = true;
                return;
            }
            panel.requestedVisible = false;
            if (m.id === "reload_qs")
                Qt.callLater(() => Quickshell.reload(false));
            else if (m.cmd)
                Quickshell.execDetached(m.cmd);
        }
        Binding {
            target: panel
            property: "panelHeight"
            value: SystemPanelState.editMode ? 515 : Math.ceil(stack.implicitHeight + header.implicitHeight + 2 * Theme.gutter + Theme.gap)
        }
        PanelStatus {
            id: status
            watching: panel.requestedVisible
        }
        Process {
            id: wallpaper
            command: ["python3", Quickshell.shellPath("random_wallpaper.py"), panel.screen.name]
            stdout: StdioCollector {
                onStreamFinished: page.message = text.trim()
            }
            onExited: code => {
                if (!code)
                    panel.requestedVisible = false;
            }
        }
        SystemClock {
            id: clock
            precision: SystemClock.Minutes
        }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.gutter
            spacing: Theme.gap
            DialHeader {
                id: header
                Layout.fillWidth: true
                now: clock.date
                uptime: status.uptime
                editing: SystemPanelState.editMode
                onCloseClicked: panel.requestedVisible = false
                onEditClicked: {
                    panel.animateLayout = true
                    page.pending = null
                    SystemPanelState.toggleEditMode()
                }
            }
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: active
                active: SystemPanelState.editMode
                sourceComponent: Component {
                    PanelEditor {}
                }
            }
            Flickable {
                id: scroll
                visible: !SystemPanelState.editMode
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: stack.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                ColumnLayout {
                    id: stack
                    width: scroll.width
                    spacing: Theme.gap
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.seam
                        visible: !SystemPanelState.isHidden("network") || !SystemPanelState.isHidden("notifications")
                        ControlTile {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 158 * SystemPanelState.widthUnitsFor("network")
                            visible: !SystemPanelState.isHidden("network")
                            expanded: page.showNetwork
                            text: page.showNetwork ? "Rede  ▴" : "Rede  ▾"
                            detail: status.device || (status.routeKnown ? "Sem rota padrão" : "Consultando…")
                            symbol: "󰛳"
                            tone: status.device ? Theme.secondaryContainer : Theme.surface
                            ink: Theme.secondary
                            onClicked: { panel.animateLayout = true; page.showNetwork = !page.showNetwork }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 197 * SystemPanelState.widthUnitsFor("notifications")
                            implicitHeight: 83
                            radius: Theme.corner
                            visible: !SystemPanelState.isHidden("notifications")
                            color: "transparent"
                            Behavior on color {
                                ColorAnimation {
                                    duration: Motion.effectsFast
                                }
                            }
                            ControlTile {
                                anchors.fill: parent
                                anchors.rightMargin: 43
                                split: true
                                enabled: status.notices !== null
                                tone: status.notices?.dnd ? Theme.primaryContainer : Theme.surface
                                text: "Notificações"
                                detail: status.notices === null ? "Indisponível" : status.notices.dnd ? "Não perturbe" : status.notices.count ? status.notices.count + " pendentes" : "Nenhuma pendente"
                                symbol: "󰂚"
                                onClicked: page.activate(SystemPanelModules.byId("notifications"))
                            }
                            ChoiceButton {
                                id: dndButton
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: 40
                                first: false
                                chosen: status.notices?.dnd ?? false
                                enabled: status.notices !== null
                                glyph: "󰂛"
                                Accessible.name: "Não perturbe"
                                SurfaceHint { owner: dndButton; showing: dndButton.hovered; label: "Não perturbe" }
                                onClicked: status.toggleDnd()
                            }
                        }
                    }
                    RowLayout {
                        visible: page.showNetwork && !SystemPanelState.isHidden("network")
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: status.gateway ? "Roteador · " + status.gateway : "Sem roteador padrão"
                            color: Theme.variant
                            font.family: Theme.sans
                            font.pixelSize: Theme.caption
                        }
                        ControlTile {
                            compact: true
                            Layout.preferredWidth: 126
                            text: "Editar conexões"
                            symbol: "󰏫"
                            onClicked: page.activate(SystemPanelModules.byId("network"))
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.seam
                        ControlTile {
                            Layout.preferredWidth: 74
                            Layout.fillHeight: true
                            compact: true
                            symbol: Audio.icon
                            text: Audio.muted ? "Ativar" : "Silenciar"
                            enabled: Audio.available
                            ink: Theme.primaryText
                            tone: Audio.muted ? Theme.errorContainer : Theme.primaryContainer
                            onClicked: Audio.toggleMute()
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 72
                            radius: Theme.corner
                            topLeftRadius: Theme.joined
                            bottomLeftRadius: Theme.joined
                            color: Theme.surface
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 15
                                anchors.topMargin: 6
                                anchors.bottomMargin: 6
                                spacing: 1
                                RowLayout {
                                    Text {
                                        Layout.fillWidth: true
                                        text: Audio.available ? Audio.sink.description : "Sem saída de áudio"
                                        elide: Text.ElideRight
                                        color: Theme.textColor
                                        font.family: Theme.sans
                                        font.pixelSize: 12
                                    }
                                    Text {
                                        text: Audio.available ? Audio.percent + "%" : "—"
                                        color: Theme.primary
                                        font.family: Theme.mono
                                        font.pixelSize: 12
                                    }
                                }
                                MasterVolume {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 39
                                }
                            }
                        }
                    }
                    Loader {
                        id: media
                        Layout.fillWidth: true
                        visible: !!item?.available
                        asynchronous: true
                        Component.onCompleted: setSource("MediaDeck.qml", {
                            watching: Qt.binding(() => panel.requestedVisible && !SystemPanelState.editMode)
                        })
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        spacing: 2
                        Repeater {
                            model: ["Atalhos", "Aparência", "Sistema", "Sessão"]
                            delegate: AbstractButton {
                                id: tab
                                required property int index
                                required property string modelData
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: 30
                                readonly property bool chosen: page.section === modelData
                                hoverEnabled: true
                                Accessible.name: modelData
                                Accessible.selected: chosen
                                background: SegmentFace {
                                    first: tab.index === 0
                                    last: tab.index === 3
                                    selected: tab.chosen
                                    pressed: tab.down
                                    color: tab.chosen ? Theme.primary : tab.hovered || tab.visualFocus ? Theme.high : Theme.surface
                                }
                                contentItem: Text {
                                    text: tab.modelData
                                    color: tab.chosen ? Theme.primaryInk : Theme.variant
                                    font.family: Theme.sans
                                    font.pixelSize: Theme.caption
                                    font.weight: Font.DemiBold
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                onClicked: {
                                    panel.animateLayout = true;
                                    page.section = modelData;
                                    page.pending = null;
                                    page.message = "";
                                }
                            }
                        }
                    }
                    GridLayout {
                        visible: page.pending === null
                        Layout.fillWidth: true
                        columns: SystemPanelState.gridColumns
                        columnSpacing: 4
                        rowSpacing: 4
                        Repeater {
                            model: page.modules
                            delegate: ControlTile {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                Layout.columnSpan: SystemPanelState.widthUnitsFor(modelData.id)
                                text: modelData.label
                                symbol: modelData.icon
                                compact: true
                                ink: modelData.confirm ? Theme.error : page.section === "Aparência" ? Theme.tertiary : Theme.primary
                                onClicked: page.activate(modelData)
                            }
                        }
                    }
                    Text {
                        visible: !page.pending && (!page.modules.length || page.message !== "")
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: page.message || "Nenhum atalho nesta seção"
                        color: Theme.variant
                        font.family: Theme.sans
                        font.pixelSize: Theme.body
                    }
                    RowLayout {
                        visible: page.pending !== null
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: (page.pending?.label || "") + "?"
                            color: Theme.error
                            font.family: Theme.sans
                            font.weight: Font.DemiBold
                            font.pixelSize: 17
                        }
                        ControlTile {
                            Layout.preferredWidth: 84
                            compact: true
                            symbol: "󰅖"
                            text: "Cancelar"
                            onClicked: page.pending = null
                        }
                        ControlTile {
                            Layout.preferredWidth: 90
                            compact: true
                            symbol: page.pending?.icon ?? ""
                            text: "Confirmar"
                            tone: Theme.errorContainer
                            ink: Theme.error
                            onClicked: if (page.pending)
                                page.activate(page.pending)
                        }
                    }
                }
            }
        }
    }
}
