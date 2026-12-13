# AURAshell

**AURAshell XV.I · 0.13.1** ships with Aura CLI 0.1.0. [Install and recover](docs/Distribution.md) on Arch Linux without a Rust toolchain.

The bar has more space for workspaces and apps. Adjust volume to see the transient indicator. Choose its corner in **Composição → Painéis → Volume**. In **Gestos → OSD**, arrange modules and power buttons or choose a local transparent image or GIF. Decoration starts disabled.

**AURAshell XV · 0.13.0** introduced [Gesture Studio](docs/Gestures.md) in **Settings → Gestos**. Gestures start disabled. Enable **Classic Session** and save to try it. Hover halfway down the right edge, then pull the volume control left. The slider travels with your pointer and the session actions appear behind it. Drag back to contract. For a blank starting point, choose **Perfil → Empty**. [Measurements and limits](docs/GesturePerformance.md).

A modular desktop environment for Hyprland on Arch Linux. Quickshell hosts the bar, launcher, notifications, lock screen, settings studios, utilities, desktop widgets, Aura Music, Aura Files, Aura Monitor and Game Hub.

**AURAshell XIV · 0.12.0** restores the [full-screen startup indicator](docs/Startup.md). Open **Settings → Inicialização** for the live preview, shape sequence, palette and reveal. The shell follows the first desktop frames and skips development reloads by default.

