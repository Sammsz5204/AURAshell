pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import M3Shapes
import Quickshell
import Quickshell.Hyprland

Item {
    id: group
    required property var screen
    readonly property var monitor: screen?Hyprland.monitorFor(screen):null
    readonly property int current: monitor?.activeWorkspace?.id ?? 0
    readonly property var workspaces: Hyprland.workspaces.values
    // A session-seeded shuffle gives the five numbers distinct, stable silhouettes on every output.
    readonly property var faces: {
        const pool = [MaterialShape.Cookie6Sided, MaterialShape.PuffyDiamond, MaterialShape.Flower, MaterialShape.Gem, MaterialShape.Clover4Leaf, MaterialShape.SoftBurst, MaterialShape.Cookie9Sided, MaterialShape.Pentagon, MaterialShape.Sunny];
        let seed = 17;
        for (const c of (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "AURA"))
            seed = (Math.imul(31, seed) + c.charCodeAt(0)) >>> 0;
        for (let i = pool.length - 1; i > 0; --i) {
            seed = (Math.imul(1664525, seed) + 1013904223) >>> 0;
            const j = seed % (i + 1), shape = pool[i];
            pool[i] = pool[j];
            pool[j] = shape;
        }
        return pool.slice(0, amount);
    }
    property int cell: 30
    property int numberSize: 12
    property bool vertical:false
    property int amount:5
    implicitWidth: vertical?32:cell*amount+6
    implicitHeight: vertical?cell*amount+6:32
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.surface
    }
    Grid {
        columns:group.vertical?1:group.amount
        x:group.vertical?0:3;y:group.vertical?3:0
        Repeater {
            model: group.amount
            AbstractButton {
                id: button
                required property int index
                readonly property int number: index + 1
                readonly property var space: group.workspaces.find(w => w.id === number) ?? null
                readonly property int windows: space?.toplevels.values.length ?? 0
                readonly property bool chosen: group.current === number
                width: group.vertical?32:group.cell
                height: group.vertical?group.cell:32
                hoverEnabled: true
                Accessible.name: "Área de trabalho " + number + " · " + windows + (windows === 1 ? " janela" : " janelas")
                Accessible.selected: chosen
                SurfaceHint {
                    owner: button
                    showing: button.hovered
                    label: button.Accessible.name
                }
                background: MaterialShape {
                    x: (button.width - width) / 2
                    y: (button.height - height) / 2
                    width: Math.min(26, button.width - 2)
                    height: width
                    shape: button.windows ? group.faces[button.index] : MaterialShape.Circle
                    animationDuration: Motion.allowed("selections") ? Motion.effectsDefault : 0
                    scale: button.down ? .84 : button.chosen ? 1 : button.windows ? .94 : .86
                    color: button.chosen ? Theme.secondary : button.windows ? Theme.secondaryContainer : Theme.high
                    opacity: button.chosen || button.windows || button.hovered || button.visualFocus ? 1 : 0
                    Behavior on scale {
                        enabled: Motion.allowed("selections")
                        PanelSpring {
                            epsilon: .002
                        }
                    }
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Motion.allowed("selections") ? Motion.effectsFast : 0
                        }
                    }
                    Behavior on color {
                        ColorAnimation {
                            duration: Motion.allowed("selections") ? Motion.effectsFast : 0
                        }
                    }
                }
                contentItem: GlyphLabel {
                    scope: "workspaces"
                    text: button.number
                    color: button.chosen ? Theme.secondaryInk : button.windows ? Theme.secondaryText : Theme.variant
                    font.family: Theme.sans
                    font.pixelSize: group.numberSize
                    font.weight: button.chosen ? 750 : 550
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                onClicked: Hyprland.dispatch("hl.dsp.focus({workspace=" + number + "})")
            }
        }
    }
    Rectangle {
        width: 10
        height: 2
        radius: 1
        y: group.vertical?3+group.cell*group.current-2:group.height-3
        Behavior on y {enabled:Motion.allowed("selections");PanelSpring{}}
        color: Theme.secondary
        x: group.vertical?11:3 + (group.cell - width) / 2 + group.cell * (group.current - 1)
        visible: group.current >= 1 && group.current <= group.amount
        Behavior on x {
            enabled: group.visible && Motion.allowed("selections")
            PanelSpring {}
        }
    }
}
