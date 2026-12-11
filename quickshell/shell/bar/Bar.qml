pragma ComponentBehavior: Bound
import qs.apps.files
import qs.core
import qs.design
import qs.shell.launcher
import qs.shell.notifications
import qs.shell.panels
import qs.shell.settings
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland as Wayland
import Quickshell.Hyprland

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    anchors {
        top: true
        left: true
        right: true
    }
    // Keep every control reachable on small displays. Reserve a second row
    // only when the two outer islands leave too little room for the center.
    readonly property bool secondRow: width > 0 && width-leftIsland.width-rightIsland.width < spaces.implicitWidth+barClock.implicitWidth+35+(tasks.count ? 52 : 0)
    implicitHeight: secondRow ? 84 : 40
    color: "transparent"
    margins {
        top: 8
        left: 10
        right: 10
    }
    exclusionMode: ExclusionMode.Auto
    Wayland.WlrLayershell.layer: Wayland.WlrLayer.Top

    FilePanel { barWindow: bar }
    function togglePanel(name) {
        if (Files.opened && !Files.pinned) Files.close()
        const panels = {settings: settingsPanel, launcher: launcherPanel, center: systemPanel, notices: noticePanel}
        const target = panels[name]
        if (!target || Notices.locked) return
        const open = !target.requestedVisible
        if(open && name==="settings"){settingsPanel.initialTab=0;settingsPanel.goTo(0)}
        for (const p of Object.values(panels)) p.requestedVisible = p === target && open
    }
    Connections {
        target: ShellShortcuts
        function onToggle(name) {
            if (Hyprland.focusedMonitor?.name === bar.screen.name || Quickshell.screens.length === 1)
                bar.togglePanel(name);
        }
    }

    Connections {
        target:Utilities
        function onSettingsRequested(tab){if(bar.screen.name===Utilities.output){settingsPanel.initialTab=tab;settingsPanel.requestedVisible=true;settingsPanel.goTo(tab)}}
        function onClosePanels(){for(const p of [settingsPanel,launcherPanel,systemPanel,noticePanel])p.requestedVisible=false}
    }
    PersistentProperties {
        id: startup
        reloadableId: "startup-" + bar.screen.name
        property bool finished: false
    }
    mask: Region {
        item: leftIsland
        Region {
            item: centerIsland
        }
        Region {
            item: rightIsland
        }
    }
    BarIsland {
        id: leftIsland
        anchors.verticalCenter:undefined;y:0
        anchors.left: parent.left
        width: leftRow.implicitWidth + 8
        RowLayout {
            id: leftRow
            anchors.centerIn: parent
            spacing: 4
            MorphingButton {
                launcher: true
                starting: !startup.finished
                onIntroFinished: startup.finished = true
                text:bar.width<650 ? "" : "Apps"
                Accessible.name:"Aplicativos"
                active: launcherPanel.requestedVisible
                onClicked: bar.togglePanel("launcher")
            }
            Resources {
                visible: bar.width >= 960
            }
            IdleInhibitor {}
            IconButton {
                visible: DesktopPrefs.values.files.barButton || Files.busy
                active: Files.opened || Files.busy
                hint: Files.busy ? "Aura Files · " + Files.progressText : "Aura Files"
                glyph: Files.busy ? "󰁜" : "󰉋"
                onClicked: Files.toggle(bar.screen.name)
                TapHandler {acceptedButtons:Qt.RightButton;onTapped:Files.open(Quickshell.env("HOME"),false,bar.screen.name)}
            }
            IconButton {
                glyph: "󰝚"
                active: Music.opened
                hint: "Aura Music"
                onClicked: Music.open()
                TapHandler { acceptedButtons: Qt.RightButton; onTapped: Music.open("",true) }
            }
            IconButton {
                visible: MediaSession.available && bar.width > 840
                glyph: MediaSession.playing ? "󰏤" : "󰐊"
                hint: MediaSession.title
                onClicked: MediaSession.act("toggle")
                TapHandler { acceptedButtons: Qt.RightButton; onTapped: MediaSession.act("next") }
            }
        }
    }
    BarIsland {
        id: centerIsland
        anchors.verticalCenter:undefined;y:bar.secondRow ? 44 : 0
        x: bar.secondRow ? (bar.width-width)/2 : Math.max(leftIsland.width+6, Math.min((bar.width-width)/2,bar.width-rightIsland.width-6-width))
        Behavior on width {enabled:Motion.allowed("selections");NumberAnimation {duration:Motion.effectsFast;easing.type:Easing.OutCubic}}
        width: centerRow.implicitWidth + 10
        RowLayout {
            id: centerRow
            anchors.centerIn: parent
            spacing: 3
            Workspaces {
                id:spaces;screen:bar.screen;cell:bar.width<760?24:30
            }
            ClockWidget {id:barClock;compact:bar.width<900}
            Taskbar {
                id:tasks
                budget:Math.max(0, Math.floor((bar.secondRow ? bar.width : bar.width-leftIsland.width-rightIsland.width)-spaces.implicitWidth-barClock.implicitWidth-35))
                visible:count>0 && budget>=cell+26
                Layout.preferredWidth:implicitWidth
            }
        }
    }
    BarIsland {
        id: rightIsland
        anchors.verticalCenter:undefined;y:0
        anchors.right: parent.right
        width: rightRow.implicitWidth + 8
        RowLayout {
            id: rightRow
            anchors.centerIn: parent
            spacing: 6
            Loader {
                active:Utilities.recorderActive || TimeTools.runningCount>0
                sourceComponent:ChoiceButton {
                    property double now:Date.now()
                    Timer {interval:1000;running:Utilities.recording;repeat:true;onTriggered:parent.now=Date.now()}
                    implicitHeight:30;chosen:true
                    text:Utilities.recorderActive ? "● "+(Utilities.recording?Utilities.duration(now-Utilities.recordStart):"…") : "◷ "+TimeTools.runningCount
                    Accessible.name:Utilities.recorderActive?"Parar gravação":"Temporizadores"
                    onClicked:if(Utilities.recorderActive)Utilities.stopRecord();else Utilities.settings(10,"Relógios")
                }
            }
            Volume {}
            TrayModule {budget:Math.max(50,Math.floor(bar.width*.15));visible:count>0}
            ChoiceButton {
                text: Notices.unread ? String(Math.min(99,Notices.unread)) : ""
                font.family: Theme.mono
                glyph: Notices.prefs.dnd ? "󰂛" : "󰂚"
                chosen: noticePanel.requestedVisible || Notices.unread>0
                Accessible.name: "Notificações · " + Notices.unread + " não lidas"
                implicitHeight: 30
                onClicked: bar.togglePanel("notices")
                SurfaceHint { owner:parent;showing:parent.hovered;label:parent.Accessible.name }
            }
            MorphingButton {
                glyph: "󰒓"
                text: bar.width<900 ? "" : "Controles"
                Accessible.name:"Controles"
                active: systemPanel.requestedVisible
                onClicked: bar.togglePanel("center")
            }
        }
    }
    WallpaperTransition { screen: bar.screen }
    NoticeCenter {id:noticePanel;barWindow:bar}
    SettingsPopup { id: settingsPanel; barWindow: bar }
    LauncherPopup {
        id: launcherPanel
        barWindow: bar
    }
    SystemPanelPopup {
        id: systemPanel
        barWindow: bar
    }
}
