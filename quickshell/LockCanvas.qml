pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import "LockLayout.js" as Layouts

Rectangle {
    id: canvas
    required property var layout
    property bool preview: false
    property bool editing: false
    property bool light: false
    property bool mediaPresent: true
    property bool authFocus: false
    property string selected: ""
    property bool guides: true
    property bool reduced: layout.reduced || Motion.reduced
    property string monitorName: ""
    property string currentWall: ""
    property real safeBottom: height * .75
    signal select(string key)
    signal place(string key, int x, int y, int w, int h)
    readonly property bool needsMedia: !preview && layout.modules.some(m => m.enabled && ["media", "spectrum"].includes(m.type))
    readonly property bool needsSpectrum: !preview && layout.modules.some(m => m.enabled && m.type === "spectrum") && !reduced
    readonly property bool needsWeather: !preview && layout.modules.some(m => m.enabled && m.type === "weather")
    readonly property bool needsNetwork: !preview && layout.modules.some(m => m.enabled && m.type === "status")
    readonly property string imagePath: layout.background === "wall" ? layout.wall : layout.background === "desktop" ? currentWall : ""
    readonly property real factor: Math.max(.01, Math.min(width * .90 / 840, (safeBottom - height * .07) / 326))
    color: light ? Theme.inverse : Theme.base
    clip: true
    component Lease: QtObject {
        required property bool active
        required property string key
        property bool held: false
        function sync() {
            if (held !== active) {
                held = active;
                LockData[key] += held ? 1 : -1;
            }
        }
        Component.onCompleted: sync()
        onActiveChanged: if (key)
            sync()
        Component.onDestruction: if (held)
            LockData[key]--
    }
    MediaWatch {
        active: canvas.needsMedia
    }
    Lease {
        key: "spectra"
        active: canvas.needsSpectrum
    }
    Lease {
        key: "climates"
        active: canvas.needsWeather
    }
    Lease {
        key: "networks"
        active: canvas.needsNetwork
    }
    Process {
        running: !canvas.preview && canvas.layout.background === "desktop" && !!canvas.monitorName
        command: ["hyprctl", "hyprpaper", "listactive"]
        stdout: StdioCollector {
            onStreamFinished: {
                const prefix = canvas.monitorName + ": ";
                canvas.currentWall = (text.split("\n").find(l => l.startsWith(prefix)) || "").slice(prefix.length);
            }
        }
    }
    property string preparedImage: ""
    readonly property string blurKey: layout.blur && imagePath ? imagePath + "#" + layout.blur : ""
    function prepareImage() {
        if (!blurKey || prepare.running)
            return;
        prepare.key = blurKey;
        prepare.command = ["python3", "-B", Quickshell.shellPath("lock_backdrop.py"), imagePath, String(layout.blur), Quickshell.cacheDir + "/lock-backgrounds"];
        prepare.running = true;
    }
    onBlurKeyChanged: {
        preparedImage = "";
        Qt.callLater(prepareImage);
    }
    Process {
        id: prepare
        property string key: ""
        stdout: StdioCollector {
            onStreamFinished: if (prepare.key === canvas.blurKey)
                canvas.preparedImage = text.trim()
        }
        onExited: if (key !== canvas.blurKey)
            Qt.callLater(canvas.prepareImage)
    }
    Image {
        anchors.fill: parent
        source: Appearance.url(canvas.preparedImage || canvas.imagePath)
        sourceSize: Qt.size(Math.ceil(width), Math.ceil(height))
        asynchronous: true
        fillMode: canvas.layout.fit === "contain" ? Image.PreserveAspectFit : Image.PreserveAspectCrop
        horizontalAlignment: [Image.AlignLeft, Image.AlignHCenter, Image.AlignRight][canvas.layout.placement]
    }
    Rectangle {
        anchors.fill: parent
        visible: canvas.layout.background === "gradient"
        gradient: Gradient {
            GradientStop {
                position: 0
                color: canvas.light ? Theme.inverse : Theme.primaryContainer
            }
            GradientStop {
                position: 1
                color: canvas.light ? Theme.secondary : Theme.base
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        color: canvas.light ? "white" : "black"
        opacity: canvas.layout.dim * (canvas.imagePath ? 1 : .35)
    }
    SystemClock {
        id: clock
        precision: canvas.layout.modules.some(m => m.enabled && m.type === "clock" && m.seconds) ? SystemClock.Seconds : SystemClock.Minutes
    }
    Item {
        // A clipping parent enforces the authentication boundary even at tiny sizes.
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.max(0, Math.min(canvas.height, canvas.safeBottom))
        visible: height >= 36
        clip: true
        Item {
            id: board
            width: 840
            height: 326
            scale: canvas.factor
            transformOrigin: Item.TopLeft
            x: (canvas.width - width * scale) / 2
            y: (canvas.safeBottom - height * scale) / 2 + canvas.height * .018
            opacity: canvas.authFocus ? .60 : 1
            Behavior on opacity {
                NumberAnimation {
                    duration: canvas.reduced ? 0 : 140
                }
            }
            readonly property real cw: width / Layouts.columns
            readonly property real rh: height / Layouts.rows
            Repeater {
                model: canvas.editing && canvas.guides ? Layouts.columns + 1 : 0
                Rectangle {
                    required property int index
                    x: index * board.cw
                    width: 1 / board.scale
                    height: board.height
                    color: Theme.inverse
                    opacity: .16
                }
            }
            Repeater {
                model: canvas.editing && canvas.guides ? Layouts.rows + 1 : 0
                Rectangle {
                    required property int index
                    y: index * board.rh
                    height: 1 / board.scale
                    width: board.width
                    color: Theme.inverse
                    opacity: .16
                }
            }
            Repeater {
                model: canvas.layout.modules
                delegate: Loader {
                    id: slot
                    required property var modelData
                    active: modelData.enabled && !(modelData.type === "media" && modelData.hideEmpty && !(canvas.preview ? canvas.mediaPresent : MediaSession.available))
                    x: modelData.x * board.cw + canvas.layout.gap / 2
                    y: modelData.y * board.rh + canvas.layout.gap / 2
                    width: modelData.w * board.cw - canvas.layout.gap
                    height: modelData.h * board.rh - canvas.layout.gap
                    sourceComponent: Component {
                        Item {
                            LockWidget {
                                anchors.fill: parent
                                module: slot.modelData
                                moment: clock.date
                                preview: canvas.preview
                                mediaPresent: canvas.mediaPresent
                                light: canvas.light
                                reduced: canvas.reduced
                            }
                            Rectangle {
                                visible: canvas.editing && canvas.selected === slot.modelData.id
                                anchors.fill: parent
                                radius: 12
                                color: "transparent"
                                border.width: Math.max(1, 1.6 / board.scale)
                                border.color: Theme.primary
                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    width: 15 / board.scale
                                    height: width
                                    radius: width / 3
                                    color: Theme.primary
                                    Text {
                                        anchors.centerIn: parent
                                        text: "⌟"
                                        font.bold: true
                                        font.pixelSize: parent.width * .8
                                        color: Theme.primaryInk
                                    }
                                }
                            }
                            MouseArea {
                                id: gesture
                                anchors.fill: parent
                                visible: canvas.editing
                                preventStealing: true
                                property point start
                                property int dx: 0
                                property int dy: 0
                                property bool resize: false
                                readonly property var next: {
                                    const m = slot.modelData, d = Layouts.spec(m.type);
                                    return {
                                        x: resize ? m.x : Math.max(0, Math.min(8 - m.w, m.x + dx)),
                                        y: resize ? m.y : Math.max(0, Math.min(4 - m.h, m.y + dy)),
                                        w: resize ? Math.min(8 - m.x, Math.max(d.min[0], m.w + dx)) : m.w,
                                        h: resize ? Math.min(4 - m.y, Math.max(d.min[1], m.h + dy)) : m.h
                                    };
                                }
                                onPressed: mouse => {
                                    resize = canvas.selected === slot.modelData.id && mouse.x > width - 22 / board.scale && mouse.y > height - 22 / board.scale;
                                    start = mapToItem(board, mouse.x, mouse.y);
                                    dx = 0;
                                    dy = 0;
                                    canvas.select(slot.modelData.id);
                                }
                                onPositionChanged: mouse => {
                                    if (!pressed)
                                        return;
                                    const p = mapToItem(board, mouse.x, mouse.y);
                                    dx = Math.round((p.x - start.x) / board.cw);
                                    dy = Math.round((p.y - start.y) / board.rh);
                                }
                                onReleased: if (dx || dy)
                                    canvas.place(slot.modelData.id, next.x, next.y, next.w, next.h)
                            }
                            Rectangle {
                                visible: gesture.pressed && (gesture.dx || gesture.dy)
                                x: (gesture.next.x - slot.modelData.x) * board.cw
                                y: (gesture.next.y - slot.modelData.y) * board.rh
                                width: gesture.next.w * board.cw - canvas.layout.gap
                                height: gesture.next.h * board.rh - canvas.layout.gap
                                opacity: .55
                                radius: 12
                                color: Layouts.placement(canvas.layout.modules, slot.modelData.id, gesture.next) ? Theme.primary : Theme.error
                            }
                        }
                    }
                }
            }
        }
    }
    Rectangle {
        visible: canvas.preview
        anchors.horizontalCenter: parent.horizontalCenter
        y: canvas.height * .83
        width: canvas.width * .30
        height: Math.max(14, canvas.height * .067)
        radius: height / 2
        color: canvas.authFocus ? Theme.primary : Theme.surface
        Text {
            anchors.centerIn: parent
            text: "Área protegida"
            color: canvas.authFocus ? Theme.primaryInk : Theme.variant
            font.family: Theme.sans
            font.pixelSize: Math.min(16, parent.height * .56)
        }
    }
}
