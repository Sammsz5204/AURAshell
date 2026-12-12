pragma ComponentBehavior: Bound
import QtQuick
import qs.design
import qs.core

PanelFrame {
    id: panel
    surfaceKey: "games"
    layerName: "aura-games"
    panelWidth: Math.min(1000,sw-28)
    panelHeight: Math.min(678,sh-76)
    homeX: (sw-panelWidth)/2
    panelRadius: 32
    content: GameHub { owner: panel }
}
