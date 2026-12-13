import QtQuick
import qs.design
import qs.core

Item {
    id:link
    readonly property var cap:parent.config.cap
    readonly property var owner:parent.owner
    readonly property bool allowed:owner?.host.profile.popups[cap.route]?.style!=="off"
    ChoiceButton {
        anchors.centerIn:parent
        width:Math.min(parent.width,implicitWidth)
        height:Math.min(parent.height,46)
        text:parent.width>172?link.cap.name:""
        glyph:link.cap.icon
        chosen:true
        enabled:link.allowed
        onClicked:link.owner.openPanel(link.cap.route)
        SurfaceHint {owner:parent;showing:parent.hovered;label:link.cap.name+(link.allowed?"":" · desativado na composição")}
    }
}
