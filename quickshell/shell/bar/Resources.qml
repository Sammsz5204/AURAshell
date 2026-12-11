import qs.core
import QtQuick
import QtQuick.Layouts

RowLayout {
    spacing: 1
    ResourceItem {
        icon: "󰻠"
        label: "CPU"
        value: Metrics.sample.cpu
        accent: Theme.primary
    }
    ResourceItem {
        icon: "󰍛"
        label: "Memória"
        value: Metrics.sample.memory
        accent: Theme.secondary
    }
    ResourceItem {
        icon: "󰋊"
        label: "Disco /"
        value: Metrics.sample.disk
        accent: Theme.tertiary
    }
    ResourceItem {
        icon: "󰔏"
        label: "Temperatura da CPU"
        value: Metrics.sample.temp
        unit: "°C"
        visible: value != null
        accent: Theme.tertiary
    }
}
