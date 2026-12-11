import qs.core
import qs.design
import QtQuick
import QtQuick.Controls

Item {
    id: strip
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
    implicitWidth: Math.min(count, capacity) * cell + (overflow ? 26 : 0)
    implicitHeight: 28
    ListView {
        id: list
        anchors.left: parent.left
        anchors.right: more.visible ? more.left : parent.right
        height: parent.height
        orientation: ListView.Horizontal
        boundsBehavior: Flickable.StopAtBounds
        interactive: false
        clip: true
        model: strip.items
        delegate: strip.delegate
        // Position the final partial page against the trailing edge.
        contentX: Math.max(0, Math.min(strip.page * strip.capacity * strip.cell, strip.count * strip.cell - width))
        Behavior on contentX {
            NumberAnimation {
                duration: Motion.allowed("selections") ? Motion.effectsFast : 0
                easing.type: Easing.OutCubic
            }
        }
        displaced: Transition {
            enabled: Motion.allowed("selections")
            NumberAnimation {
                property: "x"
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
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        height: 24
        glyph: "›"
        hint: strip.label + " · página " + (strip.page + 1) + " de " + strip.pages
        onClicked: strip.page = (strip.page + 1) % strip.pages
    }
}
