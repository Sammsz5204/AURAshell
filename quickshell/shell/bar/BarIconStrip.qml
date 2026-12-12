import qs.core
import qs.design
import QtQuick
import QtQuick.Controls

Item {
    id: strip
    property bool vertical:false
    signal expandRequested()
    required property var items
    required property Component delegate
    required property string label
    property int budget: 240
    property int cell: 26
    readonly property int count: items?.values.length ?? 0
    readonly property bool overflow: count * cell > budget
    readonly property int capacity: Math.max(1, Math.floor((budget - (overflow ? 26 : 0)) / cell))
    readonly property int pages: Math.ceil(count / capacity)
    property int page: 0
    onPagesChanged: page = Math.min(page, Math.max(0, pages - 1))
    readonly property int length: Math.min(count, capacity) * cell + (overflow ? 26 : 0)
    implicitWidth: vertical ? 28 : length
    implicitHeight: vertical ? length : 28
    ListView {
        id: list
        width: strip.width - (more.visible && !strip.vertical ? 26 : 0)
        height: strip.height - (more.visible && strip.vertical ? 26 : 0)
        orientation: strip.vertical ? ListView.Vertical : ListView.Horizontal
        boundsBehavior: Flickable.StopAtBounds
        interactive: false
        clip: true
        model: strip.items
        delegate: strip.delegate
        // Position the final partial page against the trailing edge.
        readonly property real offset: Math.max(0,Math.min(strip.page * strip.capacity * strip.cell,strip.count*strip.cell - (strip.vertical ? height : width)))
        contentX: strip.vertical ? 0 : offset
        contentY: strip.vertical ? offset : 0
        Behavior on contentX { NumberAnimation {duration: Motion.selectionMs; easing.type:Easing.OutCubic} }
        Behavior on contentY { NumberAnimation {duration: Motion.selectionMs; easing.type:Easing.OutCubic} }
        displaced: Transition {
            enabled: Motion.allowed("selections")
            NumberAnimation {
                property: strip.vertical ? "y" : "x"
                duration: Motion.effectsFast
            }
        }
        add: Transition {
            enabled: Motion.allowed("selections")
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: Motion.effectsFast
            }
        }
    }
    IconButton {
        id: more
        visible: strip.overflow
        x: strip.vertical ? 1 : strip.width - width
        y: strip.vertical ? strip.height - height : 2
        width: 26
        height: 24
        glyph: strip.vertical ? "⌄" : "›"
        hint: strip.label + " · página " + (strip.page + 1) + " de " + strip.pages
        TapHandler {acceptedButtons:Qt.RightButton;onTapped:strip.expandRequested()}
        onClicked: strip.page = (strip.page + 1) % strip.pages
    }
}
