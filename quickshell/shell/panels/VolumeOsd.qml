pragma ComponentBehavior: Bound
import qs.core
import qs.design
import qs.shell.bar
import QtQuick
import QtQuick.Layouts

FluidWindow {
    id: osd
    required property var modelData
    screen: modelData
    surfaceKey: "volume"
    layerName: "qs-volume"
    panelWidth: 246
    panelHeight: 54
    panelRadius: 24
    panelColor: Theme.surface
    motionScale: .55
    // Keep the original home position for profiles using manual placement.
    homeX: (sw-panelWidth)/2
    homeY: sh-panelHeight-18
    property bool showing: false
    property string caption: ""
    property bool initialized: false
    readonly property bool routed: Composition.route("volume",Composition.focused) === modelData?.name
    readonly property bool ready: initialized && routed && allowed && !Gaming.suppress
        && !Utilities.shot && !Utilities.editing && !Utilities.busy
    requestedVisible: ready && showing
    Component.onCompleted: Qt.callLater(()=>initialized=true)
    onReadyChanged: if (!ready) {
        hideTimer.stop()
        showing = false
    }
    function feedback(label) {
        if (!ready) return
        caption = label
        showing = true
        hideTimer.restart()
    }
    function reveal() {
        if (!ready || !Audio.available) return
        // The gesture slider already supplies live feedback during a pull.
        if (Gestures.opened.some(z => z?.screen === modelData && z.frame.parts.some((part,i) =>
                part.opacity > .1 && z.plan.stages[i].items.some(m => m.id === "volume")))) return
        feedback("")
    }
    Connections {
        target: Utilities
        function onFeedback(caption) { osd.feedback(caption) }
    }
    Connections {
        target: Audio
        enabled: !Startup.running
        function onSinkChanged() {
            if (Audio.sink) osd.feedback("Saída · " + (Audio.sink.description || Audio.sink.name))
        }
    }
    Connections {
        target: Audio.input?.audio || null
        function onMutedChanged() { osd.feedback(Audio.input.audio.muted ? "Microfone silenciado" : "Microfone ativo") }
    }
    Connections {
        target: Audio.audio
        enabled: Audio.sink?.ready ?? false
        function onVolumeChanged() { osd.reveal() }
        function onMutedChanged() { osd.reveal() }
    }
    Timer {
        id: hideTimer
        interval: 1400
        onTriggered: if (!content.item?.dragging) osd.showing = false
    }
    Loader {
        id: content
        parent: osd.viewport
        anchors.fill: parent
        active: osd.mounted
        sourceComponent: Item {
            readonly property alias dragging: slider.dragging
            RowLayout {
                anchors.fill: parent
                anchors.margins: 9
                spacing: 10
                Volume {
                    visible: !osd.caption
                    onExpand: {
                        osd.showing = false
                        osd.host?.togglePanel("audio")
                    }
                }
                MasterVolume {
                    id: slider
                    visible: !osd.caption
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    symbol: ""
                    showBubble: false
                    onDraggingChanged: if (!dragging && osd.showing) hideTimer.restart()
                }
                GlyphLabel {
                    scope: "volume"
                    visible: !!osd.caption
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    Layout.rightMargin: 6
                    text: osd.caption
                    elide: Text.ElideRight
                    font.family: Theme.sans
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    color: Theme.textColor
                }
            }
        }
    }
}
