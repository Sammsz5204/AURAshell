pragma ComponentBehavior: Bound
import qs.core
import qs.shell.notifications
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

    // Compile the desktop in parallel with the first frame. Session lock and privacy stay
    // in the synchronous root even if the desktop fails to load.
    PersistentProperties {
        id: lifetime
        reloadableId: "aura-process"
        property bool started: false
        onLoaded: {
            desktop.prepare(started)
            started = true
        }
    }
    Variants {
        model: Startup.running && !Notices.locked ? Quickshell.screens : []
        StartupSurface {}
    }
    Loader {
        id: desktop
        // Let the loader thread parse imports early. Construct the finished
        // tree together so Instantiator delegates can be measured immediately.
        readonly property var definition: Qt.createComponent("DesktopShell.qml", Component.Asynchronous)
        function prepare(reload) {
            Startup.begin(reload ? "reload" : Quickshell.env("AURA_SESSION_START") === "1" ? "session" : "restart")
            if (definition.status === Component.Loading)
                definition.statusChanged.connect(install)
            else install()
        }
        function install() {
            if (definition.status === Component.Ready)
                sourceComponent = definition
            else if (definition.status === Component.Error) {
                console.error(definition.errorString())
                Startup.finish()
            }
        }
        onLoaded: Startup.desktopLoaded = true
        onStatusChanged: if (status === Loader.Error) Startup.finish()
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
