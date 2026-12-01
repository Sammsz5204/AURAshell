pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    property string draggingId: ""
    property var draggingModule: draggingId !== "" ? SystemPanelModules.byId(draggingId) : null

    function beginDrag(moduleId, gx, gy) {
        root.draggingId = moduleId;
        updateGhostPosition(gx, gy);
    }

    function updateDrag(gx, gy) {
        if (root.draggingId === "")
            return;
        updateGhostPosition(gx, gy);

        for (let i = 0; i < actionsRepeater.count; i++) {
            const item = actionsRepeater.itemAt(i);
            if (!item)
                continue;
            const topLeft = item.mapToGlobal(0, 0);
            const inside = gx >= topLeft.x && gx <= topLeft.x + item.width && gy >= topLeft.y && gy <= topLeft.y + item.height;
            if (inside) {
                if (item.moduleId !== root.draggingId) {
                    SystemPanelState.reorderTo(root.draggingId, i);
                }
                break;
            }
        }
    }

    function endDrag() {
        root.draggingId = "";
    }

    function syncActionsModel() {
        const target = SystemPanelState.visibleModules;

        for (let i = actionsModel.count - 1; i >= 0; i--) {
            const id = actionsModel.get(i).moduleIdRole;
            if (!target.some(m => m.id === id)) {
                actionsModel.remove(i);
            }
        }

        // Move existing delegates to keep the active pointer grab during a drag.
        for (let i = 0; i < target.length; i++) {
            const id = target[i].id;
            let existing = i;
            while (existing < actionsModel.count && actionsModel.get(existing).moduleIdRole !== id)
                existing++;
            if (existing === actionsModel.count)
                actionsModel.insert(i, {
                    moduleIdRole: id
                });
            else if (existing !== i)
                actionsModel.move(existing, i, 1);
        }
    }

    Component.onCompleted: syncActionsModel()

    Connections {
        target: SystemPanelState
        function onVisibleModulesChanged() {
            root.syncActionsModel();
        }
    }

    function updateGhostPosition(gx, gy) {
        const local = ghostLayer.mapFromGlobal(gx, gy);
        ghost.x = local.x - ghost.width / 2;
        ghost.y = local.y - ghost.height / 2;
    }

    property bool confirmingReset: false

    Timer {
        id: resetConfirmTimeout
        interval: 3000
        onTriggered: root.confirmingReset = false
    }
    ScrollView {
        id: scroll
        anchors.fill: parent
        clip: true
        contentWidth: availableWidth
        contentHeight: editorControls.implicitHeight + 20
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ColumnLayout {
            id: editorControls
            x: 9
            y: 10
            width: scroll.availableWidth - 18
            spacing: 8
            Text {
                Layout.fillWidth: true
                Layout.bottomMargin: 6
                text: "Arraste para ordenar. Use o canto para redimensionar."
                wrapMode: Text.WordWrap
                color: Theme.variant
                font.family: Theme.sans
                font.pixelSize: Theme.caption
            }
            Item {
                id: actionsArea
                Layout.fillWidth: true
                implicitHeight: SystemPanelState.totalRows > 0 ? SystemPanelState.totalRows * (65 + itemSpacing) - itemSpacing : 0

                readonly property real itemSpacing: 10
                readonly property real editControlsOverflow: 8
                readonly property real unitWidth: (width - editControlsOverflow - itemSpacing * (SystemPanelState.gridColumns - 1)) / SystemPanelState.gridColumns

                Repeater {
                    id: actionsRepeater
                    model: ListModel {
                        id: actionsModel
                    }

                    delegate: ActionBtn {
                        required property string moduleIdRole
                        readonly property var entry: SystemPanelModules.byId(moduleIdRole)
                        moduleId: moduleIdRole
                        icon: entry.icon
                        label: entry.label
                        ghosted: root.draggingId === moduleIdRole

                        readonly property var layoutEntry: {
                            for (const e of SystemPanelState.visibleLayout) {
                                if (e.module.id === moduleIdRole)
                                    return e;
                            }
                            return {
                                row: 0,
                                col: 0,
                                widthUnits: 1
                            };
                        }

                        targetX: layoutEntry.col * (actionsArea.unitWidth + actionsArea.itemSpacing)
                        targetY: layoutEntry.row * (65 + actionsArea.itemSpacing)
                        targetWidth: layoutEntry.widthUnits === 2 ? actionsArea.unitWidth * 2 + actionsArea.itemSpacing : actionsArea.unitWidth

                        onDragStarted: (mid, gx, gy) => root.beginDrag(mid, gx, gy)
                        onDragMoved: (gx, gy) => root.updateDrag(gx, gy)
                        onDragEnded: root.endDrag()
                    }
                }
            }

            ColumnLayout {
                visible: SystemPanelState.editMode && SystemPanelState.availableToAdd.length > 0
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 6

                Text {
                    text: "Adicionar atalhos"
                    color: Theme.variant
                    font.pixelSize: 10
                    font.bold: true
                    Layout.leftMargin: 4
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: SystemPanelState.availableToAdd

                        delegate: Rectangle {
                            id: chip
                            required property var modelData

                            implicitWidth: chipRow.implicitWidth + 22
                            implicitHeight: 30
                            radius: 15
                            color: chipArea.containsMouse ? Theme.low : Theme.high
                            border.color: Theme.variant
                            border.width: 1

                            Behavior on color {
                                ColorAnimation {
                                    duration: 150
                                }
                            }

                            RowLayout {
                                id: chipRow
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    text: "+"
                                    color: Theme.secondary
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                                Text {
                                    text: chip.modelData.icon + "  " + chip.modelData.label
                                    color: Theme.textColor
                                    font.pixelSize: 11
                                }
                            }

                            MouseArea {
                                id: chipArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: SystemPanelState.show(chip.modelData.id)
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                visible: SystemPanelState.editMode
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Colunas"
                        color: Theme.variant
                        font.pixelSize: 11
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                    }

                    Rectangle {
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        radius: 12
                        color: colMinusArea.containsMouse ? Theme.low : Theme.high
                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "−"
                            color: Theme.textColor
                            font.pixelSize: 12
                            font.bold: true
                        }

                        MouseArea {
                            id: colMinusArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (SystemPanelState.gridColumns > 2)
                                SystemPanelState.gridColumns -= 1
                        }
                    }

                    Text {
                        text: SystemPanelState.gridColumns
                        color: Theme.textColor
                        font.pixelSize: 12
                        font.bold: true
                        Layout.preferredWidth: 16
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Rectangle {
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        radius: 12
                        color: colPlusArea.containsMouse ? Theme.low : Theme.high
                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "+"
                            color: Theme.textColor
                            font.pixelSize: 12
                            font.bold: true
                        }

                        MouseArea {
                            id: colPlusArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (SystemPanelState.gridColumns < 6)
                                SystemPanelState.gridColumns += 1
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: 12
                    color: root.confirmingReset ? Theme.error : Theme.high

                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: root.confirmingReset ? "Confirmar? isso apaga sua personalização" : "Restaurar padrão"
                        color: root.confirmingReset ? Theme.low : Theme.textColor
                        font.pixelSize: 11
                        font.bold: root.confirmingReset
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.confirmingReset) {
                                SystemPanelState.resetToDefaults();
                                root.confirmingReset = false;
                                resetConfirmTimeout.stop();
                            } else {
                                root.confirmingReset = true;
                                resetConfirmTimeout.restart();
                            }
                        }
                    }
                }
            }
        }
    }
    Item {
        id: ghostLayer
        anchors.fill: parent
        visible: root.draggingId !== ""

        Rectangle {
            id: ghost
            width: 65
            height: 65
            radius: 20
            color: Theme.high
            opacity: 0.92
            scale: 1.08
            border.width: 2
            border.color: Theme.primary

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 4

                Text {
                    text: root.draggingModule ? root.draggingModule.icon : ""
                    color: root.draggingModule ? Theme.primary : Theme.textColor
                    font.pixelSize: 20
                    Layout.alignment: Qt.AlignHCenter
                }
                Text {
                    text: root.draggingModule ? root.draggingModule.label : ""
                    color: Theme.textColor
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }
    }
}
