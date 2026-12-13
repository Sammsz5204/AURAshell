import QtQuick
import qs.core
import qs.design

Item {
    id: slider
    readonly property bool mic:parent.config.id==="mic"
    readonly property var audio:mic?Audio.input?.audio:Audio.audio
    readonly property bool vertical:parent.owner?.sideways??parent.vertical
    readonly property real level:Math.min(1,audio?.volume||0)
    readonly property real span:vertical?height:width
    readonly property real pos:Math.min(4,span/2)+level*Math.max(0,span-8)
    readonly property real thickness:parent.trackWidth
    readonly property color accent:audio?.muted?Theme.variant:mic?Theme.tertiary:Theme.primary
    function setLevel(x,y) {
        if(!audio)return
        const v=Math.max(0,Math.min(1,((vertical?height-y:x)-4)/Math.max(1,span-8)))
        if(mic)audio.volume=v
        else Audio.setVolume(v)
    }
    // The track runs along the edge. Do not write volume on press: a normal
    // pull belongs to the surface until a tangential gesture wins.
    Item {
        anchors.centerIn:parent
        width:slider.vertical?slider.thickness:parent.width
        height:slider.vertical?parent.height:slider.thickness
        Rectangle {
            width:slider.vertical?parent.width:Math.max(0,slider.pos-6)
            height:slider.vertical?Math.max(0,slider.pos-6):parent.height
            x:slider.vertical?(parent.width-width)/2:0
            y:slider.vertical?parent.height-height:(parent.height-height)/2
            topLeftRadius:slider.vertical?3:15;bottomLeftRadius:15
            topRightRadius:3;bottomRightRadius:slider.vertical?15:3
            color:slider.accent
        }
        Rectangle {
            width:slider.vertical?parent.width:Math.max(0,parent.width-slider.pos-6)
            height:slider.vertical?Math.max(0,parent.height-slider.pos-6):parent.height
            x:slider.vertical?0:slider.pos+6
            topLeftRadius:slider.vertical?15:3;topRightRadius:15
            bottomLeftRadius:3;bottomRightRadius:slider.vertical?3:15
            color:Theme.high
        }
        Rectangle {
            width:slider.vertical?parent.width+6:4
            height:slider.vertical?4:parent.height+6
            x:slider.vertical?-3:slider.pos-2
            y:slider.vertical?parent.height-slider.pos-2:-3
            radius:2;color:slider.accent
        }
        Text {
            visible:slider.pos>42||slider.pos<6
            width:38;height:38
            x:slider.vertical?(parent.width-width)/2:0
            y:slider.vertical?parent.height-height:(parent.height-height)/2
            horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter
            text:area.adjust?Math.round(slider.level*100):slider.mic?(slider.audio?.muted?"󰍭":"󰍬"):Audio.icon
            font.family:Theme.mono;font.pixelSize:area.adjust?13:19
            color:slider.pos<6?Theme.textColor:Theme.primaryInk
        }
    }
    MouseArea {
        id:area
        anchors.fill:parent
        property real start:0
        property bool adjust:false
        preventStealing:adjust
        onPressed:m=>{adjust=false;start=slider.vertical?m.y:m.x}
        onPositionChanged:m=>{
            if(!pressed)return
            if(Math.abs((slider.vertical?m.y:m.x)-start)>5)adjust=true
            if(adjust)slider.setLevel(m.x,m.y)
        }
        onCanceled:adjust=false
        onReleased:m=>{
            if(!adjust && slider.audio) {
                if((slider.vertical?height-m.y:m.x)<38)slider.audio.muted=!slider.audio.muted
                else slider.setLevel(m.x,m.y)
            }
            adjust=false
        }
    }
}
