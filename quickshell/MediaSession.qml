pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Scope {
    id: deck
    property int observers: 0
    readonly property bool watching: observers > 0
    property var mpd: ({})
    property double mpdStamp: 0
    property bool pendingRead: false
    property var selected: undefined
    readonly property var players: Mpris.players.values
    readonly property var player: {
        if (selected === "mpd" && mpd.title)
            return null;
        if (selected && players.includes(selected))
            return selected;
        return players.find(p => p.isPlaying) || (mpd.playing ? null : players[0]) || null;
    }
    readonly property bool available: !!player || !!mpd.title
    readonly property bool playing: player ? player.isPlaying : !!mpd.playing
    readonly property real duration: player ? player.length : mpd.length || 0
    readonly property string title: player ? player.trackTitle || player.identity : mpd.title || ""
    readonly property string artist: player ? player.trackArtist : mpd.artist || ""
    readonly property string art: player ? (player.trackArtUrl || "").toString() : mpd.art || ""
    property real position: 0
    function updatePosition() {
        position = player ? player.position : (mpd.pos || 0) + (mpd.playing ? (Date.now() - mpdStamp) / 1000 : 0);
    }
    function refresh() {
        if (!watching)
            return;
        if (read.running)
            pendingRead = true;
        else
            read.running = true;
    }
    function act(which) {
        if (!["prev", "next", "toggle"].includes(which))
            return;
        if (!player) {
            if (mpd.title)
                Quickshell.execDetached(["mpc", which]);
        } else if (which === "toggle" && player.canTogglePlaying) {
            player.togglePlaying();
        } else if (which === "prev" && player.canGoPrevious) {
            player.previous();
        } else if (which === "next" && player.canGoNext) {
            player.next();
        }
    }
    function chooseSource() {
        const sources = Array.from(players);
        if (mpd.title)
            sources.push("mpd");
        if (sources.length > 1)
            selected = sources[(sources.indexOf(player || "mpd") + 1) % sources.length];
    }
    onPlayerChanged: updatePosition()
    onPlayingChanged: updatePosition()
    onWatchingChanged: if (watching)
        coalesce.restart()
    Component.onCompleted: if (watching)
        coalesce.restart()
    Connections {
        target: deck.player
        function onPositionChanged() {
            deck.updatePosition();
        }
    }
    Process {
        running: deck.watching
        command: ["mpc", "idleloop", "player", "playlist"]
        stdout: SplitParser {
            onRead: coalesce.restart()
        }
    }
    Timer {
        id: coalesce
        interval: 40
        onTriggered: deck.refresh()
    }
    Process {
        id: read
        command: ["python3", Quickshell.shellPath("mpd_snapshot.py"), Quickshell.cacheDir + "/aura-mpd"]
        stdout: StdioCollector {
            onStreamFinished: {
                deck.mpd = JSON.parse(text || "{}");
                deck.mpdStamp = Date.now();
                deck.updatePosition();
            }
        }
        onExited: if (deck.pendingRead) {
            deck.pendingRead = false;
            Qt.callLater(deck.refresh);
        }
    }
    Timer {
        interval: 1000
        repeat: true
        running: deck.watching && deck.playing
        onTriggered: deck.updatePosition()
    }

    function seek(seconds) {
        if (!duration || !Number.isFinite(seconds))
            return;
        seconds = Math.max(0, Math.min(duration, seconds));
        if (player && player.canSeek && player.positionSupported)
            player.position = seconds;
        else if (!player && mpd.title)
            Quickshell.execDetached(["mpc", "seek", String(Math.round(seconds))]);
    }
}
