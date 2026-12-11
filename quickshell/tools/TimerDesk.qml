pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: desk
    property double now: Date.now()
    Timer {
        interval: 500
        running: desk.visible && (TimeTools.runningCount > 0 || !!TimeTools.stopwatch.start)
        repeat: true
        onTriggered: desk.now = Date.now()
    }
    RoleLabel {
        role: "title"
        text: "Cronômetro"
    }
    RowLayout {
        RoleLabel {
            text: Utilities.duration((TimeTools.stopwatch.elapsed || 0) + (TimeTools.stopwatch.start ? Math.max(0, desk.now - TimeTools.stopwatch.start) : 0))
        }
        ChoiceButton {
            text: TimeTools.stopwatch.start ? "Pausar" : "Iniciar"
            onClicked: TimeTools.watch(false)
        }
        ChoiceButton {
            text: "Zerar"
            onClicked: TimeTools.watch(true)
        }
    }
    RoleLabel {
        role: "title"
        text: "Temporizadores"
    }
    AuraSearchField {
        id: name
        Layout.fillWidth: true
        placeholderText: "Nome do temporizador"
        color: Theme.textColor
        placeholderTextColor: Theme.variant
    }
    RowLayout {
        AuraSearchField {
            id: minutes
            Layout.fillWidth: true
            text: "5"
            placeholderText: "Minutos"
            color: Theme.textColor
            validator: DoubleValidator {
                bottom: 0.016
                top: 10080
            }
        }
        RoleLabel {
            text: "min"
        }
        ChoiceButton {
            text: "Iniciar"
            onClicked: TimeTools.add(name.text, Number(minutes.text.replace(",", ".")) * 60)
        }
        ChoiceButton {
            text: "Pomodoro · 25 min"
            onClicked: TimeTools.add("Pomodoro", 1500)
        }
    }
    Repeater {
        model: TimeTools.timers
        RowLayout {
            id: row
            required property var modelData
            required property int index
            Layout.fillWidth: true
            RoleLabel {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: row.modelData.name + " · " + Utilities.duration(row.modelData.end ? row.modelData.end - desk.now : row.modelData.left)
            }
            ChoiceButton {
                text: row.modelData.end ? "Pausar" : "Iniciar"
                onClicked: TimeTools.control(row.index, "pause")
            }
            IconButton {
                glyph: "↺"
                hint: "Zerar"
                onClicked: TimeTools.control(row.index, "reset")
            }
            IconButton {
                glyph: "×"
                hint: "Excluir"
                onClicked: TimeTools.control(row.index, "delete")
            }
        }
    }
}
