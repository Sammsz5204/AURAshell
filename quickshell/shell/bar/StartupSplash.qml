import qs.core
import QtQuick
import M3Shapes

// Run the startup morph inside the interactive launcher button. This reuses
// the bar's scene graph and never maps a full-screen overlay at login.
MaterialShape {
    id: mark
    required property bool starting
    required property int restingShape
    signal finished
    property int introShape: MaterialShape.Cookie9Sided
    shape: starting ? introShape : restingShape
    color: Theme.primary
    animationDuration: Motion.effectsDefault
    SequentialAnimation {
        running: mark.starting
        PauseAnimation {
            duration: Motion.duration(180)
        }
        ScriptAction {
            script: mark.introShape = MaterialShape.Clover4Leaf
        }
        PauseAnimation {
            duration: Motion.duration(220)
        }
        ScriptAction {
            script: mark.finished()
        }
    }
}