**AURAshell XIII.VII · 0.11.3** improves [launcher responsiveness during playback](docs/Launcher.md#playback-and-search). [Performance measurements](docs/Performance.md) cover MPD, external MPRIS, spectrum, search and scrolling.

XIII.VI introduced [Game Hub and Game Mode](docs/Gaming.md). Use **cmd: open game hub**, **g: installed** or **s: gaming profiles**. Compatible panels share a native host when you navigate between them.

Use the gear in Controls to open Settings in place. Back returns to Controls. Drafts survive navigation for the current shell session. For [Fluid Desktop](docs/Composition.md), go to **Settings → Composição** or type `cmd: open bar studio`. Arrange bars on any edge, set up independent frames and choose the placement of each popup. Classic Islands remains the default. A popup only joins a real surface. Run `qs -p ~/.config/quickshell ipc call composition classic` for the rescue layout.

[Aura Monitor](docs/Monitor.md) provides detailed resource telemetry. Press **Super+Shift+M** for the dashboard or open **Super+A** and type `p: cpu`. Monitor Studio edits and saves named dashboards. The existing Linux sampler supplies both the desktop and the Monitor panel.

**Super+A** opens local search and actions. Try `m: aurora`, `c: 128*32`, `s: movimento` or `t: timer 5m`. Press Ctrl+J for actions or Ctrl+Space to browse sources. Customize the launcher in AURA Settings → Busca.

[Launcher guide](docs/Launcher.md) · [Install and recover](docs/Installation.md) · [Architecture](docs/Architecture.md) · [Utilities](UTILITIES.md) · [Tests](docs/Testing.md) · [Measurements](docs/Performance.md) · [Changelog](CHANGELOG.md)

## ✨ Highlights

- **Hyprland** configured with its Lua configuration system
- **Quickshell** for the status bar, widgets, system panel, taskbar, tray, volume controls and other desktop UI
- **Dynamic theming** generated from wallpapers
- **Hyprpaper** for wallpaper and optional legacy Hyprlock configuration
- **Super+A** for the native launcher and **Super+E** for Aura Files
- **Kitty** as the terminal
- **Neovim** configured with LazyVim
- **Aura Monitor** for hardware and process inspection, with btop available in the panel editor
- Custom scripts for wallpapers, colors, network statistics, Cava and system utilities

## 🖥️ Stack

| Component | Choice |
| --- | --- |
| OS | Arch Linux |
| Compositor | Hyprland |
| Shell / UI | Quickshell |
| Terminal | Kitty |
| Launcher | Quickshell |
| Editor | Neovim / LazyVim |
| System monitor | Aura Monitor · btop |
| Notifications | AURA native Quickshell center |
| Wallpaper | Hyprpaper |
| Lock screen | Native Quickshell session lock |
| Audio visualizer | Cava |

### AURA notifications

Use the bell in the bar or run `qs ipc call panels notifications`. AURA Settings controls banner placement, duration, sounds, muted applications, history size and lock privacy. Opening the center marks the displayed history as read. Under strict lock privacy, new notifications are discarded. History and desktop preferences use versioned JSON files in Quickshell’s per-shell state directory.

The installed shell requests the notification bus name at startup. If the user’s SwayNC service already owns it, AURA stops that running service and Quickshell takes over. Existing SwayNC files stay available. For rollback, restore the previous project files while the desktop is unlocked, restart that shell and start the user’s SwayNC service.


## AURA X · Aura Files

Use **Super+E**, search for **Aura Files** in the launcher, or choose **Arquivos** in the control center. The optional folder button on the bar opens the panel. Right-click it to jump to your home directory. Drag the logo or the lower right corner to move or resize the panel. The pin lets another window take keyboard focus without dismissing Files. The panel follows the focused monitor and clamps its saved geometry to the available area.

```sh
qs -p ~/.config/quickshell ipc call files open
qs -p ~/.config/quickshell ipc call files directory "$HOME/Downloads"
qs -p ~/.config/quickshell ipc call files reveal "$HOME/Documents/report.pdf"
qs -p ~/.config/quickshell ipc call files settings
```

| Keys | Action |
| --- | --- |
| Ctrl+L, Ctrl+F, Ctrl+H | Edit location, search, show hidden files |
| Alt+Left / Right / Up, F5 | History, parent directory, refresh |
| Ctrl+1 / 2 / 3 | Grid, list, compact |
| Ctrl+T / W, Ctrl+Shift+T, Ctrl+Tab | New, close, reopen, cycle tabs |
| F3, F11, Esc | Split, expand, dismiss the active overlay or close |
| Arrows, Shift+arrows, Ctrl+A, Space | Navigate, extend selection, select all, preview |
| Ctrl+N, Ctrl+Shift+N, F2 | New file, new folder, rename |
| Ctrl+C / X / V, Ctrl+Z | Copy, cut, paste, undo |
| Ctrl+D | Duplicate selection or pin current folder when empty |
| Delete, Shift+Delete | Trash, confirm permanent removal |

**Settings.** Open AURA Settings → Aura Files for start folder, session restore, view and density, home sections, sidebar, panel geometry, transparency, preview, storage, confirmation and bar options. Change Super+E in Utilities → Atalhos. Shortcut changes use the existing AURA backup and restore mechanism. Select folders and use the filter button to restrict a search. A drag inside Files copies by default. Hold Shift to move. Use clipboard copy/cut for transfers to other apps. Incoming drops accept local file URLs if the compositor delivers them. Outbound Wayland dragging is unavailable.

**Data safety.** A lazy Python worker runs queued operations separately from QML. Closing the panel lets transfers finish. Finish or cancel jobs before restarting the shell. A copy is staged on the destination filesystem before a non-overwriting rename. On Replace, the previous entry goes to Trash, including the whole previous folder. Folders are not merged. Moving across volumes keeps the source in its own Trash after publishing the copy. If that fails, check both locations. Recursion skips symbolic link targets. Recursive copies reject nested mount points and special files. Cancellation is cooperative between files and copy chunks. Completed items remain in place if a later item fails.

**Recovery.** Inspect the operations button for progress, conflicts or errors. The running worker keeps up to 20 undo groups for eligible creations, copies, renames, moves and trash operations. Changed or unavailable targets can block undo. Replacements, permanent deletion, emptying Trash, permissions and restoring from Trash have no automatic undo. Trash only lists accessible entries with valid metadata on the local and discovered mounted volumes. A missing restore parent must be recreated first.

**Storage and privacy.** The shell stores preferences and session data with DesktopPrefs. The Files worker stores up to 400 local activity records under `Quickshell.stateDir/files/activity.sqlite`. Home also reads local XBEL recents and samples up to 1,200 entries per common directory for modifications. No startup index is built. Standard thumbnail caches live under XDG cache. Video and PDF previews show a still or first page. Audio preview is limited to 30 seconds. Device actions depend on the session's available GIO services and authorization.

**Integration.** Requires Quickshell 0.3.2, the existing M3Shapes module, Linux renameat2, Python 3 with PyGObject, GioUnix, GdkPixbuf, shared MIME info and the existing Wayland data-control build tools. GVfs and UDisks2 provide device integration. Poppler and FFmpeg supply media previews. Kitty opens a terminal. Enable FileManager1 in Settings only if wanted. It requests an available bus name and uses the first local URI in a request. To add an optional user launcher, run `python3 ~/.config/quickshell/apps/files/backend/desktop.py install`. Use `remove` to undo that registration. These steps leave default applications intact.

Implementation references include [Quickshell PanelWindow](https://quickshell.org/docs/v0.3.2/types/Quickshell/PanelWindow/), [GIO volume monitoring](https://docs.gtk.org/gio/class.VolumeMonitor.html), [Trash](https://specifications.freedesktop.org/trash/latest/), [Shared MIME info](https://specifications.freedesktop.org/shared-mime-info/latest/), [Thumbnail management](https://specifications.freedesktop.org/thumbnail/latest/) and [FileManager1](https://wiki.freedesktop.org/Specifications/file-manager-interface/).

## AURA IX · Aura Music

Choose **Aura Music** in the launcher, click the music note in the bar or click the artwork in the control center. Right-click the note for the mini-player. The optional Aura Music tile is available in panel edit mode. In AURA Settings, open **Reprodutor → Configurar Aura Music**.

```sh
qs -p ~/.config/quickshell ipc call music open
qs -p ~/.config/quickshell ipc call music mini
qs -p ~/.config/quickshell ipc call music settings
```

| Shortcut | Action |
| --- | --- |
| Ctrl+F, then ↑ / ↓ and Enter | Search tracks, albums, artists and playlists |
| Space or Ctrl+Space | Play or pause in the player |
| Ctrl+← / Ctrl+→ | Previous or next track |
| F11 / Esc | Enter or leave fullscreen playback |
| Ctrl+M | Switch between player and mini-player |
| Ctrl+W | Close the window and keep listening |

**Library and playback.** Start the existing MPD daemon with a configured music directory and audio output. The default connection is 127.0.0.1 on port 6600. The bridge also reads MPD_HOST and MPD_PORT, including a Unix socket path. In **Configurações**, use **Atualizar MPD** to rescan. Select one or more indexed folders to filter the library or **Todas as pastas** to show everything. Change the root in MPD itself. Aura never moves audio files. The volume control uses MPD's mixer when available and the system output otherwise.

Use the checkboxes on tracks to add several songs to a playlist or queue. Each playlist keeps one entry per track. **Tocar tudo** appends the collection to the shared MPD queue and starts it, preserving earlier entries. Opening a single track reuses its queued copy. The bar, panel, widgets, lockscreen and media keys share the current media source. Use the source label in the media card to switch between MPD and external MPRIS players. Aura Music itself controls MPD. Closing the window releases the catalog and spectrum subscription.

**Privacy and personalization.** History, resume positions, favorites and playlists are local to this shell in `music/library.sqlite` under Quickshell's state directory. Preferences use the existing desktop preferences file. Disable history to stop further collection. Local lyrics use a matching .lrc or .txt beside the audio file. Online lookup is off by default. When enabled, opening **Letra** with no local or cached result sends the song title, artist and available album and duration to [LRCLIB](https://lrclib.net/docs). Click a timed line to seek. Track notifications are also opt-in.

**Runtime.** The shell runs one Python 3 standard-library bridge for MPD idle events, SQLite and asynchronous artwork and lyric work. It reads embedded artwork through MPD or uses a neighboring track image, cover, folder or front file. FFmpeg converts cache misses. Artwork and lyric files are cached under Quickshell's cache directory with a periodic 120 MiB trim. Disable dynamic colors to follow AURA's theme. Economy mode disables the spectrum and artwork motion and reduces image resolution and position updates. The existing CAVA service supplies the spectrum. Optional notifications use notify-send from libnotify. The Lua media keys fall back to playerctl when the shell is unavailable.

**Credits.** [PixelPlayerOSS](https://github.com/PixelPlayerHQ/PixelPlayerOSS) and [PixelPlayer](https://github.com/PixelPlayerHQ/PixelPlayer) informed the interaction and layout study. The implementation uses original QML and Python with AURA's existing controls and M3Shapes. No upstream code or assets are bundled.

## Installation

Run as your regular desktop user. From a verified release bundle containing the bootstrap, binary and checksums, run the following commands. Until a release is published, use the [source installation guide](docs/Installation.md).

```bash
bash bootstrap.sh .
"$HOME/.local/bin/aura" doctor
"$HOME/.local/bin/aura" install --dry-run
```

Read the [CLI and recovery guide](docs/Distribution.md) before applying. Installation switches eight configuration directories including Hyprland. Review monitor and input settings and use a logged-out TTY for changes. Use `aura install --with-deps --dry-run` to preview optional Pacman installation of required packages. Existing source installations can keep their current links.

## Source tree

- `quickshell/core` owns settings, IPC and shared services.
- `quickshell/design` holds reusable Material 3 Expressive components.
- `quickshell/shell` contains the bar, panels, launcher, desktop, notifications, lock content and settings.
- `quickshell/apps` contains Music, Files and Monitor with their Python backends.
- `quickshell/tools` and `quickshell/utilities` provide the utility surfaces and their existing helpers.
- `scripts`, `hypr` and the companion configurations integrate the desktop. `tests` runs separately from the installed shell.

## 📜 License

See [distribution notes and outstanding asset permissions](docs/Distribution.md#distribution-review). No repository-wide license has been declared.

## AURA Settings and local releases

Open **Controles → AURA Settings**, or run `qs ipc call panels settings`. Select an image from `~/Pictures/Wallpapers`, preview its palette, then choose **Aplicar**. Open **Lockscreen Studio** for the clock and widget preview. **Sobre** shows the local revision, runtime, changelog and the original Hyprland configuration editor.

Wallpaper choices are per output. Appearance preferences are stored in Quickshell's per-shell state directory. **Sistema** uses the existing wallpaper generator's colors. The transition duration can be set to zero.

The canonical development version lives in [VERSION](VERSION). [CHANGELOG.md](CHANGELOG.md) documents the unversioned AURA work and subsequent changes. Use Semantic Versioning for future releases. Record changes under Unreleased, then update VERSION and move the applicable entries into a dated section when preparing a release.

## AURA III · Lockscreen Studio

Open **Controles → AURA Settings → Lockscreen Studio**. The left column adds modules. Click a module in the preview or select it in the inspector to edit its properties. Drag the module to move it and drag its lower-right handle to resize it. A free neighboring module can exchange positions when both rectangles fit. The arrow and size buttons provide the same operations. With the preview focused, use the arrow keys to move, Shift + arrow keys to resize, and Delete to remove.

Start with **Expressivo**, **Celeste**, **Pixel**, **Mínimo**, **Mídia** or **Sistema**. Choose **Ampliar** for a larger preview. Change the name and choose **Aplicar layout** to save or rename a composition. **Duplicar layout** starts an independent copy. Undo and redo operate on the working draft. **Cancelar** discards it. The Fundo tab controls the desktop or dedicated wallpaper, fit, alignment, dimming, cached blur, spacing and reduced motion.

The registry contains six clock styles, a localized date, calendar, media, system metrics, network/audio/battery status, profile, plain text, weather and spectrum modules. Playback metadata and controls have separate switches. The weather module uses Open-Meteo only after a city is entered and caches results for 30 minutes. The optional spectrum uses CAVA on the default output monitor at 12 updates per second while media plays. Preview data is simulated. The lock background uses the current monitor's wallpaper, a library image or theme colors.

The version 1 layout document lives in Quickshell's per-shell state directory as `lock-layouts.json`. It contains `active` and a list of named layouts. Each layout stores its backdrop and module records with stable IDs, logical grid coordinates and typed presentation options. The editor validates the registry and prevents overlapping modules. `LockCanvas.qml` and `LockWidget.qml` render both surfaces, with the authentication region clipped out of the editable grid. Layouts are shared across monitors. The default desktop wallpaper mode follows each output independently. Existing AURA II clock preferences initialize the clock until a Studio layout is saved.

The emoji shortcut opens a searchable Unicode picker. English and Portuguese names, keywords and common aliases work. Click a glyph or use Return to copy the complete sequence. Up/Down starts keyboard selection and Left/Right moves between glyphs. **Recentes** retains the last 24 distinct selections in `emoji-recent.json`. The bundled catalog uses Unicode Emoji 16.0 and CLDR 46 annotations. [Unicode data license](quickshell/data/UNICODE-LICENSE.txt)

Actual password verification remains a manual check by the desktop owner. Studio previews contain no credential field or authentication connection.

The AURA III delivery includes checksummed backups for the project and active configuration. In that delivery directory, `python3 rollback.py` previews the files to restore. After reviewing the list, `python3 rollback.py --apply` restores those files. The tool flags subsequent local edits for review. Personal layouts and emoji history live in the shell state directory and survive a code rollback.
