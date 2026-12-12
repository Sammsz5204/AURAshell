pragma Singleton
import QtQuick
import Quickshell

Scope {
    id: boot
    property var settings: null
    property string reason: ""
    property bool waiting: false
    property bool desktopLoaded: false
    property real progress: 1
    readonly property bool running: waiting || reveal.running
    readonly property bool ready: waiting && desktopLoaded && Quickshell.screens.length > 0
        && Quickshell.screens.every(s => Composition.hosts[s.name]?.startupReady)
    readonly property real barOpacity: running && settings.barsEnter && Motion.allowed("panels")
        ? Math.max(.01, Math.min(1, progress * 1.18)) : 1
    readonly property real widgetOpacity: running && settings.widgetsEnter && Motion.allowed("widgets")
        ? Math.max(.01, (progress - .12) / .88) : 1

    function begin(event) {
        reason = event
        const prefs = DesktopPrefs.startupSettings()
        if (!prefs.enabled || !prefs[event] || Notices.locked || (Motion.reduced && prefs.skipReduced))
            return
        settings = prefs
        progress = 0
        waiting = true
    }
    function enter() {
        if (!ready) return
        if (!settings.reveal || Motion.reduced || Notices.locked) {
            finish()
            return
        }
        reveal.start()
        waiting = false
    }
    function finish() {
        reveal.stop()
        waiting = false
        progress = 1
    }
    onReadyChanged: if (ready) Qt.callLater(enter)
    Connections {
        target: boot.running ? Notices : null
        function onLockedChanged() { if (Notices.locked) boot.finish() }
    }
    NumberAnimation {
        id: reveal
        target: boot
        property: "progress"
        from: 0
        to: 1
        duration: Motion.medium2
        easing.type: Easing.InOutCubic
    }
    Timer {
        running: boot.waiting
        interval: 5000
        onTriggered: {
            console.warn("AURA startup: desktop frame timeout")
            boot.finish()
        }
    }
}
