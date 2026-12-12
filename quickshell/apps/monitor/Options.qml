pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.design
import "Catalog.js" as C

Flickable {
    id: page
    required property var host
    readonly property var p: host.prefs
    readonly property bool bench: host.page === "bench"
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentHeight: form.implicitHeight + 8
    onBenchChanged: contentY = 0
    component Hint: AppLabel {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.variant
        font.pixelSize: 13
    }
    ColumnLayout {
        id: form
        width: parent.width
        spacing: 10
        AppLabel {
            text: page.bench ? "Gravações" : "Preferências"
            font.pixelSize: 22
            font.weight: Font.DemiBold
        }
        ColumnLayout {
            visible: !page.bench
            Layout.fillWidth: true
            spacing: 10
            RowLayout {
                Tune {
                    title: "Intervalo · ms"
                    options: C.rates
                    value: page.p.rate
                    onUpdate: v => Monitor.set("rate", v)
                }
                Tune {
                    title: "Histórico · s"
                    options: C.windows
                    value: page.p.window
                    onUpdate: v => Monitor.set("window", v)
                }
            }
            Tune {
                title: "Opacidade do painel"
                low: 65
                high: 100
                value: page.p.opacity
                onUpdate: v => Monitor.set("opacity", v)
            }
            RowLayout {
                ChoiceButton {
                    text: "Centralizar"
                    onClicked: Monitor.save({
                        x: -1,
                        y: -1,
                        width: 935,
                        height: 618
                    })
                }
                ChoiceButton {
                    text: "Editar módulos"
                    chosen: true
                    onClicked: Monitor.go("studio")
                }
            }
            AppLabel {
                text: "Alerta local"
                font.pixelSize: 18
            }
            Tune {
                title: "Condição"
                options: ["", "temp", "gtemp", "cpu", "pressure", "diskFree"]
                names: ["Desativado", "Temperatura da CPU acima de °C", "Temperatura da GPU acima de °C", "Uso da CPU acima de %", "PSI de memória acima de %", "Espaço livre em / abaixo de MiB"]
                value: page.p.alert
                onUpdate: v => Monitor.save({
                        alert: v,
                        threshold: v === "diskFree" ? 1024 : v === "pressure" ? 20 : 85
                    })
            }
            Tune {
                visible: !!page.p.alert
                title: "Limite"
                value: page.p.threshold
                high: page.p.alert === "diskFree" ? 20480 : 110
                step: page.p.alert === "diskFree" ? 128 : 1
                onUpdate: v => Monitor.set("threshold", v)
            }
            Tune {
                visible: !!page.p.alert
                title: "Duração · s"
                options: [10, 30, 60, 120]
                value: page.p.duration
                onUpdate: v => Monitor.set("duration", v)
            }
            Hint {
                text: "Uma condição ativa mantém o sensor em uso com o painel fechado. Intervalo mínimo de cinco minutos entre avisos. Suspenso no bloqueio."
            }
        }
        ColumnLayout {
            visible: page.bench
            Layout.fillWidth: true
            spacing: 8
            RowLayout {
                Tune {
                    enabled: !Monitor.recording
                    title: "Intervalo · ms"
                    options: C.rates
                    value: page.p.recordRate
                    onUpdate: v => Monitor.set("recordRate", v)
                }
                ChoiceButton {
                    text: Monitor.recording ? "Parar · " + (page.host.readings.recordCount || 0) : "Iniciar gravação"
                    chosen: true
                    enabled: Monitor.recording || page.p.keys.length > 0
                    onClicked: Metrics.send(Monitor.recording ? {
                        op: "stop"
                    } : {
                        op: "start",
                        keys: page.p.keys,
                        interval: page.p.recordRate
                    })
                }
            }
            Hint {
                text: "Aura · " + (page.host.readings.auraCount || "—") + " processos   " + C.fmt(page.host.readings.auraCpu, "%") + " CPU¹   " + C.fmt(page.host.readings.auraRam, "MiB") + " RSS\n¹ 100% = uma CPU lógica. RSS somada inclui páginas compartilhadas."
            }
            Flow {
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                spacing: 4
                enabled: !Monitor.recording
                Repeater {
                    model: C.keys
                    ChoiceButton {
                        required property string modelData
                        text: C.info[modelData][0]
                        chosen: page.p.keys.includes(modelData)
                        restTone: Theme.high
                        onClicked: Monitor.set("keys", chosen ? page.p.keys.filter(k => k !== modelData) : page.p.keys.concat([modelData]))
                    }
                }
            }
            Hint {
                text: "Até 3.600 amostras por sessão. Fechar interrompe a gravação. As duas últimas sessões ficam na memória até reiniciar o shell."
            }
            Repeater {
                model: Monitor.sessions
                ColumnLayout {
                    id: record
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    RowLayout {
                        AppLabel {
                            Layout.fillWidth: true
                            text: record.modelData.name + "   ·   " + record.modelData.count + " amostras"
                            color: Theme.primary
                        }
                        ChoiceButton {
                            text: "CSV"
                            onClicked: Metrics.send({
                                op: "export",
                                kind: "csv",
                                index: record.index
                            })
                        }
                        ChoiceButton {
                            text: "JSON"
                            onClicked: Metrics.send({
                                op: "export",
                                kind: "json",
                                index: record.index
                            })
                        }
                    }
                    Repeater {
                        model: [""].concat(Object.keys(record.modelData.stats))
                        RowLayout {
                            id: line
                            required property string modelData
                            AppLabel {
                                Layout.preferredWidth: page.width * .33
                                text: line.modelData ? C.info[line.modelData][0] + " · " + C.info[line.modelData][1] : "Métrica"
                            }
                            Repeater {
                                model: line.modelData ? record.modelData.stats[line.modelData].map(v => v.toFixed(2)) : ["Mín.", "Máx.", "Mediana", "Média"]
                                AppLabel {
                                    required property var modelData
                                    Layout.preferredWidth: 1
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignRight
                                    text: modelData
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
