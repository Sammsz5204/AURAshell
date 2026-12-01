pragma ComponentBehavior: Bound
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
    implicitHeight: 40
    color: "transparent"
    margins {
        top: 8
        left: 10
        right: 10
    }
    exclusionMode: ExclusionMode.Auto
    Wayland.WlrLayershell.layer: Wayland.WlrLayer.Top

    function togglePanel(name) {
        if (name === "settings") {
            launcherPanel.requestedVisible = false
            systemPanel.requestedVisible = false
            settingsPanel.requestedVisible = !settingsPanel.requestedVisible
            return
        }
        settingsPanel.requestedVisible = false
        const launcher = name === "launcher";
        const showing = launcher ? launcherPanel.requestedVisible : systemPanel.requestedVisible;
        launcherPanel.requestedVisible = launcher && !showing;
        systemPanel.requestedVisible = !launcher && !showing;
    }
    Connections {
        target: ShellShortcuts
        function onToggle(name) {
            if (Hyprland.focusedMonitor?.name === bar.screen.name || Quickshell.screens.length === 1)
                bar.togglePanel(name);
        }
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
                text: "Apps"
                active: launcherPanel.requestedVisible
                onClicked: bar.togglePanel("launcher")
            }
            Resources {
                visible: bar.width >= 960
            }
            IdleInhibitor {}
        }
    }
    BarIsland {
        id: centerIsland
        anchors.horizontalCenter: parent.horizontalCenter
        width: centerRow.implicitWidth + 10
        RowLayout {
            id: centerRow
            anchors.centerIn: parent
            spacing: 3
            Workspaces {
                screen: bar.screen
            }
            ClockWidget {}
            Taskbar {
                visible: bar.width >= 850
                Layout.maximumWidth: Math.min(125, bar.width / 13)
                clip: true
            }
        }
    }
    BarIsland {
        id: rightIsland
        anchors.right: parent.right
        width: rightRow.implicitWidth + 8
        RowLayout {
            id: rightRow
            anchors.centerIn: parent
            spacing: 6
            Volume {}
            TrayModule {}
            MorphingButton {
                glyph: "󰒓"
                text: "Controles"
                active: systemPanel.requestedVisible
                onClicked: bar.togglePanel("center")
            }
        }
    }
    WallpaperTransition { screen: bar.screen }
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
