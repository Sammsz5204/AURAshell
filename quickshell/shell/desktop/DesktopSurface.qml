import qs.core
import qs.design
import QtQuick
import Quickshell
import QtQuick.Layouts
import Quickshell.Wayland

PanelWindow {
    id: window
    required property var modelData
    readonly property bool editing:!!DesktopLayouts.editing
    readonly property var foreground:ToplevelManager.activeToplevel
    readonly property bool covered:!!foreground?.fullscreen && foreground.screens.includes(screen)
    visible:editing || (!covered && !(Gaming.active && Gaming.prefs.widgets))
    screen:modelData
    color:"transparent"
    anchors {left:true;top:true;right:true;bottom:true}
    exclusionMode:ExclusionMode.Normal
    WlrLayershell.layer:editing ? WlrLayer.Overlay : WlrLayer.Bottom
    WlrLayershell.namespace:"aura-desktop-widgets"
    WlrLayershell.keyboardFocus:WlrKeyboardFocus.None
    mask:Region {id:interactive;item:window.editing ? canvas : null}
    DesktopCanvas {
        id:canvas
        opacity: Startup.widgetOpacity
        visible:window.visible
        anchors.fill:parent
        layout:DesktopLayouts.editing || DesktopLayouts.layout
        editing:window.editing
        guides:editing && layout.snap
        selected:DesktopLayouts.selectedWidget
        onSelect:id=>DesktopLayouts.selectedWidget=id
        onPlace:(id,x,y,w,h)=>DesktopLayouts.place(id,x,y,w,h)
        monitorName:window.screen?.name || ""
        inputRegion:interactive
    }
    Rectangle {
        visible:window.editing
        anchors.horizontalCenter:parent.horizontalCenter
        anchors.top:parent.top;anchors.topMargin:12
        width:actions.implicitWidth+18;height:46;radius:23;color:Theme.low
        RowLayout {
            id:actions;anchors.centerIn:parent
            RoleLabel {text:DesktopLayouts.feedback || "Posicionar widgets";scope:"widgets";role:"title"}
            ChoiceButton {text:"Cancelar";enabled:!DesktopLayouts.pending;onClicked:DesktopLayouts.editing=null}
            ChoiceButton {text:"Aplicar";chosen:true;enabled:!DesktopLayouts.pending;onClicked:DesktopLayouts.applyEdit()}
        }
    }
}
