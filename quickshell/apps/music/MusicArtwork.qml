import qs.core
import qs.design
import QtQuick
import QtQuick.Effects
import M3Shapes

Item {
    id: frame
    readonly property int form: Music.prefs.artShape
    readonly property bool organic: form === 0 || form === 3
    readonly property bool moving: Music.motion && Music.presented && Music.play
    MaterialShape {
        anchors.fill: parent
        shape: frame.form === 1 ? MaterialShape.Square : frame.form === 2 ? MaterialShape.Circle : MaterialShape.Cookie12Sided
        color: MusicPalette.panel
        rotation: frame.moving ? -7 : 6
        Behavior on rotation {
            enabled: Music.motion
            PanelSpring {
                profile: Motion.spatialSlow
            }
        }
    }
    MaterialShape {
        id: maskShape
        anchors.centerIn: parent
        width: art.width
        height: art.height
        shape: frame.form === 3 ? MaterialShape.Clover4Leaf : frame.moving ? MaterialShape.Cookie9Sided : MaterialShape.Cookie12Sided
        color: "white"
        animationDuration: Music.transition
        layer.enabled: frame.organic
        visible: false
    }
    MusicCover {
        id: art
        anchors.centerIn: parent
        width: Math.max(1, Math.floor(parent.width * .935))
        height: width
        item: Music.now
        current: true
        large: true
        radius: frame.organic ? 0 : frame.form === 2 ? width / 2 : width * .12
        layer.enabled: frame.organic
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: maskShape
        }
        scale: frame.moving ? 1 : .956
        Behavior on scale {
            enabled: Music.motion
            PanelSpring {
                epsilon: .002
            }
        }
    }
}
