pragma ComponentBehavior: Bound
import qs.apps.music
import qs.core
import qs.shell.bar
import qs.shell.desktop
import qs.shell.notifications
import qs.shell.panels
import qs.tools
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
    id: root

    // Keep temporary overrides in the reloadable scene tree, outside the
    // preference store. A new shell process starts in automatic mode.
    PersistentProperties {
        id: gameplay
        reloadableId: "aura-play-mode"
        property int manual: 0
        onManualChanged: Gaming.manual = manual
        Component.onCompleted: {
            Gaming.session = gameplay
            Gaming.manual = manual
        }
    }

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

    Variants {
        model: (DesktopLayouts.layout.enabled || !!DesktopLayouts.editing) && !Notices.locked ? Quickshell.screens : []
        DesktopSurface {}
    }

    property var fileService: Files
    property var musicService: Music
    Loader {
        active: Music.opened
        source: active ? (Music.mini ? "apps/music/MusicMiniWindow.qml" : "apps/music/MusicWindow.qml") : ""
        onStatusChanged: if (status === Loader.Error) Music.close()
    }
    property var timerService:TimeTools
    property var clipboardService:ClipboardHistory
    Loader {
        active: !!Utilities.shot || !!Utilities.message || !!Utilities.page || Utilities.editing
        source: active ? "tools/UtilitySurfaces.qml" : ""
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

    // Quickshell 0.3.2 can finish unlocking after its last state signal.
    // Re-read both flags on the next event turn before releasing notification privacy.
    Connections {
        id: notificationPrivacy
        target: lock
        function readState() {
            Notices.locked = lock.locked || lock.secure;
        }
        function sync() {
            if (lock.locked || lock.secure)
                Notices.locked = true;
            Qt.callLater(readState);
        }
        function onLockStateChanged() { sync(); }
        function onSecureStateChanged() { sync(); }
        Component.onCompleted: sync()
    }
    Variants { model: Quickshell.screens; NoticeBanners {} }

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
