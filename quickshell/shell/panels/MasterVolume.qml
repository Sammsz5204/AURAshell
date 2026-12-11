import qs.core
import qs.design
import qs.shell.bar
import QtQuick

AuraSlider {
    name: "Volume geral"
    showBubble:true
    value: Math.min(1, Audio.value)
    enabled: Audio.available
    symbol: Audio.icon
    accent: Audio.muted ? Theme.variant : Theme.primary
    onAdjusted: next => Audio.setVolume(next)
    onHandleTapped: Audio.toggleMute()
}
