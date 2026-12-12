# AURAshell architecture

Quickshell loads `~/.config/quickshell/shell.qml`. The entry path is also the identity of the installed state store. Running a second shell against the repository path creates a separate identity. Keep the config link stable when changing the backing checkout.

## Startup

The shell root owns session locking, notification privacy, the process marker and a loader. Quickshell restores the marker in `PersistentProperties.loaded`. It selects reload before inspecting the login flag. `DesktopShell.qml` compiles in the same engine while the first frame is being prepared. Once compiled, its object tree is built together so the bar coordinator can measure its instantiated lanes. Service registration still takes place in this process. The login path never waits for a library scan, a player, a network response or fresh wallpaper analysis.

[Startup](Startup.md) observes registered hosts and the first packed frame of each visible strip. The shared reveal adjusts paint opacity without moving input masks, changing exclusive zones or recomputing the composition. The startup variants and their native shape animations are destroyed after the reveal. Only the preview in a visible Settings page can run independently.

## Composing a desktop

The entry point keeps one Bar coordinator per output. It holds popup instances and the Hyprland focus grab's eligible bar windows. The Composition singleton manages loaded profiles, output routes, focus-independent surface ownership and a bounded revert snapshot. Geometry.js validates external data, plans logical edge depths, packs measured groups, resolves collisions and computes attachment eligibility. The source of truth for attachment is the live strip or frame interval. No code infers a parent from the distance between the first and last island.

EdgeStrip measures its delegates after a layout change, coalescing updates with Qt.callLater. A lone strip with reserved space owns its exclusive zone directly. ScreenEdge creates a dedicated reservation only when separate surfaces must share a depth. Edge handles, decorative bands and connected fillets are loaded on demand. Masks use conservative integer regions. The trade-off is a small noninteractive crescent inside a rounded corner. Gaps, concave wings and decorative frames stay outside hit testing. Extra groups scroll inside their own clipped area. A hidden module releases its delegate, including any GPU lease.

### Shared presentation in XIII.VI

XIII.V offered a pose for one event turn, hid the source layer immediately and opened the destination in a separate PanelWindow. Hyprland could animate both windows, including their opacity and layer origins. Geometry inside a destination did not keep its predecessor mapped. The detail path cleared its source before offering it. A delayed loader could also miss a ticket. Independent panel colors were blended with an opaque mix. Ordinary rectangular clipping left child fills visible at curved edges.

FluidWindow is now a provider scope. The per-output Bar creates a SurfaceHost for a navigation chain. Its original layer namespace and native address stay fixed. Query the active provider for the current purpose. Each provider supplies its preferred dimensions, placement, timing and content. PanelFrame adds the retained loader and Escape handling. Other providers use the same viewport contract. Adding a module requires a key and default anchor in Geometry, a Studio label and a registered Bar target or a service that requests visibility. There is no pair-specific renderer.

Composition captures the painted position, size, individual corners, attachment, ink including alpha, content extent and current opacity. It holds the source during explicit navigation until the next provider claims the host. A targeted offer expires after 240 ms. A launcher command explicitly requests replacement even across the desktop. Only a synchronous interactive destination on the same output can accept it. Unused offers expire on the next event turn. The overlap-only preference also checks the two visual rectangles for explicit navigation. The destination starts its timeline from the captured visual pose. A later request retargets the current intermediate pose. The outgoing view becomes input-disabled, briefly keeps its own layout, then releases it. The host keeps a single focus grab. A passive banner becoming interactive waits briefly for the compositor to accept exclusive keyboard focus. Game Mode, the desktop, bar and standalone Music window never compete for this host.

The overlay keeps an output-sized transparent coordinate space while interactive. This avoids a second layer-shell translation during travel. Only the body is painted. The installed ClippingRectangle creates offscreen resources bounded by the visible body to clip both contents at its actual radii. The two seam fillets render outside that clip and outside the input mask. A compact volume overlay and independent presentation can use local bounds. A detached popup cannot acquire a connection through an island gap. An explicit island expansion moves the real Plate. Fullscreen, a missing source or a different edge invalidates a join. Wlr-layer-shell still separates the underlying bars and other independent or pinned surfaces. There is no atomic frame guarantee across independent layers.

Geometry.place uses clockwise logical edges and visible anchor intervals. Notification Center and the media deck use the same routing, measurement and occupancy rules as other panels. The Studio uses plan, pack, place, rectAt, corners, canMorph and the configured motion curve on a scaled desktop with representative component sizes. Real labels and application metadata can change measured widths.

### Reference review

