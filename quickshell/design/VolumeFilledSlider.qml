import qs.core
import QtQuick

FilledSlider {
    vertical: true
    property bool muted: Audio.muted
    value: Math.min(1, Audio.value)
    icon: Audio.icon
    onMoved: v => Audio.setVolume(v)
    onHandleClicked: Audio.toggleMute()
    onWheelStep: direction => Audio.step(direction)
}
