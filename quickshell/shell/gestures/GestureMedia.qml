pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.design

Item {
    id:media
    readonly property string key:parent.config.id
    readonly property var owner:parent.owner
    readonly property bool grouped: key==="player"&&parent.config.preceding.includes("track")
    readonly property bool tall:parent.vertical
    Loader {
        anchors.fill:parent
        sourceComponent:media.key==="spectrum"?spectrum:media.key==="queue"?queue:player
    }
    Component {
        id:spectrum
        SpectrumBars {
            DataLease {active:true;key:"spectra"}
            sample:LockData.bars;animateLevels:MediaSession.playing
        }
    }
    Component {
        id:queue
        ListView {
            id:list
            clip:true;spacing:4
            model:Music.queue
            Component.onCompleted:Music.queueReaders++
            Component.onDestruction:Music.queueReaders--
            Text {visible:!list.count;anchors.centerIn:parent;text:"Fila vazia";font.family:Theme.sans;color:Theme.variant}
            delegate:ChoiceButton {
                required property var modelData
                width:list.width
                clip:true
                text:modelData.title.slice(0,Math.max(1,(width-48)/9))
                chosen:Music.now.qid===modelData.qid
                onClicked:Music.transport("qplay",{id:modelData.qid})
            }
        }
    }
    Component {
        id:player
        GridLayout {
            columns:media.tall?1:2
            rowSpacing:3;columnSpacing:10
            MediaWatch {active:media.key==="player"}
            Rectangle {
                visible:!media.grouped
                Layout.preferredWidth:Math.min(60,media.height-8,media.width-8)
                Layout.preferredHeight:Layout.preferredWidth
                Layout.alignment:Qt.AlignCenter
                radius:18
                color:Theme.tertiaryContainer
                Image {
                    id:art
                    anchors.fill:parent
                    source:MediaSession.art
                    asynchronous:true;sourceSize:Qt.size(96,96)
                    fillMode:Image.PreserveAspectCrop
                }
                Text {visible:art.status!==Image.Ready;anchors.centerIn:parent;font.family:Theme.mono;font.pixelSize:24;color:Theme.tertiary;text:"󰎈"}
                MouseArea {anchors.fill:parent;onClicked:media.owner.openPanel("media")}
            }
            ColumnLayout {
                visible:!media.grouped
                spacing:1;Layout.fillWidth:true;Layout.minimumWidth:0
                Text {
                    Layout.fillWidth:true;elide:Text.ElideRight
                    text:MediaSession.title||"Sem reprodução";color:Theme.textColor
                    font.family:Theme.sans;font.weight:600;font.pixelSize:15
                }
                Text {
                    Layout.fillWidth:true;elide:Text.ElideRight
                    text:MediaSession.artist;color:Theme.variant;font.family:Theme.sans;font.pixelSize:12
                }
            }
            GridLayout {
                visible:media.key==="player";Layout.columnSpan:media.tall?1:2
                Layout.alignment:Qt.AlignCenter
                columns:media.width<120?1:3;rowSpacing:2
                IconButton {glyph:"󰒮";hint:"Anterior";onClicked:MediaSession.act("prev")}
                IconButton {
                    active:true;hint:"Reprodução"
                    contentItem:PlaybackGlyph {playing:MediaSession.playing;ink:Theme.primaryInk}
                    onClicked:MediaSession.act("toggle")
                }
                IconButton {glyph:"󰒭";hint:"Próxima";onClicked:MediaSession.act("next")}
            }
            SeekStrip {
                visible:media.key==="player" && (media.grouped||media.height>117)
                Layout.columnSpan:media.tall?1:2;Layout.fillWidth:true;Layout.preferredHeight:24
                elapsed:visible?MediaSession.position:0;duration:MediaSession.duration
                onSeek:seconds=>MediaSession.seek(seconds)
            }
        }
    }
}
