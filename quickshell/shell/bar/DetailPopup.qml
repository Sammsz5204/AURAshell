pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Wayland
import qs.core
import qs.design
import qs.shell.panels

PanelFrame {
    id: panel
    surfaceKey: "media"
    layerName: "aura-detail"
    property bool expanded: false
    function expandMedia() {
        const before = snapshot()
        expanded = !expanded
        transformFrom(before)
    }
    onSurfaceKeyChanged: expanded = false
    panelWidth: expanded ? 486 : 390
    panelHeight: ({
            media: expanded ? 274 : 212,
            clock: 330,
            audio: 120,
            resources: 156,
            transfer: 116
        })[surfaceKey] || 160
    homeX: (sw - panelWidth) / 2
    content: ColumnLayout {
        spacing: 6
        RowLayout {
            Layout.leftMargin: 16
            Layout.rightMargin: 12
            Layout.topMargin: 10
            Label {
                text: ({
                        media: "Aura Music",
                        clock: Qt.formatDate(calendar.date, "MMMM yyyy"),
                        audio: "Áudio",
                        resources: "Aura Monitor",
                        transfer: "Aura Files"
                    })[panel.surfaceKey] || ""
                color: Theme.textColor
                font.family: Theme.sans
                font.bold: true
                font.pixelSize: 17
                Layout.fillWidth: true
            }
            IconButton {
                visible: panel.surfaceKey === "media" && panel.profile.popups.center.style !== "off"
                glyph: "󰒓"
                hint: "Controles"
                onClicked: panel.barWindow.togglePanel("center")
            }
            IconButton {
                visible: panel.surfaceKey === "media"
                glyph: panel.expanded ? "󰘖" : "󰘕"
                hint: panel.expanded ? "Recolher controles" : "Expandir controles"
                onClicked: panel.expandMedia()
            }
            IconButton {
                visible: panel.surfaceKey === "media"
                glyph: "󰎈"
                hint: "Mini"
                onClicked: {
                    panel.requestedVisible = false;
                    Music.open("", true);
                }
            }
            IconButton {
                glyph: "󰌹"
                hint: "Abrir"
                onClicked: {
                    Composition.depart(panel,[],true)
                    panel.requestedVisible = false;
                    switch (panel.surfaceKey) {
                    case "media":
                        Music.open();
                        break;
                    case "clock":
                        Utilities.settings(10, "Relógios");
                        break;
                    case "resources":
                        Monitor.open("cpu", "", "", panel.screen.name);
                        break;
                    case "transfer":
                        Files.toggle(panel.screen.name);
                        break;
                    default:
                        panel.barWindow.togglePanel("center");
                    }
                }
            }
            IconButton {
                glyph: "󰅖"
                hint: "Fechar"
                onClicked: panel.requestedVisible = false
            }
        }
        Loader {
            active: panel.expanded && panel.surfaceKey === "media"
            visible: active
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            sourceComponent: Component { MasterVolume {} }
        }
        MediaWatch {
            active: panel.requestedVisible && panel.surfaceKey === "media"
        }
        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 12
            Layout.topMargin: 0
            sourceComponent: ({
                    media: MediaSession.available ? deck : empty,
                    clock: month,
                    audio: sound,
                    resources: stats,
                    transfer: jobs
                })[panel.surfaceKey]
        }
        QtObject {
            id: calendar
            property date date: new Date()
        }
        Component {
            id: empty
            ChoiceButton {
                text: "Abrir biblioteca"
                glyph: "󰝚"
                onClicked: {
                    panel.requestedVisible = false;
                    Music.open();
                }
            }
        }
        Component {
            id: deck
            MediaDeck {
                watching: panel.requestedVisible
            }
        }
        Component {
            id: sound
            MasterVolume {}
        }
        Component {
            id: stats
            ColumnLayout {
                Resources {
                    Layout.alignment: Qt.AlignHCenter
                }
                Label {
                    text: "GPU   " + (Metrics.sample.gpu ?? "—") + "%     ·     " + (Metrics.sample.gtemp ?? "—") + " °C"
                    color: Theme.variant
                    Layout.alignment: Qt.AlignHCenter
                }
                Component.onCompleted: Metrics.lease(this, {
                    gpu: 2000
                })
                Component.onDestruction: Metrics.lease(this, null)
            }
        }
        Component {
            id: jobs
            Label {
                text: Files.busy ? Files.progressText : "Transferências concluídas"
                color: Theme.textColor
                wrapMode: Text.Wrap
            }
        }
        Component {
            id: month
            ColumnLayout {
                DayOfWeekRow {
                    Layout.fillWidth: true
                    palette.windowText: Theme.variant
                }
                MonthGrid {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    palette.windowText: Theme.textColor
                    palette.highlight: Theme.primary
                }
            }
        }
    }
}
