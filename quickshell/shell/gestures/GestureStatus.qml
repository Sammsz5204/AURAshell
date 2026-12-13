import QtQuick
import Quickshell
import qs.design
import qs.core

Item {
    id:status
    readonly property string key:parent.config.id
    readonly property var owner:parent.owner
    readonly property var cap:parent.config.cap
    readonly property string field:key==="ram"?"memory":key
    readonly property var destination:({jobs:"transfer",alerts:"notices",clock:"clock",weather:"clock"})[key]||"resources"
    DataLease {key:"climates";active:status.key==="weather"}
    Component.onCompleted: if(cap.services.includes("Metrics"))Metrics.lease(status,key==="gpu"?{gpu:2000}:{basic:2000})
    Component.onDestruction: Metrics.lease(status,null)
    Loader {
        id:time
        active:status.key==="clock"
        sourceComponent:SystemClock {precision:SystemClock.Minutes}
    }
    Column {
        width:parent.width;anchors.verticalCenter:parent.verticalCenter
        spacing:4
        Text {
            width:parent.width;horizontalAlignment:Text.AlignHCenter
            color:Theme.secondary;font.family:Theme.mono;font.pixelSize:17;text:status.cap.icon
        }
        Text {
            width:parent.width;horizontalAlignment:Text.AlignHCenter
            color:Theme.textColor;font.family:Theme.sans;font.weight:600
            font.pixelSize:Math.min(28,status.height*.32)
            fontSizeMode:Text.HorizontalFit;minimumPixelSize:10;elide:Text.ElideRight
            text:{
                switch(status.key){
                case "clock":return time.item?Qt.formatTime(time.item.date,"HH:mm"):""
                case "weather":return (LockData.weather.temp??"—")+"°"
                case "gaming":return Gaming.active?"Ativo":"Inativo"
                case "alerts":return Notices.unread
                case "jobs":return Files.progressText||"Sem tarefas"
                default:return (Metrics.sample[status.field]??"—")+(status.key==="temp"?"°":"%")
                }
            }
        }
        Text {
            visible:status.height>90;width:parent.width;horizontalAlignment:Text.AlignHCenter
            text:status.cap.name;color:Theme.variant;elide:Text.ElideRight;font.family:Theme.sans;font.pixelSize:12
        }
    }
    MouseArea {
        anchors.fill:parent
        onClicked:if(status.key==="gaming")Gaming.toggle();else status.owner.openPanel(status.destination)
    }
}
