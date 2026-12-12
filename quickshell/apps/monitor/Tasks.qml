pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.design
import qs.core
import "ProcessRows.js" as Rows
import "Catalog.js" as C

FocusScope {
    id: tasks
    required property var host
    readonly property var p: host.prefs
    readonly property var rows: host.readings.processes || []
    readonly property string order: Monitor.launchSort || p.sort
    readonly property bool descending: !!Monitor.launchSort || p.reverse
    readonly property var table: Rows.build(rows, p.tree, order, descending, Monitor.filter)
    // Preserve virtualized row slots when high CPU tasks reorder every sample.
    // The selected identity is always PID + start time, independent of its slot.
    readonly property int count: table.keys.length
    readonly property var slots: Array.from({length: count}, (_, i) => i)
    readonly property var columns: ["name"].concat(p.columns)
    property var selected: []
    property bool editing: false
    property string sizing: ""
    property real currentWidth: 0
    readonly property bool inspecting: Monitor.target !== ""
    readonly property bool overlay: width < 790
    function cell(k) {
        if (k === sizing)
            return currentWidth;
        const base = k === "name" ? Math.max(164, viewport.width - p.columns.reduce((n, x) => n + cell(x), 0)) : k === "exe" ? 150 : 80;
        return p.widths[k] || base;
    }
    function sort(k) {
        Monitor.save({
            sort: k,
            reverse: k === order ? !descending : k !== "name"
        });
        Monitor.launchSort = "";
    }
    function choose(key, multi = false) {
        if (!key || table.dict[key]?.group)
            return;
        if (multi) {
            const set = new Set(selected.length ? selected : Monitor.target ? [Monitor.target] : []);
            if (set.has(key))
                set.delete(key);
            else
                set.add(key);
            selected = Array.from(set);
            Monitor.target = "";
        } else {
            selected = [];
            Monitor.target = key;
        }
    }
    function step(n) {
        let index = table.keys.indexOf(Monitor.target) + n;
        while (table.dict[table.keys[index]]?.group)
            index += n;
        if (index < 0 || index >= table.keys.length)
            return;
        choose(table.keys[index]);
        list.positionViewAtIndex(index, ListView.Contain);
    }
    onRowsChanged: if (selected.length)
        selected = selected.filter(k => rows.some(r => r.key === k))
    Keys.onEscapePressed: event => {
        if (inspector.item?.pending)
            inspector.item.pending = null;
        else if (inspecting || selected.length) {
            selected = [];
            Monitor.target = "";
        } else if (Monitor.filter)
            Monitor.filter = "";
        else
            event.accepted = false;
    }
    Keys.onDownPressed: step(1)
    Keys.onUpPressed: step(-1)
    focus: true
    ColumnLayout {
        visible: !tasks.overlay || !tasks.inspecting
        anchors.fill: parent
        anchors.rightMargin: tasks.inspecting && !tasks.overlay ? 334 : 0
        spacing: 6
        RowLayout {
            AppLabel {
                text: "Processos"
                font.pixelSize: 20
                visible: tasks.width > 570 && !tasks.inspecting
            }
            Entry {
                id: query
                Layout.fillWidth: true
                Layout.minimumWidth: 74
                placeholderText: "Nome ou PID"
                text: Monitor.filter
                onTextEdited: Monitor.filter = text
                onAccepted: tasks.step(1)
            }
            TypeSelector {
                Layout.preferredWidth: 139
                model: ["Lista", "Árvore", "Aplicativos"]
                currentIndex: tasks.p.tree
                onActivated: i => Monitor.set("tree", i)
            }
            IconButton {
                glyph: "󰘖"
                hint: "Colunas"
                active: tasks.editing
                onClicked: tasks.editing = !tasks.editing
            }
        }
        Flow {
            visible: tasks.editing
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
            spacing: 3
            Repeater {
                model: Rows.columns
                ChoiceButton {
                    required property string modelData
                    text: Rows.fields[modelData]
                    chosen: tasks.columns.includes(modelData)
                    onClicked: Monitor.set("columns", chosen ? tasks.p.columns.filter(x => x !== modelData) : tasks.p.columns.concat([modelData]))
                }
            }
            ChoiceButton {
                text: "Redefinir larguras"
                onClicked: Monitor.set("widths", {})
            }
        }
        Flickable {
            id: viewport
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: tasks.columns.reduce((n, k) => n + tasks.cell(k), 0)
            Row {
                Repeater {
                    model: tasks.columns
                    Rectangle {
                        id: header
                        required property string modelData
                        width: tasks.cell(modelData)
                        height: 32
                        color: Theme.high
                        radius: 6
                        AppLabel {
                            x: 9
                            width: parent.width - 13
                            height: parent.height
                            font.pixelSize: 12
                            text: Rows.fields[header.modelData] + (tasks.order === header.modelData ? (tasks.descending ? " ↓" : " ↑") : "")
                            color: tasks.order === header.modelData ? Theme.primary : Theme.variant
                        }
                        TapHandler {
                            onTapped: tasks.sort(header.modelData)
                        }
                        Rectangle {
                            anchors.right: parent.right
                            y: 8
                            height: 16
                            width: 2
                            color: Theme.highest
                        }
                        MouseArea {
                            anchors.right: parent.right
                            width: 10
                            height: parent.height
                            cursorShape: Qt.SizeHorCursor
                            preventStealing: true
                            property real start
                            onPressed: e => {
                                start = mapToGlobal(e.x, 0).x - header.width;
                                tasks.currentWidth = header.width;
                                tasks.sizing = header.modelData;
                            }
                            onPositionChanged: e => {
                                if (pressed)
                                    tasks.currentWidth = Math.max(58, Math.min(480, mapToGlobal(e.x, 0).x - start));
                            }
                            onReleased: {
                                Monitor.set("widths", Object.assign({}, tasks.p.widths, {
                                    [header.modelData]: Math.round(tasks.currentWidth)
                                }));
                                tasks.sizing = "";
                            }
                            onCanceled: tasks.sizing = ""
                        }
                    }
                }
            }
            ListView {
                id: list
                y: 35
                width: viewport.contentWidth
                height: viewport.height - y
                clip: true
                model: ScriptModel {
                    values: tasks.slots
                }
                reuseItems: true
                boundsBehavior: Flickable.StopAtBounds
                delegate: Rectangle {
                    id: line
                    required property int index
                    readonly property string modelData: tasks.table.keys[index] || ""
                    readonly property var row: tasks.table.dict[modelData] || {}
                    readonly property bool selected: Monitor.target === modelData || tasks.selected.includes(modelData)
                    width: list.width
                    height: 33
                    radius: selected ? 16 : 6
                    color: selected ? Theme.primaryContainer : touch.containsMouse || row.group ? Theme.high : "transparent"
                    Row {
                        Repeater {
                            model: tasks.columns
                            Item {
                                id: cell
                                required property string modelData
                                readonly property var v: line.row[modelData]
                                width: tasks.cell(modelData)
                                height: line.height
                                Rectangle {
                                    visible: cell.modelData === "cpu" && cell.v > 0
                                    x: 4
                                    y: 3
                                    height: parent.height - 6
                                    width: (parent.width - 8) * Math.min(1, (Number(cell.v) || 0) / 100)
                                    radius: 7
                                    color: Qt.alpha(Theme.primary, .14)
                                }
                                AppLabel {
                                    readonly property int depth: tasks.table.indent[line.modelData] || 0
                                    x: 9 + (cell.modelData === "name" ? Math.min(7, depth) * 10 : 0)
                                    width: parent.width - x - 4
                                    height: parent.height
                                    font.pixelSize: 13
                                    color: line.selected ? Theme.primaryText : line.row.group ? Theme.primary : Theme.textColor
                                    text: cell.modelData === "cpu" ? C.fmt(cell.v, "%") : cell.modelData === "memory" ? C.fmt(cell.v) : (cell.modelData === "name" && depth ? "└  " : "") + (cell.v ?? "—")
                                }
                            }
                        }
                    }
                    MouseArea {
                        id: touch
                        property string pressedKey: ""
                        onPressed: pressedKey = line.modelData
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: e => {
                            if (pressedKey !== line.modelData) return;
                            tasks.forceActiveFocus();
                            tasks.choose(line.modelData, !!(e.modifiers & Qt.ControlModifier));
                        }
                    }
                }
            }
        }
        RowLayout {
            AppLabel {
                Layout.fillWidth: true
                font.pixelSize: 12
                color: Theme.variant
                text: tasks.selected.length ? tasks.selected.length + " selecionados   ·   " + C.fmt(tasks.selected.reduce((n, k) => n + (tasks.table.dict[k]?.memory || 0), 0), "MiB RSS") : tasks.table.count + " processos do usuário     ·     ¹ 100% = uma CPU lógica"
            }
            IconButton {
                visible: !!tasks.selected.length
                glyph: "󰆏"
                hint: "Copiar PIDs"
                onClicked: Utilities.copyText(tasks.selected.map(k => k.split(":")[0]).join(" "))
            }
        }
    }
    Loader {
        id: inspector
        anchors.right: parent.right
        height: parent.height
        active: tasks.inspecting
        width: tasks.overlay ? parent.width : 326
        sourceComponent: Component {
            Inspector {
                host: tasks.host
                rows: tasks.rows
            }
        }
    }
}
