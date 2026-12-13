pragma ComponentBehavior: Bound
import QtQuick
import qs.core

Item {
    id: content
    required property var owner
    property bool preview:false
    // Also applies while the outgoing slot is resizing during a handoff.
    clip:true
    Repeater {
        model:content.owner.plan.stages.length
        Loader {
            id: part
            required property int index
            readonly property var stage:content.owner.plan.stages[index]
            readonly property var placement:content.owner.frame.parts[index]
            readonly property var rect:placement?.view
            x:rect?.x??0;y:rect?.y??0;width:rect?.w??0;height:rect?.h??0
            clip:true
            opacity:placement?.opacity??0
            active:opacity>0
            enabled:opacity>.94 && !content.owner.controller.dragging && !content.preview
            sourceComponent:Item {
                Repeater {
                    model:part.stage?.items??[]
                    Item {
                        id: cell
                        required property var modelData
                        required property int index
                        readonly property var rect:part.placement?.cells?.[index]
                        x:rect?.x??0;y:rect?.y??0;width:rect?.w??0;height:rect?.h??0
                        clip:true
                        visible:width>0 && height>0
                        // The viewport clips paint and pointer delivery. Only the
                        // backing control keeps its intrinsic size during reveal.
                        Rectangle {
                            x:cell.rect?.dx??0;y:cell.rect?.dy??0
                            width:cell.rect?.width??0;height:cell.rect?.height??0
                            radius:Math.min(width/2,height/2,cell.modelData.radius*(part.placement?.scale??1))
                            // Bare text and media need a visible extent in a mixed stack.
                            readonly property bool bare:["GestureStatus","GestureMedia","GestureBar"].includes(cell.modelData.cap.component)
                            color:cell.modelData.tone!=="inherit" ? Theme[cell.modelData.tone]
                                : bare && module.progressive && !content.preview ? Qt.alpha(Theme.textColor,.048) : "transparent"
                            Loader {
                                id:module
                                anchors.fill:parent
                                // Keep artwork and text off the corners. Give narrow
                                // controls the full cell before sacrificing hit area.
                                anchors.margins:parent.bare && progressive && !content.preview
                                    ? Math.max(0,Math.min(6,(Math.min(parent.width,parent.height)-64)/2)) : 0
                                readonly property var owner:content.owner
                                readonly property var config:cell.modelData
                                readonly property bool preview:content.preview
                                readonly property bool vertical:height>width
                                readonly property bool progressive:owner?.spec?.sizing!=="uniform"
                                readonly property real crossSize:owner?.sideways?width:height
                                readonly property real trackWidth:Math.max(0,Math.min(crossSize-6,
                                    progressive?Math.max(38,Math.min(58,crossSize-18)):38))
                                readonly property real buttonLimit:progressive?58:46
                                source: (preview && config.id!=="session"?"GesturePreview":config.cap.component)+".qml"
                            }
                        }
                    }
                }
            }
        }
    }
}
