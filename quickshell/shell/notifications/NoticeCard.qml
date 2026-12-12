pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import M3Shapes
import Quickshell

Rectangle {
    id: card
    required property var record
    property bool expanded: false
    readonly property int identity:Theme.identityIndex(record.app)
    readonly property color badgeTone:[Theme.primaryContainer,Theme.secondaryContainer,Theme.tertiaryContainer][identity]
    readonly property color badgeInk:[Theme.primaryText,Theme.secondaryText,Theme.tertiaryText][identity]
    property bool banner: false
    signal openHistory()
    property bool first: true
    property bool last: true
    clip: true
    Behavior on implicitHeight {
        enabled: card.visible && Motion.allowed("notifications") && Notices.prefs.animation > 0
        NumberAnimation {
            duration: Motion.effectsFast
            easing.type: Easing.OutCubic
        }
    }
    readonly property var client: Notices.live[record.key] || null
    readonly property string picture: (client?.image || "").toString()
    readonly property string icon: record.icon || ""
    readonly property var entry: !icon && record.desktopEntry ? DesktopEntries.byId(record.desktopEntry) : null
    implicitHeight: contents.implicitHeight + 22
    color: record.urgency === 2 ? Theme.errorContainer : banner && record.urgency !== 0 ? Theme.high : Theme.surface
    radius: banner ? Theme.corner : Theme.smallCorner
    topLeftRadius: first || banner ? Theme.desktopCorner : Theme.joined
    topRightRadius: topLeftRadius
    bottomLeftRadius: last || banner ? Theme.desktopCorner : Theme.joined
    bottomRightRadius: bottomLeftRadius
    DragHandler {
        id:swipe
        target:null
        yAxis.enabled:false
        xAxis.enabled:true
        property real distance:0
        onActiveTranslationChanged:if(active)distance=activeTranslation.x
        onActiveChanged:{
            if(active)distance=0
            else if(Math.abs(distance)>card.width*.34)Notices.remove(card.record.key)
        }
    }
    transform:Translate {
        x:swipe.active ? swipe.activeTranslation.x : 0
        Behavior on x {enabled:!swipe.active && Motion.allowed("notifications");PanelSpring {}}
    }
    HoverHandler {
        id: hover
        onHoveredChanged: if (card.banner) {
            if (hovered)
                Notices.hoveredKey = card.record.key;
            else if (Notices.hoveredKey === card.record.key)
                Notices.hoveredKey = "";
        }
    }
    Component.onDestruction: if (banner && Notices.hoveredKey === record.key)
        Notices.hoveredKey = ""
    ColumnLayout {
        id: contents
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 11
        spacing: 4
        RowLayout {
            Layout.fillWidth: true
            Rectangle {
                Layout.preferredWidth: 29
                Layout.preferredHeight: 29
                color:"transparent"
                MaterialShape {anchors.fill:parent;shape:[MaterialShape.Circle,MaterialShape.Cookie6Sided,MaterialShape.Square][card.identity];color:card.badgeTone;animationDuration:0}
                Text {
                    visible: art.status !== Image.Ready
                    anchors.centerIn: parent
                    text: card.record.app.slice(0, 1).toUpperCase()
                    color: card.badgeInk
                    font.bold: true
                }
                Image {
                    id: art
                    anchors.fill: parent
                    anchors.margins: 4
                    sourceSize: Qt.size(32, 32)
                    asynchronous: true
                    source: card.icon.startsWith("/") ? Appearance.url(card.icon) : card.icon.startsWith("file:") ? card.icon : card.icon && Quickshell.hasThemeIcon(card.icon) ? Quickshell.iconPath(card.icon) : card.entry ? AppCatalog.icon(card.entry) : ""
                }
            }
            GlyphLabel {
                Layout.fillWidth: true
                scope: "notifications"
                role: "label"
                text: card.record.app + (card.record.urgency===2 ? " · Urgente" : "")
                font.pixelSize: 12
                color: Theme.variant
                elide: Text.ElideRight
            }
            Text {
                text: Qt.formatTime(new Date(card.record.stamp), "HH:mm")
                font.family: Theme.mono
                font.pixelSize: 11
                color: Theme.variant
            }
            IconButton {
                visible: card.banner
                glyph: "󰂚"
                hint: "Central de notificações"
                onClicked: card.openHistory()
            }
            IconButton {
                glyph:"⌄";glyphAngle:card.expanded?180:0
                hint: card.expanded ? "Recolher" : "Expandir"
                onClicked: card.expanded = !card.expanded
            }
            IconButton {
                glyph: "×"
                hint: "Dispensar"
                onClicked: Notices.remove(card.record.key)
            }
        }
        GlyphLabel {
            Layout.fillWidth: true
            scope: "notifications"
            role: "title"
            text: card.record.title
            font.pixelSize: 16
            font.weight: Font.DemiBold
            color: Theme.textColor
            elide: Text.ElideRight
        }
        GlyphLabel {
            Layout.fillWidth: true
            visible: !!text
            scope: "notifications"
            role: "body"
            text: card.record.body || ""
            font.pixelSize: 13
            color: Theme.variant
            wrapMode: Text.Wrap
            maximumLineCount: card.expanded ? 12 : 2
            elide: Text.ElideRight
        }
        Image {
            visible: card.expanded && status === Image.Ready
            Layout.fillWidth: true
            Layout.preferredHeight: 100
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            sourceSize: Qt.size(336, 120)
            source: card.expanded && (card.picture.startsWith("image://") || card.picture.startsWith("file:")) ? card.picture : ""
        }
        Flow {
            Layout.fillWidth: true
            visible: card.expanded || card.banner
            Layout.preferredHeight: implicitHeight
            spacing: 3
            Repeater {
                model: card.record.recordingFile ? [
                    {text:"Abrir vídeo",invoke:()=>Qt.openUrlExternally(Appearance.url(card.record.recordingFile))},
                    {text:"Abrir pasta",invoke:()=>Qt.openUrlExternally(Appearance.url(card.record.recordingFile.slice(0,card.record.recordingFile.lastIndexOf("/"))))}
                ] : (card.client?.actions ?? [])
                ChoiceButton {
                    required property var modelData
                    required property int index
                    first:index===0;last:index===(card.client?.actions?.length || 0)-1
                    chosen:index===0;restTone:Theme.high
                    text: modelData.text || "Abrir"
                    implicitHeight: 29
                    width: Math.min(implicitWidth, contents.width)
                    onClicked: modelData.invoke()
                }
            }
        }
    }
}
