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
            group: "Sessão",
            cmd: ["systemctl", "poweroff"],
            confirm: true
        },
        {
            id: "reboot",
            label: "Reiniciar",
            icon: "󰜉",
            group: "Sessão",
            cmd: ["systemctl", "reboot"],
            confirm: true
        },
        {
            id: "logout",
            label: "Sair",
            icon: "󰍃",
            group: "Sessão",
            cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"],
            confirm: true
        },
        {
            id: "lock",
            label: "Bloquear",
            icon: "󰌾",
            group: "Sessão",
            cmd: ["qs", "-p", config + "/quickshell", "ipc", "call", "lock", "engage"]
        },
        {
            id: "suspend",
            label: "Suspender",
            icon: "󰒲",
            group: "Sessão",
            cmd: ["systemctl", "suspend"],
            confirm: true
        },
        {
            id: "terminal",
            label: "Terminal",
            icon: "󰆍",
            group: "Atalhos",
            cmd: ["kitty"]
        },
        {
            id: "files",
            label: "Arquivos",
            icon: "󰉋",
            group: "Atalhos",
            cmd: ["nautilus"]
        },
        {
            id: "settings",
            label: "AURA Settings",
            icon: "󰒓",
            group: "Atalhos",
            cmd: ["kitty", "-e", "nvim", config + "/hypr/hyprland.lua"]
        },
        {
            id: "network",
            label: "Rede",
            icon: "󰛳",
            group: "Conexões",
            cmd: ["nm-connection-editor"]
        },
        {
            id: "monitor",
            label: "Monitor",
            icon: "󰍛",
            group: "Atalhos",
            cmd: ["kitty", "-e", "btop", "--force-utf"]
        },
        {
            id: "notifications",
            label: "Notificações",
            icon: "󰂚",
            group: "Conexões",
            cmd: ["swaync-client", "-t"]
        },
        {
            id: "close",
            label: "Fechar",
            icon: "󰅖",
            group: "Sistema"
        },
        {
            id: "wall_random",
            label: "Papel aleatório",
            icon: "󰒞",
            group: "Aparência"
        },
        {
            id: "wall_menu",
            label: "Escolher papel",
            icon: "󰸉",
            group: "Aparência",
            cmd: ["lua5.1", config + "/scripts/wallchanger.lua"]
        },
        {
            id: "reload_qs",
            label: "Recarregar shell",
            icon: "󰑐",
            group: "Sistema"
        },
        {
            id: "reload_hypr",
            label: "Recarregar Hyprland",
            icon: "󰑓",
            group: "Sistema",
            cmd: ["hyprctl", "reload"]
        }
    ]
    readonly property var defaultOrder: all.map(m => m.id)
    function byId(id) {
        return all.find(m => m.id === id) ?? null;
    }
}