Reviewed Caelestia's [per-screen window](https://github.com/caelestia-dots/shell/blob/df1bf2a5d204d636461ab0cb6d399f49b39c139f/modules/drawers/ContentWindow.qml), [regions](https://github.com/caelestia-dots/shell/blob/df1bf2a5d204d636461ab0cb6d399f49b39c139f/modules/drawers/Regions.qml), drawer clipping, shape group, exclusions and GameMode daemon. The shared window and separate input geometry informed the host design. Reviewed end_4's [vertical bar](https://github.com/end-4/dots-hyprland/blob/cbd6bd02f80547431d0e68b095f1d3ae4aeab201/dots/.config/quickshell/ii/modules/ii/verticalBar/VerticalBar.qml), horizontal bar, RoundCorner, SidebarRight and [game toggle](https://github.com/end-4/dots-hyprland/blob/cbd6bd02f80547431d0e68b095f1d3ae4aeab201/dots/.config/quickshell/ii/modules/common/models/quickToggles/GameModeToggle.qml) for oriented geometry, visibility and policy. Both upstream trees carry GNU GPLv3 license texts ([Caelestia](https://github.com/caelestia-dots/shell/blob/df1bf2a5d204d636461ab0cb6d399f49b39c139f/LICENSE), [end_4](https://github.com/end-4/dots-hyprland/blob/cbd6bd02f80547431d0e68b095f1d3ae4aeab201/LICENSE)). No separate license header appeared in the examined QML files. No upstream code, compiled plugins, shaders or assets were incorporated. Aura uses its own geometry planner, shell-only gaming overrides and the installed Quickshell clip primitive.

### Persistence

FileView elides identical writes. In 0.11.0 a second identical Apply could leave Composition and LayoutLibrary waiting indefinitely for saved. Their buttons checked that pending flag. A failed FileView write could also cache the failed bytes and block a retry. A separate issue was page loaders destroying drafts and appearance resetting on reopen.

ConfigFile keeps committed bytes separate from the proposed document. Identical documents finish locally. Actual writes use short-lived, non-preloading FileView instances with atomic replacement. Failures leave the prior snapshot intact. DesktopPrefs publishes live edits immediately and coalesces subsequent writes behind one in-flight snapshot. The existing system-panel JsonAdapter, KeyStudio commands and appearance backend retain their own persistence paths.

Drafts.js holds plain editor data on unload in this Quickshell process. Its structural comparison ignores object insertion order and preserves array order. Continuous layout edits defer comparison until a brief pause. Composition pointer movement replaces only the changed branch. Typography groups drafts by scope. Lock and desktop editing share LayoutLibrary and track normalized layouts. Monitor compares against its selected preset or saved layout. Launcher prefixes and the Files startup path have local edit buffers. Other Files, Music and Launcher switches keep their live-apply semantics. This is session memory, so apply before restart.

The engine uses Qt Quick rectangles for large fills, two small vector paths for a join, and no screen-sized Canvas, texture capture, new renderer thread or always-running animation. The design limits path changes to the affected join. The performance suite measures the assembled shell. It does not establish that Shape is universally faster than Canvas.

The [end-4 bar](https://github.com/end-4/dots-hyprland/blob/cbd6bd02f80547431d0e68b095f1d3ae4aeab201/dots/.config/quickshell/ii/modules/ii/bar/Bar.qml) informed edge and input-region research ([GPL-3.0](https://github.com/end-4/dots-hyprland/blob/cbd6bd02f80547431d0e68b095f1d3ae4aeab201/LICENSE)). [Caelestia exclusions](https://github.com/caelestia-dots/shell/blob/df1bf2a5d204d636461ab0cb6d399f49b39c139f/modules/drawers/Exclusions.qml) informed the separation of reservations and drawing ([GPL-3.0](https://github.com/caelestia-dots/shell/blob/df1bf2a5d204d636461ab0cb6d399f49b39c139f/LICENSE)). The implementation here is original.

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
| apps/monitor | A lazy layer panel, Studio, bounded plots, task inspection and sampler extensions |
| apps/music | Standard and mini windows, library, transport, lyrics, queue and playlist views |
| tools, utilities | On-demand QML tool surfaces and the existing Python, Lua, C and shortcut backends |
| data, pam, pam-reference | Packaged data and existing authentication resources. No installer changes to PAM |
| Root helpers | Existing paths for metrics, appearance, lock data, icons and notification handover. LockContext and LockSurface remain adjacent to shell.qml |

Use Quickshell's `qs.core`, `qs.design`, `qs.shell.*`, `qs.apps.*` and `qs.tools` imports. Same-directory types remain directly available. Resolve backend paths with `Quickshell.shellPath` and relative Loader URLs from the defining QML file. The core has no imports of application views. Controllers coordinate some actions, including Files and Music requests from Utilities. The per-screen surfaces consume the same controllers. No second notification server, playback daemon, geometry engine or design palette was introduced.

## Shared services

- `DesktopPrefs` retains the versioned groups and defaults. `DesktopLayouts`, `LockLayouts`, `Typography`, `Appearance` and `SystemPanelState` retain their existing state ownership. Theme, Motion and Typography supply the design tokens. AppLabel implements common text behavior. AppNavigation calculates responsive rail width for both applications. Each application keeps its own color and layout policies.
- `ShellShortcuts` owns panel requests and maintenance IPC. For example, `qs -p ~/.config/quickshell ipc call panels launcher` targets the active display. The legacy FIFO is optional through `AURA_LEGACY_FIFO=1`. The default binding uses IPC. Run `qs -p ~/.config/quickshell ipc show` for the current interface. The maintenance busy flag covers lock privacy, Files jobs, capture, editing, recording and appearance saves. Check the full recording status and finish unsaved work before reloading.
- `Metrics` shares a two-second base sample across outputs. [Telemetry leases](Telemetry.md) can increase sampling while a consumer is active. Disk and temperature discovery run every 30 seconds. The control panel consumes the uptime in the same sample. `NetworkLease` counts active users of `NetworkRoute`. The first user requests a snapshot and starts one ip monitor. Route events are coalesced for 90 ms. The last user releases the subscription.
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

### Playback isolation in XIII.VII

MediaSession exposes track identity separately from time. Reading position, handling position notifications and the one-second timer require a MediaWatch. The launcher keeps a single transport during the mounted session. Hiding the row releases its watch and unloads the graph. Only an already visible spectrum can keep its shared capture for up to 680 ms over a brief query change. Losing presentation, playback, space or permission to show the spectrum drops that lease. Closing or locking never waits on this timer.

A moving wave dirties the composited surface even with a static result tree. AuraSlider accepts an optional sampled phase for the compact transport. Each tick translates the existing curve by elapsed time. It does not generate a path or drive the search model. Other sliders retain the scene graph animator. Motion policy, seeking, spectrum sampling, shared host and corner clipping remain independent.

A launcher layer waits for keyboard activation before arming the Hyprland focus grab. If the compositor misses the initial request, an inactive launcher may reoffer exclusive focus once. A layer that has already taken the grab cannot repeat this on ordinary focus loss. The Controls media deck now exists only when a player and visible Controls need it. Its Loader owns the component directly so an incubating child cannot outlive an outgoing Controls page.

The app index is bounded by DesktopEntries and rebuilt from AppCatalog changes including action metadata. Provider configuration is derived from order and overrides. Search options exclude purely visual edits. Stable result arrays avoid redundant ScriptModel updates. Clipboard reader sessions opt out of delegate pooling. Thumbnail requests have a separate invalidation counter. Outstanding worker operations are tracked by operation and token, so completed work needs no cancellation IPC. The launcher’s existing worker now also folds the packaged emoji catalog on demand and prefilters exact, prefix, recent and keyword candidates. Only bounded candidates reach QML for scoring. The in-process picker still loads independently. There is no cache of user queries or new resident process.

The per-output LauncherPopup hosts a LauncherEngine only while its content is mounted. The engine consumes the shared catalog, Hyprland models, clipboard readers, emoji data, Music bridge and Files preferences. Its asynchronous workers have separate identifiers for searches and preview images. Stable rows feed Quickshell ScriptModel and a virtualized ListView. A manually navigated result is retained by provider-qualified ID while later groups arrive.

LauncherConfig stores version-compatible JSON fields inside DesktopPrefs.launcher. LauncherRegistry describes sources and defaults. Providers produces ranked rows. LauncherActions validates and dispatches action keys. Commands and settings targets are data in Actions.js. The launcher has no general command interpreter. Process discovery uses Metrics and keeps a separate request token.

A Music request leases the MPD catalog until the launcher changes source or closes. The bridge keeps the catalog when the Music window still needs it. A separate short-lived Python worker handles local filesystem requests, thumbnail generation and desktop entry resolution. It uses JSON lines on private pipes, a bounded worker pool and cooperative cancellation. Launcher closure releases clipboard readers, media leases and the helper. See [provider development](Launcher.md#adding-a-provider).

## Aura Monitor

The bar hosts a Loader on the selected output. Monitor owns navigation, settings, optional sustained alerts and recording summaries. MonitorPanel uses PanelFrame for stacking, focus, pinning and transitions. Its final unmap releases the surface. MonitorDesk owns short-lived readings and history. Dashboard, Details, Tasks and Options load by page. Studio edits a validated grid. Task rows use stable process identities in ScriptModel. Only a selected live process requests detailed counters. Management remains a separate Python module loaded by the sampler on explicit confirmation.

The installer links the quickshell directory and reads the bundled shortcut table through the existing Hyprland Lua entry. No extra installation step, daemon or permissions are needed. See [Monitor](Monitor.md) and [Telemetry](Telemetry.md).
