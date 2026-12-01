import QtQuick
import QtQuick.Shapes

Item {
    id: slider
    enum Style {
        Filled,
        Thin,
        Discrete,
        Wave
    }
    property int style: AuraSlider.Filled
    property real from: 0
    property real to: 1
    property real value: 0
    property real step: .02
    property bool continuous: true
    property bool showBubble: false
    property string symbol: ""
    property color accent: Theme.primary
    property color remainder: Theme.high
    property color ink: Theme.primaryInk
    property string name: ""
    property var format: v => Math.round(v * 100) + "%"
    signal adjusted(real next)
    signal handleTapped
    readonly property bool dragging: pointer.pressed
    readonly property real range: Math.max(0, to - from)
    readonly property real handleWidth: style === AuraSlider.Wave ? 0 : 4
    readonly property real gap: style === AuraSlider.Wave ? 6 : 4
    readonly property real railHeight: Math.min(height - 4, style === AuraSlider.Filled ? 30 : style === AuraSlider.Wave ? 7 : 9)
    readonly property real travel: Math.max(0, width - handleWidth)
    property real preview: 0
    property real external: range ? Math.max(0, Math.min(1, (value - from) / range)) : 0
    Behavior on external {
        enabled: slider.visible && !slider.dragging && !feedback.running
        NumberAnimation {
            duration: Motion.effectsFast
            easing.type: Easing.OutCubic
        }
    }
    readonly property real fraction: dragging ? preview : external
    readonly property real split: travel * fraction
    readonly property real played: Math.max(0, split - gap)
    readonly property real restStart: Math.min(width, split + handleWidth + gap)
    readonly property int markers: style === AuraSlider.Discrete && step > 0 ? Math.min(41, Math.floor(range / step) + 1) : 0
    implicitHeight: style === AuraSlider.Filled ? 40 : 28
    implicitWidth: 180
    activeFocusOnTab: enabled
    opacity: enabled ? 1 : Theme.disabledOpacity
    Accessible.role: Accessible.Slider
    Accessible.name: name
    Accessible.description: format(value)
    Accessible.onIncreaseAction: increment(1)
    Accessible.onDecreaseAction: increment(-1)
    function clamp(v) {
        return Math.max(from, Math.min(to, v));
    }
    function snap(v) {
        return style === AuraSlider.Discrete && step > 0 ? clamp(from + Math.round((v - from) / step) * step) : clamp(v);
    }
    function pointTo(x) {
        const f = travel > 0 ? Math.max(0, Math.min(1, (x - handleWidth / 2) / travel)) : 0;
        return snap(from + f * range);
    }
    function dragTo(x, emitValue) {
        const next = pointTo(x);
        preview = range ? (next - from) / range : 0;
        if (emitValue)
            adjusted(next);
    }
    function keyboardTo(v) {
        feedback.restart();
        adjusted(snap(v));
    }
    function increment(dir) {
        keyboardTo(value + dir * step);
    }
    Keys.onLeftPressed: increment(-1)
    Keys.onRightPressed: increment(1)
    Keys.onDownPressed: increment(-1)
    Keys.onUpPressed: increment(1)
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Home)
            keyboardTo(from);
        else if (event.key === Qt.Key_End)
            keyboardTo(to);
        else
            return;
        event.accepted = true;
    }
    Keys.onSpacePressed: handleTapped()
    Timer {
        id: feedback
        interval: 570
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: slider.restStart
        width: Math.max(0, slider.width - x)
        height: slider.railHeight
        radius: Math.min(height / 2, width / 2, slider.style === AuraSlider.Filled ? 10 : 6)
        topLeftRadius: slider.style === AuraSlider.Wave ? radius : Math.min(2, radius)
        bottomLeftRadius: topLeftRadius
        color: slider.remainder
        Rectangle {
            visible: slider.style === AuraSlider.Wave && parent.width > 9
            anchors.right: parent.right
            anchors.rightMargin: 3
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: 3
            radius: 1.5
            color: slider.accent
        }
    }
    Rectangle {
        id: fill
        anchors.verticalCenter: parent.verticalCenter
        width: slider.played
        visible: slider.style !== AuraSlider.Wave
        height: slider.railHeight
        radius: Math.min(height / 2, width / 2, slider.style === AuraSlider.Filled ? 10 : 6)
        topRightRadius: Math.min(2, radius)
        bottomRightRadius: topRightRadius
        color: slider.accent
    }
    // Only the played section is curved. The path changes with progress, with no phase timer.
    Loader {
        active: slider.style === AuraSlider.Wave && slider.played >= slider.railHeight
        anchors.verticalCenter: parent.verticalCenter
        width: slider.played
        height: 20
        sourceComponent: Component {
            Shape {
                id: wave
                preferredRendererType: Shape.CurveRenderer
                function curve() {
                    const r = slider.railHeight / 2, end = Math.max(r, width - r), mid = height / 2;
                    let path = "M " + r + " " + mid;
                    let x = r, sign = 1;
                    while (x < end) {
                        const len = Math.min(22, end - x);
                        path += " q " + (len / 2) + " " + (sign * 9 * len / 22) + " " + len + " 0";
                        x += len;
                        sign *= -1;
                    }
                    return path;
                }
                ShapePath {
                    fillColor: "transparent"
                    strokeColor: slider.accent
                    strokeWidth: slider.railHeight
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathSvg {
                        path: wave.curve()
                    }
                }
            }
        }
    }
    Rectangle {
        visible: slider.style === AuraSlider.Wave && slider.played > 0 && slider.played < slider.railHeight
        anchors.verticalCenter: parent.verticalCenter
        width: slider.played
        height: width
        radius: width / 2
        color: slider.accent
    }
    Repeater {
        model: slider.markers
        delegate: Rectangle {
            required property int index
            x: 5 + (slider.width - 10) * index / Math.max(1, slider.markers - 1) - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: 3
            radius: 1.5
            visible: x + width < slider.played || x > slider.restStart
            color: x < slider.split ? slider.ink : Theme.variant
        }
    }
    Text {
        readonly property bool inFill: fill.width >= implicitWidth + 12
        visible: slider.symbol !== "" && (inFill || slider.width - slider.restStart >= implicitWidth + 12)
        x: inFill ? 8 : slider.restStart + 7
        anchors.verticalCenter: parent.verticalCenter
        text: slider.symbol
        font.family: Theme.mono
        font.pixelSize: 17
        color: inFill ? slider.ink : Theme.variant
    }
    Rectangle {
        x: slider.split
        anchors.verticalCenter: parent.verticalCenter
        width: slider.handleWidth
        height: Math.min(slider.height, slider.railHeight + 11)
        radius: width / 2
        color: slider.accent
    }
    Rectangle {
        visible: opacity > 0
        opacity: slider.showBubble && (slider.dragging || feedback.running) ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Motion.effectsFast
            }
        }
        x: Math.max(0, Math.min(slider.width - width, slider.split - width / 2))
        anchors.bottom: parent.top
        radius: height / 2
        width: label.implicitWidth + 16
        height: 24
        color: Theme.inverse
        Text {
            id: label
            anchors.centerIn: parent
            text: slider.format(slider.dragging ? slider.from + slider.preview * slider.range : slider.value)
            font.family: Theme.sans
            font.pixelSize: 12
            color: Theme.inverseInk
        }
    }
    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        property bool touchedHandle: false
        property real origin: 0
        onPressed: mouse => {
            slider.forceActiveFocus();
            origin = mouse.x;
            touchedHandle = slider.symbol !== "" && Math.abs(mouse.x - (slider.travel * slider.external + slider.handleWidth / 2)) < 5;
            slider.dragTo(mouse.x, slider.continuous && !touchedHandle);
        }
        onPositionChanged: mouse => {
            if (!pressed)
                return;
            if (Math.abs(mouse.x - origin) > 2)
                touchedHandle = false;
            slider.dragTo(mouse.x, slider.continuous && !touchedHandle);
        }
        onReleased: mouse => {
            if (touchedHandle)
                slider.handleTapped();
            else
                slider.dragTo(mouse.x, true);
        }
        onWheel: event => slider.increment(event.angleDelta.y > 0 ? 1 : -1)
    }
}
