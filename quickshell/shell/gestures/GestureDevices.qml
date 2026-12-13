pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell.Services.Pipewire
import qs.design
import qs.core

Item {
    id:devices
    readonly property bool tall:parent.vertical
    ListView {
        id:rows
        anchors.centerIn:parent
        width:parent.width
        height:devices.tall?Math.min(parent.height,Math.max(1,contentHeight)):parent.height
        orientation:devices.tall?ListView.Vertical:ListView.Horizontal
        clip:true
        spacing:5
        boundsBehavior:Flickable.StopAtBounds
        model:Pipewire.nodes.values.filter(n=>n.isSink&&!n.isStream&&n.audio)
        delegate:AbstractButton {
            id:option
            required property var modelData
            width:devices.tall?rows.width:Math.min(rows.width,Math.max(94,rows.width/rows.count-5))
            height:devices.tall?Math.min(devices.height,98):rows.height
            readonly property bool selected:modelData===Audio.sink
            readonly property string title:modelData.description||modelData.name
            Accessible.name:title
            background:Rectangle {
                color:Theme.stateLayer(option.selected?Theme.secondaryContainer:Theme.surface,Theme.textColor,option.hovered,option.down)
                radius:option.down?12:24
            }
            Column {
                anchors.centerIn:parent;width:parent.width-10;spacing:6
                Text {
                    anchors.horizontalCenter:parent.horizontalCenter;font.family:Theme.mono;font.pixelSize:22
                    color:option.selected?Theme.secondary:Theme.variant;text:"󰓃"
                }
                Text {
                    visible:option.height>52
                    text:option.title;width:parent.width;color:Theme.textColor
                    horizontalAlignment:Text.AlignHCenter;font.family:Theme.sans;font.pixelSize:12
                    wrapMode:Text.Wrap;maximumLineCount:option.height>76?2:1;elide:Text.ElideRight
                }
            }
            SurfaceHint {owner:option;showing:option.hovered;label:option.title}
            onClicked:Pipewire.preferredDefaultAudioSink=modelData
        }
    }
    Text {visible:!rows.count;anchors.centerIn:parent;text:"󰖁";color:Theme.variant;font.family:Theme.mono}
}
