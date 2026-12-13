pragma ComponentBehavior: Bound
import qs.apps.monitor
import qs.apps.files
import qs.apps.games
import "../../core/GameRules.js" as Rules
import qs.core
import qs.design
import qs.tools
import qs.shell.gestures
import "../../core/GesturePlan.js" as Plan
import qs.shell.launcher
import qs.shell.notifications
import qs.shell.panels
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

import QtQml.Models
import "../../core/Geometry.js" as G

Scope {
    id: bar
    required property var modelData
    readonly property var screen: modelData
    readonly property string output: screen?.name || ""
    readonly property var monitor: screen ? Hyprland.monitorFor(screen) : null
    readonly property int ws: monitor?.activeWorkspace?.id || 0
    readonly property bool full: !!monitor?.activeWorkspace?.toplevels.values.some(t => t.wayland?.fullscreen || t.lastIpcObject?.fullscreen === 2)
    readonly property var profile: Composition.profile(output)
    readonly property bool gestureZen: Gestures.current.enabled && Gestures.profile.zen
    readonly property var layout: G.plan(gestureZen ? Object.assign({},profile,{bars:[],frame:profile.frame.map(f=>Object.assign({},f,{mode:"off"}))}) : Rules.adapt(profile,Gaming.composition), output, screen?.width || 0, screen?.height || 0, ws, full, Composition.reveal || awake)
    // A single reserved strip can own its zone directly. Stacks and frames
    // still use one independent reservation per edge to avoid cumulative gaps.
    readonly property bool directZone: layout.lanes.length === 1 && !layout.frames.some(n => n > 0) && layout.reserved[layout.lanes[0].e] > 0
    readonly property int height: layout.depth[0]
    readonly property var margins: ({
            top: 0,
            left: 10,
            right: 10
        })
    readonly property bool launching: launcherPanel.requestedVisible
    readonly property bool reading: noticePanel.requestedVisible
    readonly property bool controlling: systemPanel.requestedVisible && !systemPanel.inSettings
    readonly property bool startupReady: Startup.waiting && windows.length === layout.lanes.length
        && windows.every(w => !w.visible || w.startupPainted)
    property bool awake: false
    property var hovered: []
    function wake() {
        awake = true;
        linger.restart();
    }
    function hover(item, on) {
        hovered = hovered.filter(x => x && x !== item);
        if (on)
            hovered = hovered.concat([item]);
        if (awake)
            linger.restart();
    }
    Timer {
        id: linger
        interval: 950
        onTriggered: if (!bar.hovered.length)
            bar.awake = false
    }
    readonly property var windows: {
        let a = [];
        for (let i = 0; i < strips.count; i++) {
            const w = strips.objectAt(i);
            if (w)
                a.push(w);
        }
        return a;
    }
    readonly property var sources: {
        // Top-layer strips are obscured by an exclusive fullscreen client.
        // A visible overlay must detach until that client releases the output.
        if (full) return []
        const a = windows.reduce((all, w) => all.concat(w?.sources || []), []);
        for (let e = 0; e < 4; e++) {
            const f = profile.frame[e], n = layout.frames[e];
            if (!screen || !n || n !== layout.depth[e])
                continue;
            const span = (e % 2 ? screen.height : screen.width);
            const ink = Composition.color(f.tone, f.alpha);
            a.push({
                e,
                kind: "continuous",
                modules: [],
                outer: 0,
                inner: n,
                start: layout.depth[e % 2 ? 0 : 3],
                end: span - layout.depth[e % 2 ? 2 : 1],
                center: span / 2,
                painted: ink.a > 0,
                ink
            });
        }
        return a;
    }
    property string registeredOutput: ""
    Component.onCompleted: {
        registeredOutput = output;
        Composition.register(output, bar);
    }
    Component.onDestruction: Composition.register(registeredOutput, null)
    Instantiator {
        id: strips
        model: bar.layout.lanes.length
        delegate: EdgeStrip {
            host: bar
        }
    }
    Instantiator {
        model: bar.gestureZen ? 0 : 4
        delegate: ScreenEdge {
            host: bar
        }
    }
    Loader {
        active: Gaming.hud && !Notices.locked && bar.output===Composition.focused
        sourceComponent: GameHud { owner: bar }
    }
    readonly property var edgeZones: Gestures.ready && screen && !full
        ? Plan.regions(Gestures.profile,output,profile.name,screen.width,screen.height,Gaming.active).zones : []
    // The launcher's focus grab otherwise hides even pointer-only media
    // drawers. Keep these out of windows, which also tracks bar readiness.
    readonly property var gestureWindows: {
        const result = []
        for (let i=0; i<edgeHandles.count; ++i) {
            const w = edgeHandles.objectAt(i)?.display
            if (w) result.push(w)
        }
        return result
    }
    Instantiator {
        id: edgeHandles
        model: bar.edgeZones
        delegate: GestureZone { host:bar }
    }
    DetailPopup {
        id: detail
        barWindow: bar
    }
    GamePanel { id: gamePanel; barWindow: bar }
    FilePanel {
        barWindow: bar
    }
    Loader {
        active: !!bar.screen && Monitor.output === bar.output
        sourceComponent: Component {
            MonitorPanel {
                barWindow: bar
            }
        }
    }
    Component { id: carrier; SurfaceHost {} }
    function createHost(provider) {
        return carrier.createObject(bar, {provider, screen:bar.screen, origin:provider.layerName,
            compact:provider.surfaceKey === "gesture" || provider.surfaceKey === "volume" || provider.handoffMode === "separate"})
    }
    function togglePanel(name, routed = false, tab = -1) {
        const panels = {
            games: gamePanel,
            settings: systemPanel,
            launcher: launcherPanel,
            center: systemPanel,
            notices: noticePanel
        };
        const dest = Composition.route(name, output);
        if (!routed && dest !== output && Composition.hosts[dest]) {
            Composition.hosts[dest].togglePanel(name, true, tab);
            return;
        }
        if (profile.popups[name]?.style === "off" || Notices.locked) return
        if (!(systemPanel.showingSurface && ["center","settings"].includes(name))) Composition.navigate(output,name)
        if (Monitor.opened && !Monitor.pinned && Monitor.output===output)
            Monitor.close();
        if (Files.opened && !Files.pinned && Files.output===output)
            Files.close();
        if (Utilities.page === "clipboard" && Composition.route("clipboard",Utilities.output)===output) Utilities.page = ""
        if (EmojiPickerState.requestedVisible && Composition.route("emoji",Composition.focused)===output) EmojiPickerState.close()
        if (["media", "audio", "clock", "resources", "transfer"].includes(name)) {
            if (detail.surfaceKey !== name) {
                const before = detail.showingSurface ? detail.snapshot() : null
                detail.surfaceKey = name
                if (before) {
                    Composition.expire()
                    detail.transformFrom(before)
                    return
                }
            }
            panels[name] = detail;
        } else
            detail.requestedVisible = false;
        const target = panels[name];
        if (!target || profile.popups[name]?.style === "off" || Notices.locked)
            return;
        const open = tab >= 0 || !target.requestedVisible || target.surfaceKey !== name;
        for (const p of new Set(Object.values(panels)))
            if (p !== target) p.requestedVisible = false
        if (open && target === systemPanel) systemPanel.navigate(name === "settings",tab)
        else target.requestedVisible = open
    }
    Connections {
        target: ShellShortcuts
        function onToggle(name) {
            if (Hyprland.focusedMonitor?.name === bar.output || Quickshell.screens.length === 1)
                bar.togglePanel(name);
        }
    }

    Connections {
        target: Utilities
        function onSettingsRequested(tab) {
            if (bar.output === Composition.route("settings", Utilities.output)) {
                bar.togglePanel("settings", true, tab)
            }
        }
        function onClosePanels() {
            for (const p of [launcherPanel, systemPanel, noticePanel, detail, gamePanel])
                p.requestedVisible = false;
        }
    }
    WallpaperTransition {
        screen: bar.screen
    }
    ClipboardPopup { modelData: bar.screen }
    NoticeCenter {
        id: noticePanel
        barWindow: bar
    }
    LauncherPopup {
        id: launcherPanel
        barWindow: bar
    }
    SystemPanelPopup {
        id: systemPanel
        barWindow: bar
    }
}
