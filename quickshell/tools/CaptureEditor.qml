pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: editor
    required property var modelData
    screen: modelData
    visible: Utilities.editing && Utilities.output === modelData?.name && !Notices.locked
    implicitWidth: Math.min(990, (modelData?.width || 25) - 24)
    implicitHeight: Math.min(690, (modelData?.height || 66) - 65)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aura-capture-editor"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    property var actions: []
    property var future: []
    property int tool: 0
    property int swatch: 0
    property string raster: ""
    property string problem: ""
    property var trail: []
    readonly property var tools: ["crop", "pen", "arrow", "rect", "highlight", "text", "pixel"]
    readonly property var colors: ["#ff5555", "#ffdc58", "#92f3ce", "#ffffff", "#111111"]
    function clean(path) {
        if (path)
            Quickshell.execDetached(["python3", "-B", Utilities.path("capture"), "clean", path]);
    }
    function render() {
        if (!actions.length) {
            clean(raster);
            raster = "";
            return;
        }
        painter.command = ["python3", "-B", Utilities.path("edit"), Utilities.shot.path];
        painter.running = true;
        painter.write(JSON.stringify(actions));
        painter.stdinEnabled = false;
    }
    function commit(save) {
        if (painter.running || problem)
            return;
        if (raster) {
            const file = raster;
            raster = "";
            clean(Utilities.shot.path);
            Utilities.shot = {
                path: file,
                copied: false,
                saved: ""
            };
        }
        Utilities.editing = false;
        if (save)
            Utilities.save();
        else
            Utilities.again();
    }
    function undo() {
        if (!actions.length || painter.running)
            return;
        future = [actions[actions.length - 1], ...future];
        actions = actions.slice(0, -1);
        problem = "";
        render();
    }
    function redo() {
        if (!future.length || painter.running)
            return;
        actions = [...actions, future[0]];
        future = future.slice(1);
        render();
    }
    Component.onDestruction: clean(raster)
    Process {
        id: painter
        stdinEnabled: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text);
                    if (r.error) {
                        editor.problem = r.error;
                        return;
                    }
                    editor.clean(editor.raster);
                    editor.raster = r.path;
                    editor.problem = "";
                } catch (e) {
                    editor.problem = e.message;
                }
            }
        }
        onExited: stdinEnabled = true
    }
    Rectangle {
        anchors.fill: parent
        color: Theme.low
        radius: Theme.desktopCorner
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            RowLayout {
                RoleLabel {
                    Layout.fillWidth: true
                    text: "Editar captura"
                    role: "headline"
                }
                ChoiceButton {
                    text: "↶"
                    enabled: editor.actions.length > 0 && !painter.running
                    onClicked: editor.undo()
                }
                ChoiceButton {
                    text: "↷"
                    enabled: editor.future.length > 0 && !painter.running
                    onClicked: editor.redo()
                }
                ChoiceButton {
                    text: "Cancelar"
                    onClicked: Utilities.editing = false
                }
            }
            Flow {
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                spacing: 4
                Repeater {
                    model: ["Recortar", "Caneta", "Seta", "Retângulo", "Realçar", "Texto", "Pixelizar"]
                    ChoiceButton {
                        required property int index
                        required property string modelData
                        text: modelData
                        chosen: editor.tool === index
                        onClicked: editor.tool = index
                    }
                }
            }
            RowLayout {
                Repeater {
                    model: editor.colors
                    AbstractButton {
                        required property int index
                        required property string modelData
                        implicitWidth: 26
                        implicitHeight: 26
                        Accessible.name: modelData
                        onClicked: editor.swatch = index
                        background: Rectangle {
                            radius: 13
                            color: parent.modelData
                            border.width: editor.swatch === parent.index ? 3 : 0
                            border.color: Theme.outline
                        }
                    }
                }
                AuraSearchField {
                    id: annotation
                    visible: editor.tool === 5
                    Layout.fillWidth: true
                    placeholderText: "Anotação"
                    maximumLength: 180
                    color: Theme.textColor
                    placeholderTextColor: Theme.variant
                }
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Image {
                    id: pic
                    anchors.fill: parent
                    source: Appearance.url(editor.raster || Utilities.shot?.path || "")
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                }
                Canvas {
                    id: ink
                    anchors.centerIn: parent
                    width: pic.paintedWidth
                    height: pic.paintedHeight
                    onPaint: {
                        const c = getContext("2d");
                        c.reset();
                        const t = editor.trail;
                        if (!t.length)
                            return;
                        c.strokeStyle = editor.colors[editor.swatch];
                        c.lineWidth = 3;
                        c.beginPath();
                        const [x, y] = t[0], [u, v] = t[t.length - 1];
                        if ([0, 3, 4, 6].includes(editor.tool))
                            c.strokeRect(x * width, y * height, (u - x) * width, (v - y) * height);
                        else {
                            c.moveTo(x * width, y * height);
                            for (const pt of t)
                                c.lineTo(pt[0] * width, pt[1] * height);
                            c.stroke();
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: !painter.running && pic.status === Image.Ready && editor.actions.length < 80
                        function pt(m) {
                            return [Math.max(0, Math.min(1, m.x / width)), Math.max(0, Math.min(1, m.y / height))];
                        }
                        onPressed: m => {
                            editor.trail = [pt(m)];
                            ink.requestPaint();
                        }
                        onPositionChanged: m => {
                            if (pressed) {
                                editor.trail = editor.tool === 1 && editor.trail.length < 598 ? [...editor.trail, pt(m)] : [editor.trail[0], pt(m)];
                                ink.requestPaint();
                            }
                        }
                        onReleased: m => {
                            const points = [...editor.trail, pt(m)];
                            editor.trail = [];
                            ink.requestPaint();
                            if (editor.tool === 5 && !annotation.text.trim())
                                return;
                            editor.actions = [...editor.actions,
                                {
                                    tool: editor.tools[editor.tool],
                                    color: editor.swatch,
                                    points,
                                    text: annotation.text
                                }
                            ];
                            editor.future = [];
                            editor.render();
                        }
                        onCanceled: {
                            editor.trail = [];
                            ink.requestPaint();
                        }
                    }
                }
            }
            RowLayout {
                RoleLabel {
                    Layout.fillWidth: true
                    text: editor.problem || (painter.running ? "Aplicando…" : "")
                    elide: Text.ElideRight
                }
                ChoiceButton {
                    text: "Salvar edição"
                    enabled: !painter.running && !editor.problem
                    onClicked: editor.commit(true)
                }
                ChoiceButton {
                    text: "Copiar edição"
                    chosen: true
                    enabled: !painter.running && !editor.problem
                    onClicked: editor.commit(false)
                }
            }
        }
    }
}
