import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

FluidWindow {
    id: osd
    required property var modelData
    screen: modelData
    surfaceKey:"volume"
    panelWidth:276
    panelHeight:50
    panelRadius:Theme.corner
    panelColor:Theme.surface
    homeX:(sw-panelWidth)/2
    homeY:sh-panelHeight-18
    layerName: "qs-volume"
    property bool showing: false
    requestedVisible: !Gaming.suppress && !Notices.locked && !Utilities.shot && !Utilities.editing && !Utilities.busy && showing && Composition.route("volume",Composition.focused)===modelData?.name
    property string caption:""
    property bool initialized:false
    Component.onCompleted:Qt.callLater(()=>initialized=true)
    function feedback(label){if(!initialized || Notices.locked || Utilities.shot || Composition.route("volume",Utilities.currentScreen())!==modelData?.name)return;caption=label;showing=true;hideTimer.restart()}
    Connections {target:Utilities;function onFeedback(caption){osd.feedback(caption)}}
    // PipeWire announces its current sink when the graph first connects.
    // Leave explicit volume and mute feedback available during the reveal.
    Connections {
        target: Audio
        enabled: !Startup.running
        function onSinkChanged() {
            if (Audio.sink) osd.feedback("Saída · " + (Audio.sink.description || Audio.sink.name))
        }
    }
    Connections {target:Audio.input?.audio || null;function onMutedChanged(){osd.feedback(Audio.input.audio.muted?"Microfone silenciado":"Microfone ativo")}}
    function reveal() {
        caption=""
        if (Audio.available) {
            showing = true;
            hideTimer.restart();
        }
    }
    Connections {
        target: Audio.audio
        enabled: Audio.sink?.ready ?? false
        function onVolumeChanged() {
            osd.reveal();
        }
        function onMutedChanged() {
            osd.reveal();
        }
    }
    Timer {
        id: hideTimer
        interval: 1400
        onTriggered: if (!hover.hovered && !slider.dragging)
            osd.showing = false
    }
    Item {
        parent:osd.viewport
        anchors.fill:parent
        HoverHandler {
            id: hover
            onHoveredChanged: if (!hovered)
                hideTimer.restart()
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 7
            anchors.rightMargin: 13
            spacing: 9
            MasterVolume {
                id: slider
                visible:!osd.caption
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                onDraggingChanged: if (!dragging) hideTimer.restart()
            }
            GlyphLabel {
                scope: "volume"
                Layout.fillWidth:!!osd.caption;Layout.maximumWidth:osd.caption ? 250:83;elide:Text.ElideRight
                text: osd.caption || Audio.percent + "%"
                font.family: Theme.mono
                font.pixelSize: 13
                color: Theme.textColor
            }
        }
    }
}
