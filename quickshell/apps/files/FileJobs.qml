pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Item {
    id: popup
    signal dismiss
    MouseArea {
        anchors.fill: parent
        onPressed: popup.dismiss()
    }
    Rectangle {
        width: Math.min(414, parent.width - 30)
        height: Math.min(parent.height - 92, 136 + list.contentHeight)
        anchors.right: parent.right
        anchors.rightMargin: 18
        y: 66
        color: Theme.highest
        radius: 26
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                FileLabel {
                    text: "Operações"
                    font.pixelSize: 19
                    font.weight: Font.Bold
                    Layout.fillWidth: true
                }
                FileButton {
                    glyph: "×"
                    hint: "Fechar operações"
                    onClicked: popup.dismiss()
                }
            }
            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                clip: true
                spacing: 6
                model: Files.tasks.concat(Files.lastJob ? [Files.lastJob] : [])
                delegate: ColumnLayout {
                    id: entry
                    required property var modelData
                    readonly property bool running: ["running", "paused", "queued"].includes(modelData.state)
                    width: list.width
                    spacing: 5
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            FileLabel {
                                Layout.fillWidth: true
                                text: Files.jobText(entry.modelData)
                                font.weight: Font.Bold
                            }
                            FileLabel {
                                Layout.fillWidth: true
                                text: entry.modelData.error || ({
                                        running: "Transferindo",
                                        paused: "Pausado",
                                        cancelled: "Cancelado",
                                        queued: "Na fila",
                                        done: "Concluído",
                                        conflict: "Conflito"
                                    })[entry.modelData.state] + " · " + entry.modelData.name
                                color: Theme.variant
                                font.pixelSize: 12
                            }
                        }
                        FileButton {
                            visible: entry.running && entry.modelData.total > 0
                            glyph: entry.modelData.state === "paused" ? "󰐊" : "󰏤"
                            hint: entry.modelData.state === "paused" ? "Retomar" : "Pausar"
                            onClicked: Files.send("control", {
                                id: entry.modelData.id,
                                action: entry.modelData.state === "paused" ? "resume" : "pause"
                            })
                        }
                        FileButton {
                            visible: entry.running
                            glyph: "×"
                            hint: "Cancelar transferência"
                            onClicked: Files.send("control", {
                                id: entry.modelData.id,
                                action: "cancel"
                            })
                        }
                    }
                    Rectangle {
                        visible: entry.running
                        Layout.fillWidth: true
                        implicitHeight: 8
                        color: Theme.low
                        radius: 4
                        Rectangle {
                            width: parent.width * Math.min(1, entry.modelData.done / Math.max(1, entry.modelData.total))
                            height: 8
                            color: Theme.primary
                            radius: 4
                            Behavior on width {
                                NumberAnimation {
                                    duration: Motion.effectsFast
                                }
                            }
                        }
                    }
                    FileLabel {
                        visible: entry.running && entry.modelData.speed > 0
                        Layout.fillWidth: true
                        text: Files.bytes(entry.modelData.done) + " de " + Files.bytes(entry.modelData.total) + " · ~" + Math.ceil(Math.max(0, entry.modelData.total - entry.modelData.done) / Math.max(1, entry.modelData.speed)) + " s"
                        font.pixelSize: 12
                    }
                }
            }
            FileButton {
                text: "Desfazer"
                glyph: "󰁯"
                selected: true
                enabled: Files.undoCount > 0 && !Files.busy
                onClicked: Files.action("undo")
            }
        }
    }
}
