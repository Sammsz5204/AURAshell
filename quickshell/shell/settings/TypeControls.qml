pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../core/TypeStyle.js" as Styles

ColumnLayout {
    id: controls
    required property var local
    required property var inherited
    property string baseFamily: Theme.sans
    property int baseWeight: 400
    property real baseSpacing: 0
    property bool extended: false
    property real baseLeading: 1
    readonly property var values: Styles.combine(inherited, local)
    signal edited(var next)
    spacing: 5
    function inheritedValue(parameter) {
        if (parameter.extra) return values.axes?.[parameter.key] ?? parameter.initial
        if (values[parameter.key] !== undefined) return values[parameter.key]
        switch (parameter.key) {
        case "weight": return baseWeight
        case "spacing": return baseSpacing
        case "leading": return baseLeading
        default: return parameter.initial
        }
    }
    function setField(key, value) {
        const next = Object.assign({}, local)
        if (value === undefined) delete next[key]
        else next[key] = value
        edited(next)
    }
    FontInfo { id: info; font.family: controls.values.family || controls.baseFamily; font.weight: controls.values.weight ?? controls.baseWeight }
    TypeSelector {
        Layout.fillWidth: true
        Accessible.name: "Família da fonte"
        model: ["Herdar fonte", ...Theme.families]
        currentIndex: controls.local.family ? model.indexOf(controls.local.family) : 0
        onActivated: i => controls.setField("family", i ? model[i] : undefined)
    }
    RowLayout {
        ChoiceButton {
            Layout.fillWidth: true
            text: "Tall Thin"
            onClicked: controls.edited(Object.assign({}, controls.local, Styles.tallThin))
        }
        ChoiceButton {
            Layout.fillWidth: true
            text: "Herdar"
            enabled: Object.keys(controls.local).length > 0
            onClicked: controls.edited({})
        }
    }
    Repeater {
        model: controls.extended ? [...Styles.parameters,Styles.sizeParameter,...Array.from(info.variableAxes).filter(a=>!["wdth","wght"].includes(String(a.tag))).map(a=>({key:String(a.tag),extra:true,label:a.name+" · "+String(a.tag),min:a.minimumValue,max:a.maximumValue,initial:a.defaultValue,step:(a.maximumValue-a.minimumValue)>10?1:.05}))] : Styles.parameters
        ColumnLayout {
            id: field
            required property var modelData
            readonly property var axis: Styles.axis(info.variableAxes, modelData.key === "width" ? "wdth" : modelData.key === "weight" ? "wght" : "")
            Layout.fillWidth: true
            spacing: 0
            RowLayout {
                Text {
                    Layout.fillWidth: true
                    text: field.modelData.label + (field.modelData.key === "width" ? (field.axis ? " · wdth" : " · escala") : "")
                    font.family: Theme.sans
                    font.pixelSize: 12
                    color: Theme.variant
                }
                Text { text: Number(slider.value.toFixed(2)); color: Theme.textColor; font.pixelSize: 12 }
            }
            AuraSlider {
                id: slider
                Layout.fillWidth: true
                style: AuraSlider.Thin
                name: field.modelData.label
                from: field.axis ? Math.max(field.modelData.min, field.axis.minimumValue) : field.modelData.min
                to: field.axis ? Math.min(field.modelData.max, field.axis.maximumValue) : field.modelData.max
                step: field.modelData.step
                value: Math.max(from, Math.min(to, controls.inheritedValue(field.modelData)))
                format: n => String(Number(n.toFixed(2)))
                onAdjusted: n => {
                    const value=Number((Math.round(n/step)*step).toFixed(2))
                    if (field.modelData.extra) controls.setField("axes",Object.assign({},controls.local.axes,{[field.modelData.key]:value}))
                    else controls.setField(field.modelData.key,value)
                }
            }
        }
    }
}
