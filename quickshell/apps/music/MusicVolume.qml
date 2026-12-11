import qs.core
import qs.design
import qs.shell.bar
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: control
    property int previous: 50
    readonly property bool system: (Music.now.volume ?? -1) < 0
    readonly property int level: system ? Audio.percent : Music.now.volume
    function adjust(value) {
        if (system)
            Audio.setVolume(value / 100);
        else
            Music.send("volume", {
                value: Math.round(value)
            });
    }
    MusicButton {
        flat: true
        glyph: control.system ? Audio.icon : control.level > 0 ? "󰕾" : "󰖁"
        hint: control.system ? "Silenciar sistema" : "Silenciar MPD"
        onClicked: {
            if (control.system)
                Audio.toggleMute();
            else if (control.level) {
                control.previous = control.level;
                control.adjust(0);
            } else
                control.adjust(control.previous);
        }
    }
    AuraSlider {
        Layout.fillWidth: true
        Layout.minimumWidth: 70
        Layout.preferredHeight: 26
        style: AuraSlider.Thin
        name: control.system ? "Volume do sistema" : "Volume MPD"
        value: control.level / 100
        showBubble: true
        accent: MusicPalette.accent
        remainder: MusicPalette.raised
        onAdjusted: next => {
            pending.value = next * 100;
            pending.restart();
        }
        Timer {
            id: pending
            property real value
            interval: 45
            onTriggered: control.adjust(value)
        }
    }
}
