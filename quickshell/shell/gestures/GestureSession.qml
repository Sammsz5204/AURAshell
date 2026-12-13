pragma ComponentBehavior: Bound
import QtQuick
import qs.core
import qs.design
import Quickshell
import "../../core/GestureOsd.js" as Osd

Item {
    id: row
    readonly property bool vertical:parent.owner?.sideways??parent.vertical
    readonly property bool preview:parent.preview
    readonly property var strip:parent.config.strip
    readonly property var boxes:Osd.layout(strip,vertical,width,height,parent.buttonLimit)
    property string armed:""
    onStripChanged:armed=""
    Timer {id:clear;interval:3000;onTriggered:row.armed=""}
    Repeater {
        model:row.strip.slots
        Loader {
            id: slot
            required property int index
            required property var modelData
            readonly property var entry:modelData.button
            readonly property var box:row.boxes[index]
            x:box?.x??0;y:box?.y??0
            width:box?.width??0;height:box?.height??0
            sourceComponent:entry.id==="image"?picture:control

            Component {
                id: control
                IconButton {
                    readonly property var powerAction:SystemPanelModules.byId(slot.entry.id)
                    readonly property bool confirm:row.armed===slot.entry.id
                    readonly property bool danger:slot.entry.id==="poweroff"
                    glyph:confirm?"󰄬":powerAction.icon
                    hint:confirm?"Confirmar · "+powerAction.label:powerAction.label
                    ink:confirm||danger?Theme.error:Theme.textColor
                    background:Rectangle {
                        color:parent.confirm?Theme.errorContainer:parent.hovered?Theme.high:parent.danger?Theme.errorContainer:Theme.surface
                        radius:parent.down?8:parent.hovered?14:width/2
                        Behavior on radius {PanelSpring {}}
                    }
                    onClicked:{
                        if(row.preview||Notices.locked)return
                        if(!confirm){row.armed=slot.entry.id;clear.restart();return}
                        row.armed=""
                        Quickshell.execDetached(powerAction.cmd)
                    }
                }
            }
            Component {
                id: picture
                Item {
                    Rectangle {
                        anchors.fill:parent
                        visible:!!slot.entry.background
                        radius:Math.min(width,height)/2
                        color:Theme.surface
                    }
                    // Read a bounded first frame for the still option and Studio.
                    // QMovie stretches to sourceSize, so give it the fitted
                    // image dimensions, never the arbitrary slot aspect ratio.
                    Image {
                        id: poster
                        anchors.fill:parent
                        source:slot.entry.source
                        sourceSize:Qt.size(slot.modelData.width,slot.modelData.height)
                        fillMode:Image.PreserveAspectFit
                        asynchronous:true
                        cache:false
                        visible:movie.item?.status!==Image.Ready
                    }
                    Loader {
                        id: movie
                        anchors.fill:parent
                        active:!row.preview && slot.entry.animate!==false && /\.gif$/i.test(slot.entry.source)
                            && poster.status===Image.Ready
                        sourceComponent:AnimatedImage {
                            source:slot.entry.source
                            sourceSize:Qt.size(poster.implicitWidth,poster.implicitHeight)
                            fillMode:Image.PreserveAspectFit
                            cache:false
                            paused:!visible || !row.parent.owner?.showingSurface || !Window.window?.visible
                        }
                    }
                }
            }
        }
    }
}
