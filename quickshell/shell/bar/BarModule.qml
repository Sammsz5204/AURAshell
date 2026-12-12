pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import qs.core
import qs.design
import "../../core/Geometry.js" as G

Item {
    id: unit
    required property var spec
    required property var groupRef
    readonly property int cross: groupRef?.cross || 32
    readonly property var strip: groupRef?.stripWindow
    readonly property var host: strip?.host
    readonly property int span: strip?.span || 1
    readonly property bool vertical: !!strip?.vertical
    readonly property bool compact: vertical || !!spec.compact || span < 900
    readonly property bool present: {
        switch (spec.type) {
        case "files":
            return DesktopPrefs.values.files.barButton || Files.busy || spec.always;
        case "timer":
            return Utilities.recorderActive || TimeTools.runningCount > 0;
        case "play":
            return MediaSession.available;
        default:
            return true;
        }
    }
    readonly property real raw: vertical ? moduleLoader.implicitHeight : moduleLoader.implicitWidth
    readonly property real across: vertical ? moduleLoader.implicitWidth : moduleLoader.implicitHeight
    readonly property int padding: spec.padding || 0
    readonly property real fit: Math.min(1, Math.max(1,Math.min(cross-2,spec.size || cross)) / Math.max(1,across))
    readonly property int extent: present && raw > 0 ? G.extent(spec,Math.ceil(raw*fit)+2*padding,span) : 0
    readonly property real scaleFactor: Math.min(fit, Math.max(0,extent-2*padding) / Math.max(1,raw))
    visible: extent > 0
    width: vertical ? unit.cross : extent
    height: vertical ? extent : unit.cross
    Plate {
        anchors.fill: parent
        look: unit.spec
        rounding: 14
        fallback: "transparent"
        visible: !!unit.spec.tone || !!unit.spec.line
    }
    Loader {
        id: moduleLoader
        anchors.centerIn: parent
        scale: unit.scaleFactor
        active: !!unit.host && unit.present
        sourceComponent: ({
                launcher: launch,
                resources: unit.compact && !unit.vertical ? meter : stats,
                idle: idleButton,
                files: fileButton,
                music: musicButton,
                play: playButton,
                spaces: workspaces,
                clock: clockFace,
                tasks: taskStrip,
                timer: timerButton,
                audio: volume,
                tray: trayStrip,
                notices: bell,
                center: controls,
                gpu: gpuItem,
                settings: settingsButton,
                separator: divider
            })[unit.spec.type] || null
    }
    Component {
        id: launch
        MorphingButton {
            launcher: true
            starting: !unit.host?.finished
            onIntroFinished: if (unit.host)
                unit.host.finished = true
            text: unit.vertical || unit.spec.compact || unit.span < 650 ? "" : "Apps"
            Accessible.name: "Aplicativos"
            active: !!unit.host?.launching
            onClicked: unit.host.togglePanel("launcher")
        }
    }
    Component {
        id: meter
        IconButton {
            glyph: "󰻠"
            hint: "CPU " + (Metrics.sample.cpu ?? "—") + "% · RAM " + (Metrics.sample.memory ?? "—") + "%"
            onClicked: if (unit.spec.expand)
                unit.host.togglePanel("resources")
            else
                Monitor.open()
        }
    }
    Component {
        id: stats
        Resources {
            vertical: unit.vertical
            TapHandler {
                acceptedButtons: Qt.RightButton
                enabled: !!unit.spec.expand
                onTapped: unit.host.togglePanel("resources")
            }
        }
    }
    Component {
        id: gpuItem
        ResourceItem {
            icon: "󰢮"
            label: "GPU"
            stacked: unit.vertical
            destination: "gpu"
            value: Metrics.sample.gpu
            Component.onCompleted: Metrics.lease(this, {
                gpu: 2000
            })
            Component.onDestruction: Metrics.lease(this, null)
        }
    }
    Component {
        id: idleButton
        IdleInhibitor {}
    }
    Component {
        id: fileButton
        IconButton {
            active: Files.opened || Files.busy
            hint: Files.busy ? "Aura Files · " + Files.progressText : "Aura Files"
            glyph: Files.busy ? "󰁜" : "󰉋"
            onClicked: if (Files.busy && unit.spec.expand)
                unit.host.togglePanel("transfer")
            else
                Files.toggle(unit.host.screen.name)
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: Files.open(Quickshell.env("HOME"), false, unit.host.screen.name)
            }
        }
    }
    Component {
        id: musicButton
        IconButton {
            glyph: "󰝚"
            active: Music.opened
            hint: "Aura Music · Mini · Controles (meio)"
            onClicked: if (unit.spec.expand && unit.host?.profile.popups.media.style === "island")
                unit.host.togglePanel("media")
            else
                Music.open()
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: Music.open("", true)
            }
            TapHandler {
                acceptedButtons: Qt.MiddleButton
                enabled: !!unit.spec.expand
                onTapped: unit.host.togglePanel("media")
            }
        }
    }
    Component {
        id: playButton
        IconButton {
            glyph: MediaSession.playing ? "󰏤" : "󰐊"
            hint: MediaSession.title
            onClicked: MediaSession.act("toggle")
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: MediaSession.act("next")
            }
            TapHandler {
                acceptedButtons: Qt.MiddleButton
                enabled: !!unit.spec.expand
                onTapped: unit.host.togglePanel("media")
            }
        }
    }
    Component {
        id: workspaces
        Workspaces {
            screen: unit.host?.screen || null
            vertical: unit.vertical
            amount: unit.spec.count ?? 5
            cell: unit.compact ? 24 : 30
        }
    }
    Component {
        id: clockFace
        ClockWidget {
            compact: unit.compact
            stacked: unit.vertical
            TapHandler {
                enabled: !!unit.spec.expand
                onTapped: unit.host.togglePanel("clock")
            }
        }
    }
    Component {
        id: taskStrip
        Taskbar {
            budget: Math.max(52, Math.floor(unit.span * .28))
            vertical: unit.vertical
        }
    }
    Component {
        id: timerButton
        ChoiceButton {
            property double now: Date.now()
            Timer {
                interval: 1000
                running: Utilities.recording
                repeat: true
                onTriggered: parent.now = Date.now()
            }
            implicitHeight: 30
            chosen: true
            text: unit.vertical ? (Utilities.recorderActive ? "●" : String(TimeTools.runningCount)) : Utilities.recorderActive ? "● " + (Utilities.recording ? Utilities.duration(now - Utilities.recordStart) : "…") : "◷ " + TimeTools.runningCount
            Accessible.name: Utilities.recorderActive ? "Parar gravação" : "Temporizadores"
            onClicked: if (Utilities.recorderActive)
                Utilities.stopRecord()
            else
                Utilities.settings(10, "Relógios")
        }
    }
    Component {
        id: volume
        Volume {
            vertical: unit.vertical
            onExpand: if (unit.spec.expand)
                unit.host.togglePanel("audio")
        }
    }
    Component {
        id: trayStrip
        TrayModule {
            property bool expanded: false
            budget: Math.max(50, Math.floor(unit.span * (expanded ? .34 : unit.spec.compact ? .055 : .15)))
            vertical: unit.vertical
            onExpandRequested: if (unit.spec.expand)
                expanded = !expanded
            Behavior on budget {
                NumberAnimation {
                    duration: Motion.selectionMs
                }
            }
        }
    }
    Component {
        id: bell
        ChoiceButton {
            text: Notices.unread ? String(Math.min(99, Notices.unread)) : ""
            font.family: Theme.mono
            glyph: Notices.prefs.dnd ? "󰂛" : "󰂚"
            chosen: !!unit.host?.reading || Notices.unread > 0
            Accessible.name: "Notificações · " + Notices.unread + " não lidas"
            implicitHeight: 30
            onClicked: unit.host.togglePanel("notices")
            SurfaceHint {
                owner: parent
                showing: parent.hovered
                label: parent.Accessible.name
            }
        }
    }
    Component {
        id: controls
        MorphingButton {
            glyph: "󰒓"
            text: unit.compact ? "" : "Controles"
            Accessible.name: "Controles"
            active: !!unit.host?.controlling
            onClicked: unit.host.togglePanel("center")
        }
    }
    Component {
        id: settingsButton
        IconButton {
            glyph: "󰙵"
            hint: "Aura Studio"
            onClicked: Composition.studio(0)
        }
    }
    Component {
        id: divider
        Rectangle {
            implicitWidth: unit.vertical ? 20 : 1
            implicitHeight: unit.vertical ? 1 : 20
            color: Theme.variant
            opacity: .4
        }
    }
}
