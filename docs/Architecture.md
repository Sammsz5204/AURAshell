# AURAshell X.V architecture

Quickshell loads `~/.config/quickshell/shell.qml`. The entry path is also the identity of the installed state store. Running a second shell against the repository path creates a separate identity. Keep the config link stable when changing the backing checkout.

## Module boundaries

| Location under quickshell | Ownership and lifetime |
| --- | --- |
| shell.qml | Per-output variants, lock and notification privacy, lazy application windows and utility surfaces |
| core | Named singletons for preferences, appearance, typography, motion, notices, media, metrics, route subscriptions, utility and application controllers |
| design | Reusable components such as PanelFrame, PanelSpring, MorphingButton, AuraSlider, AuraSearchField, ExpressiveShape, SpectrumBars, AppNavigation and AppLabel |
| shell/bar, shell/panels | The bar and its control panel on each screen. Only the focused output handles the toggle |
| shell/desktop, shell/lock, shell/settings | Shared widget composition, separate desktop and lock layouts, editors and settings pages |
| shell/launcher, shell/notifications | Search and application delegates, history, center and banners |
| apps/files | A native layer panel, virtualized panes, tabs, previews, drag targets, menus and operation UI |
| apps/music | Standard and mini windows, library, transport, lyrics, queue and playlist views |
| tools, utilities | On-demand QML tool surfaces and the existing Python, Lua, C and shortcut backends |
| data, pam, pam-reference | Packaged data and existing authentication resources. No installer changes to PAM |
| Root helpers | Existing paths for metrics, appearance, lock data, icons and notification handover. LockContext and LockSurface remain adjacent to shell.qml |

Use Quickshell's `qs.core`, `qs.design`, `qs.shell.*`, `qs.apps.*` and `qs.tools` imports. Same-directory types remain directly available. Resolve backend paths with `Quickshell.shellPath` and relative Loader URLs from the defining QML file. The core has no imports of application views. Controllers coordinate some actions, including Files and Music requests from Utilities. The per-screen surfaces consume the same controllers. No second notification server, playback daemon, geometry engine or design palette was introduced.

## Shared services

- `DesktopPrefs` retains the versioned groups and defaults. `DesktopLayouts`, `LockLayouts`, `Typography`, `Appearance` and `SystemPanelState` retain their existing state ownership. Theme, Motion and Typography supply the design tokens. AppLabel implements common text behavior. AppNavigation calculates responsive rail width for both applications. Each application keeps its own color and layout policies.
- `ShellShortcuts` owns panel requests and maintenance IPC. For example, `qs -p ~/.config/quickshell ipc call panels launcher` targets the active display. The legacy FIFO is optional through `AURA_LEGACY_FIFO=1`. The default binding uses IPC. Run `qs -p ~/.config/quickshell ipc show` for the current interface. The maintenance busy flag covers lock privacy, Files jobs, capture, editing, recording and appearance saves. Check the full recording status and finish unsaved work before reloading.
- `Metrics` receives one kernel sample every two seconds across monitors. Disk and temperature discovery run every 30 seconds. The control panel consumes the uptime in the same sample. `NetworkLease` counts active users of `NetworkRoute`. The first user requests a snapshot and starts one ip monitor. Route events are coalesced for 90 ms. The last user releases the subscription.
- `WallpaperSync` watches the legacy Hyprpaper config and coalesces writes for 250 ms. It queues one follow-up if generation is already running. The previous loop retried continuously on machines without inotifywait. The new path uses a single ImageMagick invocation and the existing Lua color roles. It publishes only changed bytes. The main Settings wallpaper workflow still uses appearance.py and its per-output state. GTK CSS is generated separately from the tracked fallback.
- `PanelFrame` retains delegates during a short reversal window, then releases them. The existing motion settings and reduced-motion policy remain in effect. MediaSession updates its position only with active watchers during playback. LockData requests Cava only for active spectrum consumers while music plays. Desktop editing and visual widgets stay separate from authentication.

## Worker contracts

**Files** uses a lazy JSON-lines worker in `apps/files/backend`. The GLib thread owns monitors, cancellation, the volume registry and thumbnail futures. Directory requests carry a pane and sequence. New requests cancel obsolete queued work. Workers check cancellation during enumeration. The pane ignores late results. Address resolution has a separate token invalidated by local navigation, releasing a pane or closing the panel. Search returns a bounded first preview before sorted batches. Directory entries use non-following stat calls, bounded metadata caches and the original nanosecond revision checks. Only preview code constructs thumbnail URIs. Two thumbnail workers share a bounded queue. Delegates release interest when they disappear. Copies and moves still run through the existing staging, conflict, trash and undo manager. Closing the panel does not discard a transfer. An idle worker can exit after 30 seconds unless operations, registration or undo require it.

**Music** uses one Python bridge in `apps/music/backend` and MPD owns playback. The bridge coalesces idle events, refreshes metadata when the song ID changes, and reuses the current track on mixer and option events with a matching ID. Artwork queues prefer the current track. Local fallback images share disk cache entries. The playback service survives window closure. The controller backs off on startup failures and requests a fresh catalog when needed. Playback, local history, lyrics and playlists retain the existing storage formats.

**Storage** remains in the per-shell XDG state directory for settings, layouts, notification and emoji history, clipboard data, Music and Files databases. Quickshell and freedesktop caches store regenerable content. Utility shortcuts remain under XDG state in aura-utilities. The only machine-specific generated color outputs next to the source are explicitly ignored. The legacy GTK wallpaper picker still intentionally saves the user's Hyprpaper and Hyprlock configuration when invoked. The installer stores link journals under XDG state in aurashell/backups. Test probes, screenshots and private runtime environments do not ship in the active shell.

## Audit and follow-up

The original Theme and Motion types had 92 and 47 lexical references. The application controllers and editors remain substantial. Splitting them by line count would move coordination across additional interfaces. Keep them together until profiling identifies a specific cost. An unreferenced helper may still be a user entry point. Legacy scripts and explicit compatibility aliases have therefore been retained. Future work should profile the first settings/control panel map and the long tail of image decoding, and investigate the cost of unrelated desktop preference changes before introducing more caching.

The original installers resolved the clone relative to their working directory. A run from scripts could therefore create the nested installation. Both previous Java entry names now resolve to one launcher. The canonical installer only clones into a fixed home destination. See [Installation](Installation.md) and [Testing](Testing.md).

## Universal launcher

The per-output LauncherPopup hosts a LauncherEngine only while its content is mounted. The engine consumes the shared catalog, Hyprland models, clipboard readers, emoji data, Music bridge and Files preferences. Its asynchronous workers have separate identifiers for searches and preview images. Stable rows feed Quickshell ScriptModel and a virtualized ListView. A manually navigated result is retained by provider-qualified ID while later groups arrive.

LauncherConfig stores version-compatible JSON fields inside DesktopPrefs.launcher. LauncherRegistry describes sources and defaults. Providers produces ranked rows. LauncherActions validates and dispatches action keys. Commands and settings targets are data in Actions.js. The launcher has no general command interpreter.

A Music request leases the MPD catalog until the launcher changes source or closes. The bridge keeps the catalog when the Music window still needs it. A separate short-lived Python worker handles only local filesystem and process requests, thumbnail generation and desktop entry resolution. It uses JSON lines on private pipes, a bounded worker pool and cooperative cancellation. Launcher closure releases clipboard readers, media leases and the helper. See [provider development](Launcher.md#adding-a-provider).
