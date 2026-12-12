import qs.core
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
    property bool waveMotion: false
    // A compact progress track moves less than one pixel per sample. Other
    // callers retain the scene graph animator at the display refresh rate.
    property int waveInterval: 0
    property bool continuous: true
    property bool showBubble: false
    property string symbol: ""
    property color accent: Theme.primary
    property color remainder: Theme.high
    property color ink: Theme.primaryInk
    property string name: ""
    property var format: v => Math.round(v * 100) + "%"
    signal adjusted(real next)
    signal gestureStarted
    signal gestureEnded
    signal handleTapped
    readonly property bool dragging: pointer.pressed
    readonly property real range: Math.max(0, to - from)
    readonly property real handleWidth: style === AuraSlider.Wave ? 0 : style===AuraSlider.Filled && !dragging ? 4 : 3
    readonly property real gap: style === AuraSlider.Wave ? 6 : 4
    readonly property real railHeight: Math.min(height - 4, style === AuraSlider.Filled ? 34 : style === AuraSlider.Wave ? 7 : 9)
    readonly property real endRadius: style === AuraSlider.Filled ? railHeight * .23 : railHeight / 2
    readonly property real innerRadius: style === AuraSlider.Filled ? 2 : 1.5
    readonly property real travel: Math.max(0, width - handleWidth)
    property real preview: 0
    property real external: range ? Math.max(0, Math.min(1, (value - from) / range)) : 0
    Behavior on external {
        enabled: slider.visible && Motion.allowed("selections") && !slider.dragging && !feedback.running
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
        radius: Math.min(width / 2, slider.endRadius)
        topLeftRadius: slider.style === AuraSlider.Wave ? radius : Math.min(slider.innerRadius,radius)
        bottomLeftRadius: topLeftRadius
        color: slider.remainder
        Rectangle {
            visible: parent.width > 14 && slider.style !== AuraSlider.Discrete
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
        radius: Math.min(width / 2, slider.endRadius)
        topRightRadius: Math.min(slider.innerRadius,radius)
        bottomRightRadius: topRightRadius
        color: slider.accent
    }
    Loader {
        active: slider.style === AuraSlider.Wave && (slider.visible || slider.waveInterval > 0)
        anchors.verticalCenter:parent.verticalCenter
        width:slider.width;height:20
        sourceComponent:Component {
            Item {
                id:waveView
                readonly property real radius:slider.railHeight/2
                readonly property real wavelength:16
                readonly property real end:Math.max(radius,slider.played-radius)
                visible:slider.played>=slider.railHeight
                readonly property bool flowing: slider.waveMotion && visible && !slider.dragging && !Motion.reduced
                readonly property int period: 1450
                property real phase: 0
                Timer {
                    running: waveView.flowing && slider.waveInterval > 0
                    interval: Math.max(1,slider.waveInterval)
                    repeat: true
                    // Use elapsed time rather than counting timer ticks. Delayed
                    // frames skip ahead without queuing animation work.
                    property double start: 0
                    onRunningChanged: if (running) start = Date.now() - waveView.phase * waveView.period
                    onTriggered: waveView.phase = ((Date.now()-start) % waveView.period) / waveView.period
                }
                Item {
                    width:waveView.end; height:parent.height;clip:true
                    Shape {
                        width:waveView.width;height:waveView.height
                        x: slider.waveInterval && waveView.flowing ? -waveView.wavelength*2*waveView.phase : 0
                        XAnimator on x {
                            running: waveView.flowing && !slider.waveInterval
                            from:0;to:-waveView.wavelength*2;duration:waveView.period;loops:Animation.Infinite
                        }
                        preferredRendererType:Shape.CurveRenderer
                        ShapePath {
                            fillColor:"transparent";strokeColor:slider.accent;strokeWidth:slider.railHeight
                            capStyle:ShapePath.RoundCap;joinStyle:ShapePath.RoundJoin
                            PathSvg {
                                path: {
                                    const half=waveView.wavelength
                                    let p="M "+waveView.radius+" "+waveView.height/2
                                    for(let i=0;i<Math.ceil(waveView.width/half)+2;i++)
                                        p+=" q "+half/2+" "+(i%2?-8:8)+" "+half+" 0"
                                    return p
                                }
                            }
                        }
                    }
                }
                Rectangle {
                    visible:!slider.waveMotion
                    width:slider.railHeight;height:width;radius:width/2;color:slider.accent
                    x:waveView.end-radius
                    y:{
                        const v=(waveView.end-waveView.radius)/waveView.wavelength
                        const t=v-Math.floor(v)
                        return waveView.height/2-radius+(Math.floor(v)%2?-16:16)*t*(1-t)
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
        opacity:slider.activeFocus || pointer.containsMouse || slider.dragging ? 1 : .91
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
                duration: Motion.allowed("selections") ? Motion.effectsFast : 0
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
            slider.gestureStarted();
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
            slider.gestureEnded();
        }
        onCanceled: slider.gestureEnded()
        onWheel: event => slider.increment(event.angleDelta.y > 0 ? 1 : -1)
    }
}
