pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Scope {
    id: deck
    readonly property var artColors: new Map()
    property int observers: 0
    readonly property bool watching: observers > 0
    readonly property var mpd: Music.now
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
    readonly property string art: player ? (player.trackArtUrl || "").toString() : Music.cover
    property real position: 0
    function updatePosition() {
        position = player ? player.position : Math.min(duration,(mpd.elapsed || 0) + (mpd.playing ? (Date.now() - Music.stamp) / 1000 : 0));
    }
    function act(which) {
        if (!["prev", "next", "toggle"].includes(which))
            return;
        if (!player) {
            if (Music.online) Music.send(which);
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
    onPlayerChanged: if (watching) updatePosition()
    onPlayingChanged: if (watching) updatePosition()
    onWatchingChanged: if (watching) updatePosition()
    onMpdChanged: if (watching) updatePosition()
    Connections {
        target: deck.watching ? deck.player : null
        function onPositionChanged() {
            deck.updatePosition();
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
            Music.seek(seconds);
    }
}
