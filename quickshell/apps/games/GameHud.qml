pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import "../../core/GameRules.js" as Rules

PanelWindow {
    id: hud
    required property var owner
    screen: owner.screen
    anchors.top: true
    anchors.left: true
    margins.left: owner.layout.depth[3]+12
    margins.top: owner.layout.depth[0]+12
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aura-game-hud"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}
    implicitWidth: Math.min((screen?.width || 800)-32,stats.implicitWidth+24)
    implicitHeight: 34
    readonly property var keys: Rules.names(Gaming.prefs.metrics)
    property var values: Metrics.sample
    function subscribe() {
        const rates={}
        if (keys.includes("gpu") || keys.includes("gtemp")) rates.gpu=2000
        if (keys.includes("ram")) rates.ram=2000
        if (keys.includes("cpu") || keys.includes("temp")) rates.basic=2000
        Metrics.lease(hud,rates)
    }
    onKeysChanged: subscribe()
    Component.onCompleted: subscribe()
    Component.onDestruction: Metrics.lease(hud,null)
    Connections {
        target: Metrics
        function onUpdated(fields) {
            const copy={}
            for (const k of ["gpu","cpu","temp","gtemp","ramFree"]) copy[k]=k in fields ? fields[k] : hud.values[k]
            hud.values=copy
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Qt.alpha(Theme.low,.94)
        Text {
            id: stats
            anchors.centerIn: parent
            width: Math.min(implicitWidth,parent.width-16)
            elide: Text.ElideRight
            color: Theme.primary
            font.family: Theme.mono
            font.pixelSize: 13
            text: {
                const v=hud.values, list=[]
                for (const key of hud.keys) {
                    if (key==="clock") list.push(Qt.formatTime(clock.date,"hh:mm"))
                    else if (key==="ram" && v.ramFree!=null) list.push("Livre "+(v.ramFree/1024).toFixed(1)+" GiB")
                    else if (["cpu","gpu","temp","gtemp"].includes(key) && v[key]!=null)
                        list.push((key.startsWith("g")?"GPU ":"CPU ")+Math.round(v[key])+(key.endsWith("temp")?"°":"%"))
                }
                return list.join("   ") || "AURA"
            }
        }
    }
}
