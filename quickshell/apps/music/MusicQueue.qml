pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ListView {
    id: queue
    clip: true
    spacing: 3
    boundsBehavior: Flickable.StopAtBounds
    model: songs
    ScrollBar.vertical: ScrollBar {}
    // Reconcile MPD song IDs, retaining delegates and the scroll position on edits.
    ListModel {
        id: songs
    }
    function sync() {
        const rows = Music.queue;
        for (let i = 0; i < rows.length; ++i) {
            if (songs.get(i)?.qid === rows[i].qid) {
                songs.set(i, rows[i]);
                continue;
            }
            if (i + 1 < songs.count && songs.get(i + 1).qid === rows[i].qid) {
                if (rows[i + 1]?.qid === songs.get(i).qid)
                    songs.move(i + 1, i, 1);
                else
                    songs.remove(i);
                songs.set(i, rows[i]);
            } else
                songs.insert(i, rows[i]);
        }
        if (songs.count > rows.length)
            songs.remove(rows.length, songs.count - rows.length);
        loading = false;
    }
    Connections {
        target: Music
        function onQueueChanged() {
            queue.sync();
        }
    }
    Component.onCompleted: sync()
    move: Transition {
        NumberAnimation {
            properties: "y"
            duration: Music.transition
            easing.type: Easing.OutCubic
        }
    }
    displaced: Transition {
        NumberAnimation {
            properties: "y"
            duration: Music.transition
            easing.type: Easing.OutCubic
        }
    }
    property bool loading: false
    onContentYChanged: if (contentY + height > contentHeight - 240 && count && count < Music.now.total && !loading) {
        loading = true;
        Music.send("queue", {
            offset: count
        });
    }
    MusicLabel {
        anchors.centerIn: parent
        visible: !queue.count
        text: "Fila vazia"
        color: MusicPalette.sub
    }
    delegate: AbstractButton {
        id: track
        required property var model
        readonly property var modelData: model
        required property int index
        readonly property bool active: Music.now.qid === modelData.qid
        width: queue.width - 9
        height: 60
        Accessible.name: "Tocar " + modelData.title
        hoverEnabled: true
        onClicked: Music.transport("qplay", {
            id: modelData.qid
        })
        background: SegmentFace {
            first: track.index === 0
            last: track.index === queue.count - 1
            vertical: true
            selected: track.active
            pressed: track.down
            color: Theme.stateLayer(track.active ? MusicPalette.panel : MusicPalette.base, MusicPalette.ink, track.hovered || track.visualFocus, track.down)
        }
        contentItem: RowLayout {
            spacing: 3
            MusicCover {
                Layout.leftMargin: 7
                Layout.preferredWidth: 43
                Layout.preferredHeight: 43
                item: track.modelData
            }
            ColumnLayout {
                Layout.leftMargin: 5
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 1
                MusicLabel {
                    Layout.fillWidth: true
                    text: track.modelData.title
                    color: track.active ? MusicPalette.accent : MusicPalette.ink
                }
                MusicLabel {
                    Layout.fillWidth: true
                    text: track.modelData.artist || Music.time(track.modelData.length)
                    color: MusicPalette.sub
                    font.pixelSize: 12
                }
            }
            MusicButton {
                flat: true
                implicitWidth: 31
                glyph: "↑"
                hint: "Mover acima"
                enabled: track.index > 0
                onClicked: Music.send("qmove", {
                    id: track.modelData.qid,
                    delta: -1
                })
            }
            MusicButton {
                flat: true
                implicitWidth: 31
                glyph: "↓"
                hint: "Mover abaixo"
                enabled: track.index < Music.now.total - 1
                onClicked: Music.send("qmove", {
                    id: track.modelData.qid,
                    delta: 1
                })
            }
            MusicButton {
                flat: true
                implicitWidth: 31
                glyph: "×"
                hint: "Remover da fila"
                onClicked: Music.send("qremove", {
                    id: track.modelData.qid
                })
            }
        }
    }
}
