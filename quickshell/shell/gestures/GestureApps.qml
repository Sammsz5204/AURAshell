pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import qs.core
import qs.design

Item {
    id:apps
    readonly property var owner:parent.owner
    readonly property bool pins:parent.config.id==="favorites"
    readonly property bool tall:parent.vertical
    readonly property var favorites:LauncherConfig.prefs.favorites
    GridView {
        id:grid
        anchors.fill:parent
        clip:true
        boundsBehavior:Flickable.StopAtBounds
        model:apps.pins?AppCatalog.apps.filter(a=>apps.favorites.includes(a.entry.id)):AppCatalog.apps
        flow:apps.pins&&!apps.tall?GridView.FlowTopToBottom:GridView.FlowLeftToRight
        cellWidth:width/Math.max(1,Math.floor(width/52))
        cellHeight:Math.max(1,Math.min(height,56))
        delegate:AbstractButton {
            id:button
            required property var modelData
            width:grid.cellWidth;height:grid.cellHeight
            Accessible.name:modelData.entry.name
            background:Rectangle {radius:button.down?10:24;color:button.hovered?Theme.high:"transparent"}
            ApplicationIcon {anchors.centerIn:parent;entry:button.modelData.entry;size:Math.min(32,button.width,button.height)}
            SurfaceHint {owner:button;showing:button.hovered;label:button.modelData.entry.name}
            onClicked:if(!Notices.locked){apps.owner.dismiss();modelData.entry.execute()}
        }
    }
    ChoiceButton {
        visible:!grid.count
        anchors.centerIn:parent
        glyph:"󰍉";text:parent.width>=208?"Buscar aplicativos":""
        onClicked:apps.owner.openPanel("launcher")
    }
}
