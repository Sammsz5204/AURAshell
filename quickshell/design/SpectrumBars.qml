pragma ComponentBehavior: Bound
import qs.core
import QtQuick

Item {
    id: bars

    property int style: prefs.style
    property color ink: Theme.primary
    property var sample: []
    property bool animateLevels: false
    readonly property var prefs: DesktopPrefs.values.audio
    readonly property var demo: [12, 35, 65, 84, 54, 38, 80, 97, 68, 49, 29, 13]
    readonly property bool smoothing: visible && animateLevels && prefs.smooth && !Motion.reduced
    readonly property real gap: Math.min(prefs.spacing, width / (2 * prefs.bars))
    readonly property real slot: Math.max(0, (width - gap * (prefs.bars - 1)) / prefs.bars)

    Repeater {
        id:columns
        model: bars.prefs.bars
        Rectangle {
            id: column
            required property int index
            readonly property real position: index / Math.max(1, bars.prefs.bars - 1)
            readonly property real band: bars.prefs.mirror ? Math.abs(2 * position - 1) : position
            readonly property int bin: Math.round(band * (bars.sample.length - 1))
            property real level: Math.max(0, Math.min(100, (bars.sample[bin] || 0) * bars.prefs.sensitivity / 100))

            // Qt retargets from the current level and uses elapsed time on its animation driver.
            Behavior on level {
                id: envelope
                enabled: bars.smoothing
                NumberAnimation {
                    duration: envelope.targetValue > column.level ? bars.prefs.attack : bars.prefs.decay
                    easing.type: Easing.OutCubic
                }
            }
            width: bars.slot * bars.prefs.thickness / 100
            x: index * (bars.slot + bars.gap) + (bars.slot - width) / 2
            height: bars.style===3 ? Math.min(width,bars.height) : bars.style===4 ? Math.min(bars.height,Math.max(3,width*.8)) : Math.min(bars.height, Math.max(3, bars.height * level / 100))
            opacity:bars.style===3 ? .25+.75*level/100 : 1
            y:bars.style>=3 ? (bars.height-height)*(1-level/100) : bars.style === 1 ? bars.height - height : (bars.height - height) / 2
            radius: bars.style === 2 ? Math.min(1, height / 2) : Math.min(width, height) * bars.prefs.rounding / 200
            visible:bars.style!==4
            onLevelChanged:if(bars.style===4)wave.requestPaint()
            color: bars.ink
        }
    }
    Canvas {
        id:wave
        anchors.fill:parent
        visible:bars.style===4
        property color ink:bars.ink
        onInkChanged:if(visible)requestPaint()
        onVisibleChanged:if(visible)requestPaint()
        onPaint:{
            const c=getContext("2d");c.reset()
            const thick=Math.max(2,Math.min(height*.22,bars.slot*.7))
            c.lineWidth=thick;c.strokeStyle=ink;c.lineCap="round";c.lineJoin="round";c.beginPath()
            for(let i=0;i<columns.count;++i){
                const bar=columns.itemAt(i)
                if(!bar)continue
                const x=bar.x+bar.width/2,y=height/2+(i%2?1:-1)*(height-thick)*bar.level/200
                if(!i)c.moveTo(x,y);else c.lineTo(x,y)
            }
            c.stroke()
        }
    }
}
