pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

QtObject {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var input: Pipewire.defaultAudioSource
    readonly property var audio: sink?.audio ?? null
    readonly property PwObjectTracker tracker: PwObjectTracker {
        objects: [root.sink,root.input].filter(v=>!!v)
    }
    readonly property bool available: audio !== null
    readonly property real value: audio?.volume ?? 0
    readonly property bool muted: audio?.muted ?? false
    readonly property int percent: Math.round(value * 100)
    readonly property string icon: !available || muted ? "󰖁" : value < 0.2 ? "󰕿" : value < 0.5 ? "󰖀" : "󰕾"

    function setVolume(v) {
        if (audio)
            audio.volume = Math.max(0, Math.min(1, v));
    }
    function step(direction) {
        setVolume(value + 0.02 * direction);
    }
    function openMixer() {
        Quickshell.execDetached([DesktopEntries.byId("com.github.wwmm.easyeffects") ? "easyeffects" : "pavucontrol"])
    }
    function toggleMute() {
        if (audio)
            audio.muted = !audio.muted;
    }
}
