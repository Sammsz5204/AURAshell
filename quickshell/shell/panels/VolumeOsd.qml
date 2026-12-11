import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: osd
    required property var modelData
    screen: modelData
    anchors.bottom: true
    margins.bottom: 18
    implicitWidth: 276
    implicitHeight: 50
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-volume"
    property bool showing: false
    visible: !Notices.locked && !Utilities.shot && !Utilities.editing && !Utilities.busy && (showing || fade.running)
    property string caption:""
    property bool initialized:false
    Component.onCompleted:Qt.callLater(()=>initialized=true)
    function feedback(label){if(!initialized || Notices.locked || Utilities.shot || Utilities.currentScreen()!==modelData.name)return;caption=label;showing=true;hideTimer.restart()}
    Connections {target:Utilities;function onFeedback(caption){osd.feedback(caption)}}
    Connections {target:Audio;function onSinkChanged(){if(Audio.sink)osd.feedback("Saída · "+(Audio.sink.description || Audio.sink.name))}}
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
    Rectangle {
        radius: Theme.corner
        color: Theme.surface
        anchors.fill: parent
        opacity: osd.showing ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                id: fade
                duration:Motion.allowed("panels") ? Motion.effectsFast : 0
            }
        }
        transform: Translate {
            y: osd.showing ? 0 : 10
            Behavior on y {
                enabled:Motion.allowed("panels")
                PanelSpring {}
            }
        }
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
