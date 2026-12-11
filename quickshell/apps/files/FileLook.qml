pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: look
    required property var desk
    readonly property var file: Files.detail
    property real zoom: 1
    property bool metadata: Files.prefs.autoPreview && width >= 760
    onFileChanged: zoom = 1
    color: Theme.low
    radius: Theme.desktopCorner
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            FileButton {
                glyph: "‹"
                hint: "Anterior"
                enabled: !!Files.current.rows.length
                onClicked: look.desk.previewStep(-1)
            }
            FileButton {
                glyph: "›"
                hint: "Próximo"
                enabled: !!Files.current.rows.length
                onClicked: look.desk.previewStep(1)
            }
            FileLabel {
                Layout.fillWidth: true
                text: look.file?.name || "Visualização"
                font.pixelSize: 18
                font.weight: Font.Bold
            }
            FileButton {
                visible: !!look.file?.preview
                glyph: "−"
                hint: "Reduzir"
                onClicked: look.zoom = Math.max(.5, look.zoom / 1.3)
            }
            FileButton {
                visible: !!look.file?.preview
                glyph: "+"
                hint: "Ampliar"
                onClicked: look.zoom = Math.min(5, look.zoom * 1.3)
            }
            FileButton {
                glyph: "󰋼"
                hint: "Detalhes"
                selected: look.metadata
                onClicked: look.metadata = !look.metadata
            }
            FileButton {
                glyph: "×"
                hint: "Fechar prévia"
                onClicked: {
                    Files.dismiss();
                    look.desk.focusDesk();
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            Rectangle {
                visible: !look.metadata || look.width >= 640
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                radius: 24
                color: Theme.surface
                Flickable {
                    id: canvas
                    anchors.fill: parent
                    anchors.margins: 13
                    clip: true
                    contentWidth: look.file?.preview ? width * look.zoom : width
                    contentHeight: look.file?.preview ? height * look.zoom : Math.max(height, plain.implicitHeight)
                    Image {
                        source: look.file?.preview || ""
                        width: canvas.contentWidth
                        height: canvas.contentHeight
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }
                    FileLabel {
                        id: plain
                        width: canvas.width
                        text: (look.file?.text || "") + (look.file?.truncated ? "\n…" : "")
                        wrapMode: Text.WrapAnywhere
                        elide: Text.ElideNone
                        font.family: Theme.mono
                    }
                    ScrollBar.vertical: ScrollBar {}
                    ScrollBar.horizontal: ScrollBar {}
                }
                ColumnLayout {
                    width: parent.width - 24
                    anchors.centerIn: parent
                    visible: !look.file?.preview && !look.file?.text
                    FileIcon {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 105
                        item: look.file
                    }
                    FileLabel {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: look.file?.media || look.file?.mime || ""
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                    }
                    FileButton {
                        Layout.alignment: Qt.AlignHCenter
                        visible: Files.audio && !!look.file?.mime?.startsWith("audio/") && !look.file?.link
                        text: Files.playing ? "Parar" : "Ouvir 30 segundos"
                        selected: true
                        onClicked: if (Files.playing)
                            Files.stopAudio()
                        else {
                            Files.send("media", {
                                path: look.file.path
                            });
                            Files.playing = true;
                        }
                    }
                }
            }
            FileDetails {
                visible: look.metadata
                full: true
                pane: Files.current
                item: look.file
                Layout.preferredWidth: look.width >= 640 ? 245 : look.width - 45
                Layout.fillHeight: true
            }
        }
    }
}
