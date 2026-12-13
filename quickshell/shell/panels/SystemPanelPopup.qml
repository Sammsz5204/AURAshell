pragma ComponentBehavior: Bound
import qs.core
import qs.shell.settings
import qs.design
import "../../core/Geometry.js" as G
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Io

PanelFrame {
    surfaceKey: inSettings ? "settings" : "center"
    property bool inSettings: false
    property string leaving: ""
    property int desktopPage: 0
    property int controlsHeight: 400
    readonly property bool studio: [1,3,9,13,14,16].includes(desktopPage)
    signal goTo(int index)
    function changePage(index) {
        const before = showingSurface && inSettings ? snapshot() : null
        desktopPage = index
        if (before && (before.rect.w !== location.body.w || before.rect.h !== location.body.h))
            transformFrom(before)
    }
    function navigate(settings, index = -1) {
        if (!settings && profile.popups.center.style === "off") return
        const before = showingSurface && (settings !== inSettings || index >= 0) ? snapshot() : null
        animateLayout = false
        if (settings) SystemPanelState.editMode = false
        if (index >= 0) desktopPage = index
        leaving = before ? before.key : ""
        inSettings = settings
        requestedVisible = true
        if (index >= 0) goTo(index)
        if (before) {
            transformFrom(before)
        }
        leaving = ""
    }
    id: panel
    alignRight: true
    readonly property bool inlineNotices: requestedVisible && !inSettings && !SystemPanelState.isHidden("notifications") && !Notices.locked
    onInlineNoticesChanged: {
        if(inlineNotices)Notices.controlsScreen=screen
        else if(Notices.controlsScreen===screen)Notices.controlsScreen=null
    }
    Component.onDestruction:if(Notices.controlsScreen===screen)Notices.controlsScreen=null
    property bool resizing:false
    property int dragWidth:0
    property int dragHeight:0
    panelWidth: inSettings ? (studio ? 1180 : 1000) : resizing ? dragWidth : (SystemPanelState.panelWidth || 420)
    panelHeight: inSettings ? (studio ? 790 : sw < 700 ? 680 : desktopPage>=6 ? 690 : desktopPage>=4 ? 475 : 530) : controlsHeight
    property bool animateLayout: false
    Behavior on controlsHeight {
        enabled: !panel.resizing && !SystemPanelState.panelHeight && panel.animateLayout && panel.requestedVisible && Motion.allowed("panels")
        NumberAnimation {
            duration: Motion.effectsDefault
            easing.type: Motion.effectsEasing
        }
    }
    layerName: "qs-control-center"
    onRequestedVisibleChanged: {
        animateLayout = false
        if (!requestedVisible) SystemPanelState.editMode = false
    }
    content: FocusScope {
        id: stackHost
        focus: true
        Loader {
            readonly property bool exiting: panel.inSettings && panel.outgoingContent && panel.trip?.from.key === "center"
            parent: exiting ? panel.outgoingSlot : stackHost
            anchors.fill: parent
            active: !panel.inSettings || exiting || panel.leaving === "center"
            focus: !panel.inSettings
            enabled: focus
            sourceComponent: controls
        }
        Loader {
            readonly property bool exiting: !panel.inSettings && panel.outgoingContent && panel.trip?.from.key === "settings"
            parent: exiting ? panel.outgoingSlot : stackHost
            anchors.fill: parent
            active: panel.inSettings || exiting || panel.leaving === "settings"
            focus: panel.inSettings
            enabled: focus
            sourceComponent: Component { SettingsPopup { panel: stackHost.host } }
        }
        readonly property var host: panel
    }
    Component {
        id: controls
        FocusScope {
        id: page
        focus: true
        Component.onCompleted:{forceActiveFocus();Qt.callLater(()=>panel.animateLayout=true)}
        property var pending: null
        property bool showOutputs: false
        property bool showNetwork: false
        property string message: ""

        Connections {
            target: panel
            function onRequestedVisibleChanged() {
                if (panel.requestedVisible) {
                    page.pending = null
                    page.showOutputs = false
                    page.showNetwork = false
                    page.message = ""
                    scroll.contentY = 0
                    Qt.callLater(()=>panel.animateLayout=true)
                }
            }
        }
        function activate(m, confirmed = false) {
            if (SystemPanelState.editMode) return;
            if (pending && pending !== m) pending = null;
            if (m.id === "notifications") { status.toggleDnd(); return }
            if (m.id === "network") { showNetwork = !showNetwork; return }
            if (m.id === "settings") {
                panel.barWindow.togglePanel("settings")
                return
            }
            if (m.confirm && (!confirmed || pending !== m)) {
                pending = m;
                return;
            }
            pending = null;
            if (m.id === "wall_random") {
                wallpaper.running = true;
                return;
            }
            Composition.depart(panel,[],true)
            panel.requestedVisible = false;
            if (m.id === "monitor") Monitor.open("overview","","",panel.screen.name);
            else if (m.id === "files") Files.open("",false,panel.screen.name);
            else if (m.id === "music") Music.open();
            else if (m.id === "screenshot") Utilities.capture("region", "");
            else if (m.id === "clipboard") Utilities.open("clipboard");
            else if (m.id === "picker") Utilities.pickColor();
            else if (m.id === "timers") Utilities.settings(10, "Relógios");
            else if (m.id === "reload_qs")
                Qt.callLater(() => Quickshell.reload(false));
            else if (m.cmd)
                Quickshell.execDetached(m.cmd);
        }
        Binding {
            target: panel
            property: "controlsHeight"
            restoreMode: Binding.RestoreNone
            value: panel.resizing ? panel.dragHeight : SystemPanelState.panelHeight || Math.ceil(stack.implicitHeight + header.implicitHeight + grip.implicitHeight + 24 + 12 + 6)
        }
        PanelStatus {
            id: status
            watching: !panel.inSettings && panel.requestedVisible
        }
        Process {
            id: wallpaper
            command: ["python3", Quickshell.shellPath("random_wallpaper.py"), panel.screen?.name || ""]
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
            anchors.margins:12
            spacing:6
            DialHeader {
                id: header
                Layout.fillWidth: true
                Layout.preferredHeight:40;implicitHeight:40
                now: clock.date
                uptime: status.uptime
                editing: SystemPanelState.editMode
                onSettingsClicked:page.activate(SystemPanelModules.byId("settings"))
                onCloseClicked: panel.requestedVisible = false
                onEditClicked: {
                    panel.animateLayout = true
                    page.pending = null
                    SystemPanelState.toggleEditMode()
                }
            }
            Flickable {
                id: scroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: stack.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                ColumnLayout {
                    id: stack
                    width: scroll.width
                    spacing:6
                    Rectangle {
                        Layout.fillWidth:true;implicitHeight:60;radius:16;color:Theme.surface
                        RowLayout {
                            anchors.fill:parent;anchors.margins:7;spacing:6
                            ChoiceButton {
                                id:muteButton
                                implicitHeight:32;Layout.preferredWidth:60;enabled:Audio.available;chosen:Audio.muted
                                text:!Audio.available?"—":Audio.muted?"Mudo":Audio.percent+"%"
                                Accessible.name:Audio.muted?"Ativar som":"Silenciar"
                                onClicked:Audio.toggleMute()
                                SurfaceHint {owner:muteButton;showing:muteButton.hovered;label:muteButton.Accessible.name}
                            }
                            MasterVolume {Layout.fillWidth:true;Layout.preferredHeight:39;symbol:Audio.icon}
                            IconButton {glyph:"⌄";glyphAngle:page.showOutputs?180:0;hint:"Selecionar saída de áudio";active:page.showOutputs;onClicked:page.showOutputs=!page.showOutputs}
                        }
                    }
                    PanelDisclosure {
                        open:page.showOutputs
                        Layout.fillWidth:true
                        content:TypeSelector {
                            Accessible.name: "Saída de áudio"
                            readonly property var sinks: Pipewire.nodes.values.filter(n=>n.isSink && !n.isStream && n.audio)
                            model: sinks.map(n=>n.description || n.name)
                            currentIndex: sinks.indexOf(Audio.sink)
                            onActivated: i=>{ if(sinks[i]) Pipewire.preferredDefaultAudioSink=sinks[i] }
                        }
                    }
                    PanelTiles {
                        Layout.fillWidth: true
                        modules: SystemPanelState.visibleModules
                        device: status.device
                        routeKnown: status.routeKnown
                        dnd: Notices.prefs.dnd
                        onActivated: module => page.activate(module)
                    }
                    PanelDisclosure {
                        enabled: !SystemPanelState.editMode && open
                        open:page.showNetwork && !SystemPanelState.isHidden("network")
                        Layout.fillWidth:true
                        content:RowLayout {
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
                            onClicked: {
                                panel.requestedVisible = false;
                                Quickshell.execDetached(SystemPanelModules.byId("network").cmd);
                            }
                        }
                    }
                    }
                    Text {
                        visible: !page.pending && (!SystemPanelState.visibleModules.length || page.message !== "")
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: page.message || "Use o lápis e + para adicionar botões"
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
                                page.activate(page.pending, true)
                        }
                    }
                    Loader {
                        id: media
                        Layout.fillWidth: true
                        // Incubating an unavailable deck could outlive the controls
                        // during a fast Settings handoff. Keep art decoding async.
                        active: panel.requestedVisible && !panel.inSettings && MediaSession.available
                        visible: active
                        sourceComponent: MediaDeck { watching: media.active }
                    }
                    PanelNotices {
                        Layout.fillWidth:true;Layout.topMargin:3
                        visible:!SystemPanelState.isHidden("notifications")
                        onOpenCenter:ShellShortcuts.toggle("notices")
                    }
                }
                ScrollBar.vertical:ScrollBar {}
            }
            Item {
                id:grip;Layout.fillWidth:true;implicitHeight:16
                Rectangle {
                    anchors.left:parent.left;anchors.verticalCenter:parent.verticalCenter;width:22;height:4;radius:2
                    color:drag.containsMouse||panel.resizing?Theme.primary:Theme.outline
                }
                MouseArea {
                    id:drag;anchors.left:parent.left;width:45;anchors.verticalCenter:parent.verticalCenter;height:24
                    cursorShape:Qt.SizeBDiagCursor;hoverEnabled:true;preventStealing:true
                    property point start;property size base
                    Accessible.role:Accessible.Grip;Accessible.name:"Redimensionar painel"
                    SurfaceHint {owner:drag;showing:drag.containsMouse && !drag.pressed;label:"Arraste para redimensionar · Clique duas vezes para ajustar ao conteúdo"}
                    onPressed:m=>{
                        start=mapToGlobal(m.x,m.y);base=Qt.size(panel.viewport.width,panel.viewport.height)
                        panel.dragWidth=base.width;panel.dragHeight=base.height;panel.resizing=true
                    }
                    onPositionChanged:m=>{
                        if(!pressed)return
                        const at=mapToGlobal(m.x,m.y)
                        panel.dragWidth=Math.round(Math.min(panel.screen.width-20,Math.max(320,base.width+start.x-at.x)))
                        panel.dragHeight=Math.round(Math.min(panel.screen.height-panel.margins.top-12,Math.max(280,base.height+at.y-start.y)))
                    }
                    onReleased:{
                        if(!panel.resizing)return
                        if(panel.dragWidth!==base.width || panel.dragHeight!==base.height){
                            SystemPanelState.panelWidth=panel.dragWidth;SystemPanelState.panelHeight=panel.dragHeight
                        }
                        panel.resizing=false
                    }
                    onCanceled:panel.resizing=false
                    onDoubleClicked:{panel.resizing=false;SystemPanelState.panelWidth=0;SystemPanelState.panelHeight=0}
                }
            }
        }
    }
}
}
