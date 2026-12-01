pragma ComponentBehavior: Bound
import QtQuick
import M3Shapes
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelFrame {
    id: panel
    panelWidth: 466
    panelHeight: 506
    WlrLayershell.namespace: "qs-launcher"
    property string launchError: ""
 function launch(app) {
    if (!app || launchProcess.running)
        return;

    launchError = "";
    console.log("Launching:", app.id);
    launchProcess.command = ["gtk-launch", "--", app.id];
    launchProcess.running = true;
}

Process {
    id: launchProcess

    stderr: StdioCollector {
        onStreamFinished: console.log("Launcher stderr:", text)
    }

    onExited: code => {
        console.log("Launcher exit code:", code);
        if (code === 0)
            panel.requestedVisible = false;
        else
            panel.launchError = "Não foi possível abrir o aplicativo.";
    }
}

    onRequestedVisibleChanged: if (requestedVisible)
        launchError = ""
    content: FocusScope {
        id: page
        focus: true
        Component.onCompleted: Qt.callLater(() => query.forceActiveFocus())
        readonly property var results: AppCatalog.search(query.text)
        function resetView() {
            list.currentIndex = results.length ? 0 : -1;
            list.positionViewAtBeginning();
        }
        function moveTo(index) {
            if (!results.length)
                return;
            list.currentIndex = Math.max(0, Math.min(results.length - 1, index));
            list.positionViewAtIndex(list.currentIndex, ListView.Contain);
        }
        Binding {
            target: panel
            property: "panelHeight"
            value: Math.ceil(2 * Theme.gutter + heading.implicitHeight + 72 + footer.implicitHeight + 3 * Theme.gap + 54 * Math.min(6, Math.max(1, page.results.length)))
        }
        onResultsChanged: Qt.callLater(resetView)
        Connections {
            target: panel
            function onRequestedVisibleChanged() {
                if (panel.requestedVisible) {
                    query.clear();
                    page.resetView();
                    query.forceActiveFocus();
                }
            }
        }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.gutter
            spacing: Theme.gap
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 72
                radius: Theme.corner
                bottomLeftRadius: Theme.joined
                color: Theme.inverse
                Rectangle {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 13
                    width: query.activeFocus ? 36 : 0
                    height: 3
                    radius: 1.5
                    color: Theme.primaryContainer
                    Behavior on width { PanelSpring {} }
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 12
                    spacing: 10
                    Item {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        MaterialShape {
                            anchors.fill: parent
                            color: Theme.primaryContainer
                            shape: query.text.length ? MaterialShape.Cookie6Sided : MaterialShape.Pill
                            animationDuration: Motion.effectsDefault
                        }
                        Text {
                            anchors.centerIn: parent
                            text: "󰍉"
                            color: Theme.primaryText
                            font.family: Theme.mono
                            font.pixelSize: 20
                        }
                    }
                    TextField {
                        id: query
                        Layout.fillWidth: true
                        padding: 0
                        focus: true
                        selectByMouse: true
                        placeholderText: "Buscar aplicativos"
                        placeholderTextColor: Theme.primaryContainer
                        color: Theme.inverseInk
                        font.family: Theme.sans
                        font.weight: Font.Medium
                        font.pixelSize: 22
                        selectionColor: Theme.primary
                        selectedTextColor: Theme.primaryInk
                        background: Item {}
                        Keys.onPressed: event => {
                            const step = Math.max(1, Math.floor(list.height / 54));
                            switch (event.key) {
                            case Qt.Key_Up:
                                page.moveTo(list.currentIndex - 1);
                                break;
                            case Qt.Key_Down:
                                page.moveTo(list.currentIndex + 1);
                                break;
                            case Qt.Key_PageUp:
                                page.moveTo(list.currentIndex - step);
                                break;
                            case Qt.Key_PageDown:
                                page.moveTo(list.currentIndex + step);
                                break;
                            case Qt.Key_Home:
                                if (text && !(event.modifiers & Qt.ControlModifier))
                                    return;
                                page.moveTo(0);
                                break;
                            case Qt.Key_End:
                                if (text && !(event.modifiers & Qt.ControlModifier))
                                    return;
                                page.moveTo(list.count - 1);
                                break;
                            case Qt.Key_Return:
                            case Qt.Key_Enter:
                                panel.launch(page.results[list.currentIndex]?.entry);
                                break;
                            case Qt.Key_Escape:
                                panel.requestedVisible = false;
                                break;
                            default:
                                return;
                            }
                            event.accepted = true;
                        }
                    }
                    IconButton {
                        visible: query.text.length > 0
                        ink: Theme.inverseInk
                        hoverTone: Theme.primary
                        glyph: "󰅖"
                        hint: "Limpar busca"
                        onClicked: {
                            query.clear();
                            query.forceActiveFocus();
                        }
                    }
                }
            }
            RowLayout {
                id: heading
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                Text {
                    Layout.fillWidth: true
                    text: query.text.length ? "Resultados" : "Aplicativos"
                    color: Theme.textColor
                    font.family: Theme.sans
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
                Text {
                    text: page.results.length + (page.results.length === 1 ? " disponível" : " disponíveis")
                    color: Theme.secondary
                    font.family: Theme.mono
                    font.pixelSize: 12
                }
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ListView {
                    id: list
                    anchors.fill: parent
                    model: page.results
                    spacing: 0
                    clip: true
                    snapMode: ListView.SnapToItem
                    onMovementEnded: {
                        const first = indexAt(1, contentY + 2);
                        const selected = itemAtIndex(currentIndex);
                        if (first >= 0 && (!selected || selected.y < contentY - 1 || selected.y + selected.height > contentY + height + 1))
                            currentIndex = first;
                    }
                    boundsBehavior: Flickable.StopAtBounds
                    highlightFollowsCurrentItem: true
                    highlightMoveDuration: Motion.selectionMs
                    highlightMoveVelocity: -1
                    highlightResizeDuration: 0
                    highlight: Rectangle {
                        width: list.width - 6
                        height: 54
                        radius: 18
                        topLeftRadius: Theme.joined
                        color: Theme.primaryContainer
                    }
                    ScrollBar.vertical: ScrollBar {
                        width: 4
                        policy: ScrollBar.AsNeeded
                    }
                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property var app: modelData.entry
                        readonly property bool selected: ListView.isCurrentItem
                        width: list.width - 6
                        height: 54
                        radius: Theme.smallCorner
                        color: hit.pressed ? Theme.high : hit.containsMouse && !selected ? Theme.surface : "transparent"
                        Accessible.role: Accessible.ListItem
                        Accessible.name: app?.name || ""
                        Accessible.selected: selected
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 12
                            ApplicationIcon {
                                entry: row.app
                                size: 32
                                Layout.preferredWidth: size
                                Layout.preferredHeight: size
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: row.app?.name ?? ""
                                    color: Theme.textColor
                                    font.family: Theme.sans
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 16
                                }
                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: row.app?.comment || row.app?.genericName || ""
                                    visible: text.length > 0
                                    color: Theme.variant
                                    font.family: Theme.sans
                                    font.pixelSize: Theme.caption
                                }
                            }
                            Rectangle {
                                visible: row.selected
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 23
                                radius: 7
                                color: Theme.primary
                                Text {
                                    anchors.centerIn: parent
                                    text: "↵"
                                    color: Theme.primaryInk
                                    font.pixelSize: 16
                                }
                            }
                        }
                        MouseArea {
                            id: hit
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                list.currentIndex = row.index;
                                panel.launch(row.app);
                            }
                        }
                    }
                    populate: Transition {
                        NumberAnimation {
                            property: "opacity"
                            from: 0.4
                            to: 1
                            duration: Motion.effectsFast
                        }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: list.count === 0
                    text: "Nenhum aplicativo encontrado"
                    color: Theme.variant
                    font.family: Theme.sans
                    font.pixelSize: Theme.body
                }
            }
            RowLayout {
                id: footer
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                Text {
                    text: panel.launchError || "↑ ↓   Selecionar     ↵   Abrir"
                    color: panel.launchError ? Theme.error : Theme.variant
                    font.family: Theme.sans
                    font.pixelSize: Theme.caption
                }
                Item {
                    Layout.fillWidth: true
                }
                Text {
                    text: "Esc   Fechar"
                    color: Theme.variant
                    font.family: Theme.sans
                    font.pixelSize: Theme.caption
                }
            }
        }
    }
}
