pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import M3Shapes

Flickable {
    id: home
    required property var desk
    required property var pane
    readonly property var sections: Files.prefs.sections.filter(k => !Files.prefs.disabled.includes(k) && (pane.sections[k]?.length || 0) > 0 && (k !== "devices" || Files.prefs.storage))
    contentWidth: width
    contentHeight: stack.implicitHeight + 10
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
    ColumnLayout {
        id: stack
        width: home.width - 8
        spacing: 13
        Repeater {
            model: home.sections
            ColumnLayout {
                id: section
                required property string modelData
                readonly property bool compact: !["recent", "modified"].includes(modelData)
                readonly property bool folded: Files.prefs.collapsed.includes(modelData)
                Layout.fillWidth: true
                spacing: 5
                RowLayout {
                    Layout.fillWidth: true
                    FileButton {
                        glyph: section.folded ? "›" : "⌄"
                        text: ({
                                suggested: "Pastas sugeridas",
                                favorites: "Fixadas",
                                recent: "Abertos recentemente",
                                modified: "Modificados recentemente",
                                common: "Locais",
                                devices: "Dispositivos"
                            })[section.modelData]
                        onClicked: Files.toggleList("collapsed", section.modelData)
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    FileButton {
                        visible: lane.contentWidth > lane.width
                        glyph: "‹"
                        hint: "Anterior"
                        enabled: !lane.atXBeginning
                        onClicked: lane.flick(1400, 0)
                    }
                    FileButton {
                        visible: lane.contentWidth > lane.width
                        glyph: "›"
                        hint: "Próximo"
                        enabled: !lane.atXEnd
                        onClicked: lane.flick(-1400, 0)
                    }
                }
                ListView {
                    id: lane
                    visible: !section.folded
                    Layout.fillWidth: true
                    Layout.preferredHeight: section.compact ? 64 : Math.max(168, Math.min(225, cell * 1.03))
                    readonly property int across: Math.max(1, Math.floor(width / (section.compact ? 158 : 193)))
                    readonly property int cell: Math.floor((width - 10 * (across - 1)) / across)
                    clip: true
                    spacing: 10
                    cacheBuffer: 0
                    orientation: ListView.Horizontal
                    boundsBehavior: Flickable.StopAtBounds
                    model: visible ? home.pane.sections[section.modelData] || [] : []
                    delegate: Rectangle {
                        id: tile
                        required property var modelData
                        required property int index
                        width: lane.cell
                        height: lane.height
                        radius: section.compact ? 17 : 22
                        topLeftRadius: index === 0 ? 25 : radius
                        color: Theme.stateLayer(section.compact ? Theme.high : Theme.low, Theme.textColor, mouse.containsMouse, mouse.pressed)
                        FileIcon {
                            item: tile.modelData
                            visible: section.compact
                            width: 30
                            height: 30
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        FileLabel {
                            visible: section.compact
                            x: 51
                            width: parent.width - 80
                            anchors.verticalCenter: parent.verticalCenter
                            text: tile.modelData.name
                        }
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 9
                            spacing: 5
                            visible: !section.compact
                            RowLayout {
                                Layout.fillWidth: true
                                FileIcon {
                                    item: tile.modelData
                                    small: true
                                    Layout.preferredWidth: 22
                                    Layout.preferredHeight: 22
                                }
                                FileLabel {
                                    text: tile.modelData.name
                                    Layout.fillWidth: true
                                    Layout.rightMargin: 26
                                    font.weight: Font.DemiBold
                                }
                            }
                            Rectangle {
                                radius: 14
                                color: [Theme.primaryContainer, Theme.secondaryContainer, Theme.tertiaryContainer][Theme.identityIndex(tile.modelData.path)]
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                FileIcon {
                                    anchors.fill: parent
                                    item: tile.modelData
                                }
                            }
                            FileLabel {
                                text: tile.modelData.kind + '  ·  ' + (tile.modelData.opened || tile.modelData.date)
                                font.pixelSize: 12
                                Layout.leftMargin: 4
                                Layout.fillWidth: true
                                color: Theme.variant
                            }
                        }
                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: m => {
                                Files.active = home.pane.slot;
                                if (m.button === Qt.RightButton)
                                    more.showMenu();
                                else
                                    home.pane.openItem(tile.modelData);
                            }
                        }
                        FileButton {
                            id: more
                            anchors.right: parent.right
                            anchors.rightMargin: 3
                            y: section.compact ? (parent.height - height) / 2 : 2
                            width: 29
                            glyph: "󰇙"
                            hint: "Opções de " + tile.modelData.name
                            function showMenu() {
                                Files.active = home.pane.slot;
                                Files.menu = {
                                    item: tile.modelData,
                                    x: mapToItem(home.desk, 0, 0).x,
                                    y: mapToItem(home.desk, 0, height).y
                                };
                            }
                            onClicked: showMenu()
                        }
                        FileDrop {
                            destination: tile.modelData.dir ? tile.modelData.path : ""
                        }
                    }
                }
            }
        }
    }
    FileLabel {
        visible: !home.sections.length && !home.pane.busy
        anchors.centerIn: parent
        text: "Abra uma pasta na barra lateral"
        color: Theme.variant
    }
}
