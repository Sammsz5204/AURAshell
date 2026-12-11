pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: lyrics
    readonly property bool synced: Music.lyrics.length > 0 && Music.lyrics[0].at >= 0
    readonly property int current: {
        if (!synced)
            return -1;
        let low = 0, high = Music.lyrics.length;
        while (low < high) {
            const mid = (low + high) >> 1;
            if (Music.lyrics[mid].at <= Music.position)
                low = mid + 1;
            else
                high = mid;
        }
        return low - 1;
    }
    MusicLabel {
        Layout.fillWidth: true
        Layout.leftMargin: 9
        text: Music.lyricsSource || "Sem letra"
        font.pixelSize: 13
        color: MusicPalette.sub
    }
    ListView {
        id: lines
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        clip: true
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: Music.lyrics
        currentIndex: lyrics.current
        preferredHighlightBegin: height * .38
        preferredHighlightEnd: height * .58
        highlightRangeMode: ListView.ApplyRange
        highlightMoveDuration: Music.transition
        highlightMoveVelocity: -1
        ScrollBar.vertical: ScrollBar {}
        delegate: AbstractButton {
            id: line
            required property var modelData
            required property int index
            width: lines.width - 14
            enabled: lyrics.synced
            hoverEnabled: true
            Accessible.name: modelData.text
            padding: 9
            onClicked: Music.seek(modelData.at)
            background: Rectangle {
                color: line.hovered ? MusicPalette.raised : "transparent"
                radius: 14
            }
            contentItem: MusicLabel {
                text: line.modelData.text
                wrapMode: Text.Wrap
                font.pixelSize: Math.max(18, Math.min(30, lines.width * .06))
                font.weight: Font.Bold
                color: !lyrics.synced ? MusicPalette.ink : line.index === lyrics.current ? MusicPalette.accent : MusicPalette.sub
                opacity: !lyrics.synced || line.index === lyrics.current ? 1 : .62
                Behavior on opacity {
                    NumberAnimation {
                        duration: Music.transition
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: Music.transition
                    }
                }
            }
        }
    }
    MusicButton {
        visible: !Music.lyrics.length && !!Music.uri
        text: Music.prefs.onlineLyrics ? "Tentar de novo" : "Configurar letras"
        onClicked: if (Music.prefs.onlineLyrics)
            Music.loadLyrics()
        else
            Music.navigate("settings")
    }
}
