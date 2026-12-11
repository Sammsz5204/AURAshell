import qs.core
import QtQuick

AuraSlider {
    id: strip
    required property real elapsed
    required property real duration
    signal seek(real seconds)
    style: AuraSlider.Wave
    name: "Posição da faixa"
    from: 0; to: Math.max(0, duration); value: elapsed; step: 5
    continuous: false; showBubble: true
    accent: Theme.tertiary
    remainder: Theme.mix(Theme.tertiaryContainer, Theme.tertiary, .25)
    format: v => Math.floor(v / 60) + ":" + String(Math.floor(v % 60)).padStart(2,"0")
    onAdjusted: next => seek(next)
}
