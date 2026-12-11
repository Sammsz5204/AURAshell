import qs.design
import QtQuick
import Quickshell.Io

IconButton {
    id: button
    active: inhibit.running
    glyph: active ? "󰒳" : "󰒲"
    hint: active ? "Suspensão automática pausada" : "Pausar suspensão automática"
    onClicked: inhibit.running = !inhibit.running
    Process {
        id: inhibit
        command: ["systemd-inhibit", "--what=idle:sleep:handle-lid-switch", "--who=quickshell", "--why=manual", "sleep", "infinity"]
    }
}
