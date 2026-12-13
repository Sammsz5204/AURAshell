import QtQuick
import qs.core
import qs.design
import qs.shell.bar

Item {
    id:strip
    readonly property bool tall:parent.owner?.sideways??parent.vertical
    readonly property var output:parent.owner?.screen??null
    readonly property string key:parent.config.id
    readonly property real extent:tall?height:width
    Loader {
        id:icons
        anchors.centerIn:parent
        sourceComponent:strip.key==="spaces"?spaces:strip.key==="tasks"?tasks:tray
    }
    Component {id:spaces;Workspaces {screen:strip.output;vertical:strip.tall;cell:Math.max(22,Math.min(38,(strip.extent-6)/5))}}
    Component {id:tasks;Taskbar {vertical:strip.tall;budget:strip.extent}}
    Component {id:tray;TrayModule {vertical:strip.tall;budget:strip.extent}}
    Text {
        visible:strip.key!=="spaces" && !icons.item?.count
        anchors.centerIn:parent
        text:"—";color:Theme.variant
    }
}
