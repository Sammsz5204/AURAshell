pragma ComponentBehavior: Bound
import qs.core
import qs.design
import qs.shell.notifications
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: feed
    signal openCenter
    spacing: 3
    property string expandedKey: ""
    readonly property var groups: Notices.groups.slice(0, 3)
    readonly property var lookup: new Map(groups.map(g => [g.app, g]))
    ListModel {
        id: apps
    }
    function reconcile() {
        const names = groups.map(g => g.app);
        for (let i = apps.count - 1; i >= 0; --i)
            if (!lookup.has(apps.get(i).appName))
                apps.remove(i);
        for (let i = 0; i < names.length; ++i) {
            let j = i;
            while (j < apps.count && apps.get(j).appName !== names[i])
                ++j;
            if (j === apps.count)
                apps.insert(i, {
                    appName: names[i]
                });
            else if (j !== i)
                apps.move(j, i, 1);
        }
        if (!groups.some(g => g.items[0].key === expandedKey))
            expandedKey = "";
    }
    onLookupChanged: Qt.callLater(reconcile)
    Component.onCompleted: reconcile()
    Repeater {
        model: apps
        ColumnLayout {
            id: group
            required property string appName
            readonly property var batch: feed.lookup.get(appName)
            readonly property var record: batch?.items[0] ?? null
            readonly property bool expanded: !!record && feed.expandedKey === record.key
            Layout.fillWidth: true
            spacing: 2
            visible: !!record
            AbstractButton {
                id: button
                Layout.fillWidth: true
                implicitHeight: 58
                hoverEnabled: true
                Accessible.name: group.appName + " · " + (group.record?.title || "")
                Accessible.expanded: group.expanded
                onClicked: feed.expandedKey = group.expanded ? "" : group.record.key
                background: SegmentFace {
                    vertical: true
                    outer: 14
                    last: !group.expanded
                    pressed: button.down
                    color: Theme.stateLayer(group.record?.urgency === 2 ? Theme.errorContainer : Theme.surface, Theme.textColor, button.hovered || button.visualFocus, button.down)
                }
                contentItem: RowLayout {
                    spacing: 8
                    Rectangle {
                        Layout.leftMargin: 7
                        implicitWidth: 32
                        implicitHeight: 32
                        radius: 12
                        color: Theme.secondaryContainer
                        Text {
                            visible: art.status !== Image.Ready
                            anchors.centerIn: parent
                            text: group.appName.slice(0, 1).toUpperCase()
                            font.family: Theme.sans
                            font.bold: true
                            color: Theme.secondaryText
                        }
                        Image {
                            id: art
                            anchors.fill: parent
                            anchors.margins: 3
                            asynchronous: true
                            sourceSize: Qt.size(30, 30)
                            fillMode: Image.PreserveAspectFit
                            source: group.record ? AppCatalog.icon({
                                icon: group.record.icon,
                                id: group.record.desktopEntry
                            }) : ""
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        GlyphLabel {
                            Layout.fillWidth: true
                            scope: "notifications"
                            role: "title"
                            text: group.expanded ? group.appName : (group.record?.title || group.appName)
                            color: Theme.textColor
                            font.pixelSize: 14
                            font.weight: 600
                            elide: Text.ElideRight
                        }
                        GlyphLabel {
                            Layout.fillWidth: true
                            scope: "notifications"
                            role: "body"
                            visible: !group.expanded
                            text: group.record?.body || group.appName
                            color: Theme.variant
                            font.pixelSize: 12
                            maximumLineCount: 1
                            elide: Text.ElideRight
                        }
                    }
                    Text {
                        text: (group.batch?.items.length ?? 0) > 1 ? String(group.batch.items.length) : group.record ? Qt.formatTime(new Date(group.record.stamp), "HH:mm") : ""
                        font.family: Theme.sans
                        font.pixelSize: 11
                        color: Theme.variant
                    }
                    Text {
                        Layout.rightMargin: 10
                        text: "⌄"
                        color: Theme.variant
                        rotation: group.expanded ? 180 : 0
                        Behavior on rotation {
                            NumberAnimation {
                                duration: Motion.allowed("notifications") ? Motion.effectsFast : 0
                            }
                        }
                    }
                }
            }
            PanelDisclosure {
                Layout.fillWidth: true
                open: group.expanded
                motionGroup: "notifications"
                content: ColumnLayout {
                    spacing: 2
                    Repeater {
                        model: group.batch?.items.slice(0, 3).map(r => r.key) || []
                        NoticeCard {
                            required property string modelData
                            Layout.fillWidth: true
                            property var itemRecord: Notices.records.find(r => r.key === modelData)
                            record: itemRecord || {
                                app: "",
                                key: "",
                                title: "",
                                stamp: 0
                            }
                            expanded: true
                            first: false
                            last: true
                        }
                    }
                }
            }
        }
    }
    ChoiceButton {
        Layout.fillWidth: true
        text: Notices.records.length ? Notices.records.length + (Notices.records.length === 1 ? " notificação" : " notificações") : "Nenhuma notificação"
        glyph: "󰂚"
        implicitHeight: 33
        Accessible.name: "Abrir central de notificações"
        onClicked: feed.openCenter()
    }
}
