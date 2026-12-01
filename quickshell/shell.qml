pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
    id: root

    Variants {
        model: Quickshell.screens

        Bar {}
    }

    Variants {
        model: Quickshell.screens

        VolumeOsd {}
    }

    Variants {
        model: Quickshell.screens

        EmojiPicker {}
    }

    // Atalho no hyprland.lua: hl.bind({ ..., action = "exec",
    // command = "quickshell -p ~/.config/quickshell/ ipc call emoji toggle" })
    IpcHandler {
        target: "emoji"

        function toggle(): void {
            EmojiPickerState.toggle();
        }
    }

    // ============================================================
    // Lockscreen — comeca DESTRAVADO (locked: false). So trava quando
    // chamado via IPC (bind do hyprland.lua) ou "qs -c quickshell ipc
    // call lock lock" na mao. Nao troca a hyprlock ainda — os dois
    // ficam disponiveis em paralelo ate isso rodar estavel por um tempo.
    //
    // Quem solta o lock de verdade e' o LockSurface, via closed() —
    // so' depois de tocar a animacao de saida. lockContext.unlocked
    // so' avisa "senha certa", nao desmonta nada sozinho.
    // ============================================================
    LockContext { id: lockContext }

    // Schedule the existing lock request without capturing desktop content.
    Timer {
        id: visualReady
        interval: 0
        onTriggered: lock.locked = true
    }

    WlSessionLock {
        id: lock
        locked: false
        
        WlSessionLockSurface {
            id: lockScreen
            color: Theme.base

            LockSurface {
                color: "transparent"
                anchors.fill: parent
                monitorName: lockScreen.screen?.name || ""
                context: lockContext
                onClosed: lock.locked = false
            }
        }
    }

    IpcHandler {
        target: "lock"

        function engage(): void {
            lockContext.currentText = "";
            lockContext.showFailure = false;
            visualReady.running = true;
        }

        function disengage(): void {
            lock.locked = false;
        }

        function isLocked(): bool {
            return lock.locked;
        }
    }
}
