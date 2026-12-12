import qs.core
import QtQuick
import QtQuick.Layouts

GridLayout {
    property bool vertical:false
    id: resources
    columns:vertical?1:4
    rowSpacing:1; columnSpacing:1
    ResourceItem {
        stacked: resources.vertical
        icon: "󰻠"
        destination:"cpu"
        label: "CPU"
        value: Metrics.sample.cpu
        accent: Theme.primary
    }
    ResourceItem {
        stacked: resources.vertical
        icon: "󰍛"
        destination:"memory"
        label: "Memória"
        value: Metrics.sample.memory
        accent: Theme.secondary
    }
    ResourceItem {
        stacked: resources.vertical
        icon: "󰋊"
        destination:"storage"
        label: "Disco /"
        value: Metrics.sample.disk
        accent: Theme.tertiary
    }
    ResourceItem {
        stacked: resources.vertical
        icon: "󰔏"
        destination:"sensors"
        label: "Temperatura da CPU"
        value: Metrics.sample.temp
        unit: "°C"
        visible: value != null
        accent: Theme.tertiary
    }
}
