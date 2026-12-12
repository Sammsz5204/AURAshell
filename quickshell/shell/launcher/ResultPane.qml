pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Rectangle {
    id: pane
    required property var row
    required property string thumb
    required property bool actions
    required property int cursor
    required property bool inspecting
    signal execute(int index)
    signal dismiss
    color: Theme.surface
    radius: 24
    topLeftRadius: 9
    readonly property bool compact: height < 310
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: pane.compact ? 10 : 16
        spacing: 7
        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: pane.actions ? "Ações" : LauncherConfig.get(pane.row?.provider)?.name || ""
                color: Theme.primary
                font.pixelSize: 13
                font.family: Theme.sans
                font.weight: 600
                elide: Text.ElideRight
            }
            IconButton {
                visible: pane.actions
                glyph: "󰅖"
                hint: "Voltar"
                onClicked: pane.dismiss()
            }
        }
        Item {
            Layout.fillHeight: true
            visible: !pane.actions && !pane.compact
        }
        ResultArt {
            visible: !pane.actions && !pane.compact && pane.row?.provider !== "clipboard"
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(154, pane.height * .35, pane.width - 42)
            Layout.preferredHeight: Layout.preferredWidth
            row: pane.row
            preview: pane.thumb
            large: true
        }
        Text {
            Layout.fillWidth: true
            text: pane.row?.title || ""
            color: Theme.textColor
            font.pixelSize: pane.actions ? 16 : 21
            font.weight: 600
            font.family: Theme.sans
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: pane.actions || pane.compact ? 1 : 3
            textFormat: Text.PlainText
        }
        Text {
            Layout.fillWidth: true
            visible: !pane.compact || !pane.actions
            text: pane.row?.subtitle || ""
            color: Theme.variant
            font.pixelSize: 13
            font.family: Theme.sans
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: pane.actions ? 1 : 3
            textFormat: Text.PlainText
        }
        Text {
            Layout.fillWidth: true
            visible: !pane.actions && text.length > 0
            text: pane.row?.detail || (pane.row?.art && pane.row.data.length ? Music.time(pane.row.data.length) + "  ·  " + (pane.row.data.genre || "Aura Music") : pane.row?.provider === "files" && !pane.row.data.folder ? Math.ceil(pane.row.data.size / 1024) + " KiB   ·   " + pane.row.data.source : "")
            color: Theme.variant
            font.pixelSize: 13
            font.family: Theme.sans
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: 3
            textFormat: Text.PlainText
        }
        Item {
            Layout.fillHeight: true
            visible: !pane.actions
        }
        ChoiceButton {
            Layout.fillWidth: true
            visible: !pane.actions
            chosen: true
            text: pane.inspecting ? "Voltar" : pane.row?.actions[0][1] || ""
            onClicked: if (pane.inspecting)
                pane.dismiss()
            else
                pane.execute(0)
        }
        ListView {
            id: menu
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: pane.actions
            clip: true
            spacing: 3
            model: pane.actions ? pane.row?.actions || [] : []
            currentIndex: pane.cursor
            highlightMoveDuration: 0
            ScrollBar.vertical: ScrollBar {
                policy: menu.contentHeight > menu.height ? ScrollBar.AlwaysOn : ScrollBar.AsNeeded
            }
            delegate: ChoiceButton {
                required property var modelData
                required property int index
                width: menu.width
                first: index === 0
                last: index === menu.count - 1
                vertical: true
                text: modelData[1]
                chosen: ListView.isCurrentItem
                onClicked: pane.execute(index)
            }
        }
    }
}
