pragma Singleton
import QtQuick
import Quickshell

QtObject {
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    readonly property var all: [
        {
            id: "poweroff",
            label: "Desligar",
            icon: "󰐥",
            cmd: ["systemctl", "poweroff"],
            confirm: true
        },
        {
            id: "reboot",
            label: "Reiniciar",
            icon: "󰜉",
            cmd: ["systemctl", "reboot"],
            confirm: true
        },
        {
            id: "logout",
            label: "Sair",
            icon: "󰍃",
            cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"],
            confirm: true
        },
        {
            id: "lock",
            label: "Bloquear",
            icon: "󰌾",
            cmd: ["qs", "-p", config + "/quickshell", "ipc", "call", "lock", "engage"]
        },
        {
            id: "suspend",
            label: "Suspender",
            icon: "󰒲",
            cmd: ["systemctl", "suspend"],
            confirm: true
        },
        {
            id: "terminal",
            label: "Terminal",
            icon: "󰆍",
            cmd: ["kitty"]
        },
        {
            id: "btop", label: "btop", icon: "󰍛", optional:true, cmd:["kitty", "-e", "btop", "--force-utf"]
        },
        {
            id: "files",
            label: "Arquivos",
            icon: "󰉋",
            cmd: []
        },
        {
            id: "settings",
            label: "AURA Settings",
            icon: "󰒓",
            cmd: ["kitty", "-e", "nvim", config + "/hypr/hyprland.lua"]
        },
        {
            id: "network",
            label: "Rede",
            icon: "󰛳",
            cmd: ["nm-connection-editor"]
        },
        {
            id: "monitor",
            label: "Aura Monitor",
            icon: "󰍛",
            cmd: []
        },
        {
            id: "notifications",
            label: "Não perturbe",
            icon: "󰂚"
        },
        {
            id: "close",
            label: "Fechar",
            icon: "󰅖"
        },
        {
            id: "wall_random",
            label: "Papel aleatório",
            icon: "󰒞"
        },
        {
            id: "wall_menu",
            label: "Escolher papel",
            icon: "󰸉",
            cmd: ["lua5.1", config + "/scripts/wallchanger.lua"]
        },
        {
            id: "reload_qs",
            label: "Recarregar shell",
            icon: "󰑐"
        },
        {
            id: "reload_hypr",
            label: "Recarregar Hyprland",
            icon: "󰑓",
            cmd: ["hyprctl", "reload"]
        },
        {id: "music", label: "Aura Music", icon: "󰝚", optional: true},
        {id: "screenshot", label: "Capturar região", icon: "󰹑", optional: true},
        {id: "clipboard", label: "Área de transferência", icon: "󰅌", optional: true},
        {id: "picker", label: "Seletor de cores", icon: "󰈋", optional: true},
        {id: "timers", label: "Temporizadores", icon: "󰔛", optional: true}
    ]
    readonly property var defaultOrder: all.filter(m => !m.optional).map(m => m.id)
    function byId(id) {
        return all.find(m => m.id === id) ?? null;
    }
}
