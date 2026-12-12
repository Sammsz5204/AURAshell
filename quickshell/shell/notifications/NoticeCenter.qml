pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import M3Shapes
import QtQuick.Controls
import Quickshell.Wayland

PanelFrame {
    surfaceKey:"notices"
    id: panel
    alignRight: true
    panelWidth: 430
    panelHeight: 520
    layerName: "aura-notifications"
    onRequestedVisibleChanged: {
        if (requestedVisible)
            Notices.centerScreen = screen;
        else if (Notices.centerScreen === screen)
            Notices.centerScreen = null;
    }
    Component.onDestruction: if (Notices.centerScreen === screen)
        Notices.centerScreen = null
    Connections {
        target: Notices
        function onCenterScreenChanged() {
            if (panel.requestedVisible && Notices.centerScreen !== panel.screen)
                panel.requestedVisible = false;
        }
    }
    Connections {
        target: Notices
        function onLockedChanged() {
            if (Notices.locked)
                panel.requestedVisible = false;
        }
    }
    content: FocusScope {
        id: page
        focus: true
        property var folded: []
        function toggle(app) {
            folded = folded.includes(app) ? folded.filter(a => a !== app) : [...folded, app];
        }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 9
            RowLayout {
                GlyphLabel {
                    Layout.fillWidth: true
                    scope: "notifications"
                    role: "headline"
                    font.pixelSize: 25
                    font.weight: Font.Bold
                    text: "Notificações"
                    color: Theme.textColor
                }
                IconButton {
                    glyph: "󰎈"
                    hint: "Controles de mídia"
                    visible: panel.profile.popups.media.style !== "off"
                    onClicked: panel.barWindow.togglePanel("media")
                }
                IconButton {
                    glyph: "×"
                    hint: "Fechar"
                    onClicked: panel.requestedVisible = false
                }
            }
            RowLayout {
                SettingSwitch {
                    Layout.fillWidth:true;text:"Não perturbe";checked:Notices.prefs.dnd;onClicked:DesktopPrefs.set("notices","dnd",checked)
                }
                ChoiceButton {
                    text: "Limpar tudo"
                    enabled: Notices.records.length > 0
                    onClicked: Notices.clear("")
                }
            }
            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 3
                focus: true
                readonly property var ordered: {
                    const rows = [];
                    for (const group of Notices.groups) {
                        rows.push({
                            header: true,
                            app: group.app,
                            count: group.items.length
                        });
                        if (!page.folded.includes(group.app))
                            group.items.forEach((r, i) => rows.push(Object.assign({}, r, {
                                    first: i === 0,
                                    last: i === group.items.length - 1
                                })));
                    }
                    return rows;
                }
                readonly property var lookup:new Map(ordered.map(r=>[r.header?"app:"+r.app:r.key,r]))
                ListModel {id:visibleRows}
                function reconcile() {
                    const keys=Array.from(lookup.keys())
                    for(let i=visibleRows.count-1;i>=0;--i)if(!lookup.has(visibleRows.get(i).rowKey))visibleRows.remove(i)
                    for(let i=0;i<keys.length;++i){
                        let j=i
                        while(j<visibleRows.count && visibleRows.get(j).rowKey!==keys[i])++j
                        if(j===visibleRows.count)visibleRows.insert(i,{rowKey:keys[i]})
                        else if(j!==i)visibleRows.move(j,i,1)
                    }
                }
                onLookupChanged:Qt.callLater(reconcile)
                Component.onCompleted:reconcile()
                model:visibleRows
                add:Transition {enabled:Motion.allowed("notifications");NumberAnimation {property:"opacity";from:0;to:1;duration:Motion.effectsFast}}
                remove:Transition {enabled:Motion.allowed("notifications");NumberAnimation {property:"opacity";to:0;duration:Motion.effectsFast}}
                displaced:Transition {enabled:Motion.allowed("notifications");NumberAnimation {property:"y";duration:Motion.effectsDefault;easing.type:Easing.OutCubic}}
                keyNavigationEnabled: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}
                Keys.onReturnPressed: {
                    const r = ordered[currentIndex];
                    if (r?.header)
                        page.toggle(r.app);
                    else if (currentItem?.item)
                        currentItem.item.expanded = !currentItem.item.expanded;
                }
                Keys.onDeletePressed: {
                    const r = ordered[currentIndex];
                    if (r?.header)
                        Notices.clear(r.app);
                    else if (r)
                        Notices.remove(r.key);
                }
                delegate: Loader {
                    id: row
                    required property string rowKey
                    property var cached: ({app:"",key:"",title:"",stamp:0})
                    readonly property var modelData:list.lookup.get(rowKey) || cached
                    onModelDataChanged:if(list.lookup.has(rowKey))cached=modelData
                    width: list.width
                    sourceComponent: modelData.header ? header : notice
                    Component {
                        id: header
                        RowLayout {
                            AbstractButton {
                                id:section
                                Layout.fillWidth:true;implicitHeight:34
                                readonly property bool folded:page.folded.includes(row.modelData.app)
                                Accessible.name:row.modelData.app + ", " + row.modelData.count
                                background:Rectangle {radius:Theme.smallCorner;color:section.hovered || section.visualFocus?Theme.surface:"transparent"}
                                contentItem:RowLayout {
                                    spacing:8
                                    Text {Layout.leftMargin:6;text:section.folded?"▸":"▾";font.pixelSize:15;color:Theme.secondary}
                                    RoleLabel {Layout.fillWidth:true;scope:"notifications";role:"label";text:row.modelData.app}
                                    Rectangle {
                                        implicitWidth:Math.max(25,countText.implicitWidth+12);implicitHeight:22;radius:11;color:Theme.secondaryContainer
                                        Text {id:countText;
                                            onTextChanged:if(visible && Motion.allowed("notifications"))countPulse.restart()
                                            NumberAnimation {id:countPulse;target:countText;property:"scale";from:1.20;to:1;duration:Motion.effectsDefault;easing.type:Easing.OutCubic}
                                            anchors.centerIn:parent;text:row.modelData.count;color:Theme.secondaryText;font.family:Theme.sans;font.pixelSize:12}
                                    }
                                }
                                onClicked:page.toggle(row.modelData.app)
                            }
                            IconButton {
                                glyph: "×"
                                hint: "Limpar grupo"
                                onClicked: Notices.clear(row.modelData.app)
                            }
                        }
                    }
                    Component {
                        id: notice
                        NoticeCard {
                            record: row.modelData
                            first: record.first
                            last: record.last
                            border.width: row.ListView.isCurrentItem && list.activeFocus ? 1 : 0
                            border.color: Theme.primary
                        }
                    }
                }
                Column {
                    visible: list.count === 0
                    anchors.centerIn: parent
                    spacing: 8
                    Item {
                        anchors.horizontalCenter:parent.horizontalCenter;width:68;height:68
                        MaterialShape {anchors.fill:parent;shape:MaterialShape.Clover4Leaf;color:Theme.secondaryContainer}
                        Text {anchors.centerIn:parent;text:"󰂚";font.family:Theme.mono;font.pixelSize:28;color:Theme.secondaryText}
                    }
                    Text {
                        text: Notices.prefs.dnd ? "Não perturbe está ativo" : "Nenhuma notificação"
                        font.family: Theme.sans
                        font.pixelSize: 19
                        color: Theme.variant
                    }
                }
            }
        }
    }
}
