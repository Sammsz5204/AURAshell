pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.design
import qs.core
import "Catalog.js" as C

Rectangle {
    id: sheet
    required property var host
    required property var rows
    readonly property var row: rows.find(r => r.key === Monitor.target)
    readonly property var detail: host.readings.detail?.key === Monitor.target ? host.readings.detail : null
    readonly property var windows: row ? Hyprland.toplevels.values.filter(w => w.lastIpcObject.pid === row.pid) : []
    property var pending: null
    property bool expanded: false
    readonly property var actions: ({
            term: "Encerrar",
            kill: "Forçar saída",
            pause: "Suspender",
            resume: "Retomar",
            nice: "Aplicar nice"
        })
    function ask(action) {
        if (!row)
            return;
        pending = {
            op: "action",
            action,
            pid: row.pid,
            birth: row.birth,
            value: Number(nice.text)
        };
    }
    function focusWindow(w) {
        if (w.wayland)
            w.wayland.activate();
        else if (/^[a-f0-9]+$/i.test(w.address))
            Hyprland.dispatch("hl.dsp.focus({window='address:0x" + w.address + "'})");
        Monitor.close();
    }
    Connections {
        target: Monitor
        function onTargetChanged() {
            sheet.pending = null;
            view.contentY = 0;
            sheet.expanded = false;
        }
    }
    color: Theme.low
    radius: 20
    MouseArea {
        anchors.fill: parent
    }
    RowLayout {
        x: 12
        y: 6
        height: 40
        width: parent.width - 22
        ApplicationIcon {
            entry: DesktopEntries.heuristicLookup(sheet.row?.exe || sheet.row?.name || "")
            size: 28
        }
        AppLabel {
            Layout.fillWidth: true
            text: sheet.row ? sheet.row.name + "  ·  " + sheet.row.pid : sheet.rows.length ? "Processo encerrado" : "Carregando…"
            font.pixelSize: 17
        }
        IconButton {
            glyph: "󰅖"
            hint: "Voltar"
            onClicked: Monitor.target = ""
        }
    }
    component Line: AppLabel {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        font.pixelSize: 13
        color: Theme.variant
    }
    Flickable {
        id: view
        x: 12
        y: 49
        width: parent.width - 24
        height: parent.height - y - 8
        visible: !!sheet.row
        clip: true
        contentHeight: form.implicitHeight + 5
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: form
            width: parent.width
            spacing: 8
            RowLayout {
                Meter {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 113
                    host: sheet.host
                    spec: C.item("procCpu")
                    clickable: false
                }
                Meter {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 113
                    host: sheet.host
                    spec: C.item("procMem", 1, 1, 1, 1)
                    clickable: false
                }
            }
            Line {
                text: (sheet.detail?.user || "—") + "     ·     " + (sheet.row?.threads ?? "—") + " threads     ·     Estado " + (sheet.row?.state || "—") + "     ·     " + C.fmt(sheet.detail?.runtime, "s", 0)
            }
            Line {
                text: "PSS " + C.fmt(sheet.detail?.pss / 1024, "MiB") + "   ·   Compartilhada " + C.fmt(sheet.detail?.shared / 1024, "MiB")
            }
            Line {
                text: "Descritores " + (sheet.detail?.fds ?? "—") + "    ·    PPID " + (sheet.row?.parent ?? "—") + "    ·    Nice " + (sheet.row?.nice ?? "—")
            }
            Line {
                text: sheet.row?.path || "—"
                color: Theme.textColor
            }
            RowLayout {
                ChoiceButton {
                    text: "PID"
                    onClicked: Utilities.copyText(String(sheet.row.pid))
                }
                ChoiceButton {
                    text: "Caminho"
                    enabled: !!sheet.row?.path
                    onClicked: Utilities.copyText(sheet.row.path)
                }
                IconButton {
                    glyph: "󰉋"
                    hint: "Ver executável"
                    enabled: !!sheet.row?.path && !sheet.row.path.endsWith(" (deleted)")
                    onClicked: Files.open(sheet.row.path, true)
                }
            }
            Repeater {
                model: sheet.windows
                ChoiceButton {
                    required property var modelData
                    Layout.fillWidth: true
                    text: "Focar · " + (modelData.wayland?.title || modelData.address)
                    onClicked: sheet.focusWindow(modelData)
                }
            }
            Flow {
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                spacing: 4
                Repeater {
                    model: [sheet.row?.state === "T" ? "resume" : "pause", "term", "kill"]
                    ChoiceButton {
                        required property string modelData
                        text: sheet.actions[modelData]
                        restInk: modelData === "kill" ? Theme.error : Theme.textColor
                        onClicked: sheet.ask(modelData)
                    }
                }
            }
            RowLayout {
                Entry {
                    id: nice
                    Layout.preferredWidth: 66
                    text: String(sheet.row?.nice ?? 0)
                    validator: IntValidator {
                        bottom: -20
                        top: 19
                    }
                }
                ChoiceButton {
                    text: "Aplicar nice"
                    enabled: nice.acceptableInput
                    onClicked: sheet.ask("nice")
                }
            }
            Line {
                text: "Disco   ↓ " + C.fmt(sheet.detail?.read / 1048576, "MiB") + "    ↑ " + C.fmt(sheet.detail?.write / 1048576, "MiB")
            }
            Line {
                text: "Filhos   " + (sheet.rows.filter(r => r.parent === sheet.row?.pid).map(r => r.name + " (" + r.pid + ")").join(", ") || "—")
            }
            ChoiceButton {
                text: sheet.expanded ? "Ocultar detalhes" : "Comando, threads e limites"
                onClicked: sheet.expanded = !sheet.expanded
            }
            Line {
                visible: sheet.expanded
                text: !visible ? "" : [sheet.detail?.cmd, sheet.detail?.cgroup, sheet.detail?.threads.join("\n"), sheet.detail?.limits].filter(Boolean).join("\n\n")
            }
        }
    }
    Rectangle {
        visible: !!sheet.pending
        anchors.fill: parent
        radius: 20
        color: Theme.low
        MouseArea {
            anchors.fill: parent
        }
        ColumnLayout {
            anchors.centerIn: parent
            width: parent.width - 36
            spacing: 14
            AppLabel {
                text: (sheet.actions[sheet.pending?.action] || "") + "?"
                font.pixelSize: 20
            }
            Line {
                text: (sheet.row?.name || "Encerrado") + " · PID " + (sheet.pending?.pid || "") + (sheet.pending?.action === "nice" ? " → " + sheet.pending.value : "")
            }
            Line {
                visible: sheet.pending?.action === "kill"
                text: "Saída imediata. Alterações não salvas podem ser perdidas."
            }
            RowLayout {
                ChoiceButton {
                    text: "Cancelar"
                    chosen: true
                    onClicked: sheet.pending = null
                }
                ChoiceButton {
                    text: "Confirmar"
                    enabled: !!sheet.row
                    onClicked: {
                        Metrics.send(Object.assign({}, sheet.pending, {
                            confirmed: true
                        }));
                        sheet.pending = null;
                    }
                }
            }
        }
    }
}
