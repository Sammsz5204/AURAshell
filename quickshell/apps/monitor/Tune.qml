pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.design

ColumnLayout {
    id: t
    required property string title
    required property var value
    property var options: []
    property var names: options.map(String)
    property real low: 0
    property real high: 100
    property real step: 1
    signal update(var next)
    Layout.fillWidth: true
    spacing: 2
    AppLabel {
        Layout.fillWidth: true
        text: t.title + (t.options.length ? "" : "    " + t.value)
        font.pixelSize: 12
        color: Theme.variant
    }
    Loader {
        Layout.fillWidth: true
        sourceComponent: t.options.length ? choice : slider
    }
    Component {
        id: choice
        TypeSelector {
            model: t.names
            currentIndex: t.options.indexOf(t.value)
            onActivated: i => t.update(t.options[i])
        }
    }
    Component {
        id: slider
        AuraSlider {
            name: t.title
            style: AuraSlider.Thin
            continuous: false
            from: t.low
            to: t.high
            step: t.step
            value: t.value
            onAdjusted: next => t.update(Math.round(next))
        }
    }
}
