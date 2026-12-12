pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.design
import "Catalog.js" as C

Flickable {
    id: edit
    required property var host
    readonly property var m: host.modules[host.chosen] || C.item("cpu")
    readonly property var sensors: host.readings.sensors || []
    readonly property var keys: C.keys.concat(sensors.map(v => v.key))
    readonly property var pairs: C.keys.filter(k => C.info[k][1] === C.info[m.key]?.[1] && k !== m.key)
    function save() {
        host.store(title.text, host.modules);
    }
    function names(list) {
        return list.map(k => C.meta(k, sensors, host.prefs.labels)[0]);
    }
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentHeight: form.implicitHeight + 12
    ColumnLayout {
        id: form
        width: parent.width - 4
        spacing: 8
        Entry {
            id: title
            Layout.fillWidth: true
            maximumLength: 40
            text: edit.host.proposed || (edit.host.layoutName in C.presets ? "Meu " + edit.host.layoutName : edit.host.layoutName)
            onTextEdited: edit.host.proposed = text
            placeholderText: "Nome do layout"
        }
        RowLayout {
            spacing: 2
            AppLabel {
                text: "Módulo " + (edit.host.chosen + 1)
                Layout.fillWidth: true
            }
            IconButton {
                glyph: "󰁝"
                hint: "Anterior"
                onClicked: edit.host.move(edit.host.chosen - 1)
            }
            IconButton {
                glyph: "󰁅"
                hint: "Seguinte"
                onClicked: edit.host.move(edit.host.chosen + 1)
            }
            IconButton {
                glyph: "󰆏"
                hint: "Duplicar"
                onClicked: edit.host.add(edit.m)
            }
            IconButton {
                glyph: "󰅖"
                hint: "Remover"
                enabled: edit.host.modules.length > 1
                onClicked: {
                    const h = edit.host, next = h.modules.slice();
                    next.splice(h.chosen, 1);
                    h.chosen = Math.max(h.chosen - 1, 0);
                    h.modules = next;
                }
            }
        }
        Tune {
            title: "Métrica"
            options: edit.keys
            names: edit.names(options)
            value: edit.m.key
            onUpdate: v => edit.host.change({
                    key: v,
                    graph: edit.m.graph >= 8 ? 0 : edit.m.graph,
                    pair: ""
                })
        }
        Tune {
            title: "Gráfico"
            options: edit.pairs.length ? [0, 1, 2, 3, 4, 5, 6, 7, 8, 9] : [0, 1, 2, 3, 4, 5, 6, 7, 8]
            names: C.graphs.slice(0, options.length)
            value: edit.m.graph
            onUpdate: v => edit.host.change({
                    graph: v,
                    key: v === 8 ? "cpu" : edit.m.key,
                    pair: v === 9 ? edit.pairs[0] : ""
                })
        }
        Tune {
            visible: edit.m.graph === 9
            title: "Comparar"
            options: edit.pairs
            names: edit.names(options)
            value: edit.m.pair
            onUpdate: v => edit.host.change({
                    pair: v
                })
        }
        Entry {
            Layout.fillWidth: true
            maximumLength: 48
            text: edit.m.label
            placeholderText: "Rótulo"
            onEditingFinished: edit.host.change({
                label: text
            })
        }
        RowLayout {
            Tune {
                title: "Colunas"
                options: [1, 2, 3, 4]
                value: edit.m.w
                onUpdate: v => edit.host.change({
                        w: v
                    })
            }
            Tune {
                title: "Linhas"
                options: [1, 2, 3]
                value: edit.m.h
                onUpdate: v => edit.host.change({
                        h: v
                    })
            }
        }
        Tune {
            title: "Cor"
            options: [0, 1, 2, 3]
            names: ["Primária", "Terciária", "Secundária", "Texto"]
            value: edit.m.color
            onUpdate: v => edit.host.change({
                    color: v
                })
        }
        Tune {
            title: "Formato"
            options: [0, 1, 2]
            names: ["Suave", "Diagonal", "Arco"]
            value: edit.m.shape
            onUpdate: v => edit.host.change({
                    shape: v
                })
        }
        Tune {
            title: "Janela · s"
            options: [0].concat(C.windows)
            names: ["Global"].concat(C.windows.map(String))
            value: edit.m.span
            onUpdate: v => edit.host.change({
                    span: v
                })
        }
        Tune {
            title: "Intervalo · ms"
            options: [0].concat(C.rates)
            names: ["Global"].concat(C.rates.map(String))
            value: edit.m.rate
            onUpdate: v => edit.host.change({
                    rate: v
                })
        }
        Tune {
            title: "Decimais"
            value: edit.m.precision
            high: 3
            onUpdate: v => edit.host.change({
                    precision: v
                })
        }
        Tune {
            title: "Tamanho da fonte"
            value: edit.m.font
            low: 14
            high: 48
            onUpdate: v => edit.host.change({
                    font: v
                })
        }
        Tune {
            title: "Raio"
            value: edit.m.radius
            high: 46
            onUpdate: v => edit.host.change({
                    radius: v
                })
        }
        Tune {
            title: "Opacidade"
            value: edit.m.alpha
            onUpdate: v => edit.host.change({
                    alpha: v
                })
        }
        SettingSwitch {
            Layout.fillWidth: true
            text: "Monoespaçada"
            checked: edit.m.mono
            onClicked: edit.host.change({
                mono: checked
            })
        }
        SettingSwitch {
            Layout.fillWidth: true
            text: "Animar valores"
            checked: edit.m.animate
            onClicked: edit.host.change({
                animate: checked
            })
        }
        SettingSwitch {
            Layout.fillWidth: true
            text: "Exibir no painel"
            checked: !edit.m.hidden
            onClicked: edit.host.change({
                hidden: !checked
            })
        }
        AppLabel {
            text: "~/Documents/Aura Monitor"
            font.pixelSize: 12
        }
        ChoiceButton {
            Layout.fillWidth: true
            text: "Exportar JSON"
            onClicked: Metrics.send({
                op: "saveLayout",
                layout: {
                    version: 1,
                    name: title.text,
                    modules: edit.host.modules
                }
            })
        }
        Entry {
            id: file
            Layout.fillWidth: true
            text: "layout.json"
        }
        ChoiceButton {
            Layout.fillWidth: true
            text: "Importar JSON"
            onClicked: Metrics.send({
                op: "importLayout",
                name: file.text
            })
        }
        ChoiceButton {
            Layout.fillWidth: true
            text: "Excluir layout pessoal"
            visible: !(edit.host.layoutName in C.presets)
            onClicked: {
                const next = edit.host.saved.filter(v => v.name !== edit.host.layoutName);
                edit.host.select("Hardware");
                DesktopPrefs.set("monitor", "layouts", JSON.stringify(next));
            }
        }
    }
}
