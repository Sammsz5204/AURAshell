# SamDotfiles

Personal dotfiles for my Arch Linux + Hyprland setup.

This repository contains the configuration I actually use on my desktop, with a focus on a clean Wayland workflow, dynamic theming, custom UI components, and a frankly unreasonable amount of time spent making tiny things look nicer:) It lwk makes my head hurt more than when i'm thinking on an way to get coal into tf burner to generate electricity without blocking any of my machines on factorio. This complete revamp took a bit of time, but only god knows how it worked.

> **Current UI stack:** Quickshell
>
> Waybar and Eww were part of earlier versions of the setup. They have been retired in favor of Quickshell.

## ✨ Highlights

- **Hyprland** configured with its Lua configuration system
- **Quickshell** for the status bar, widgets, system panel, taskbar, tray, volume controls and other desktop UI
- **Dynamic theming** generated from wallpapers
- **Hyprlock** and **Hyprpaper** for the lock screen and wallpaper setup
- **Quickshell** for application launching, with a separate Rofi configuration available
- **Kitty** as the terminal
- **Neovim** configured with LazyVim
- **btop** for system monitoring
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
| System monitor | btop |
| Notifications | SwayNC |
| Wallpaper | Hyprpaper |
| Lock screen | Hyprlock |
| Audio visualizer | Cava |
| GTK settings | nwg-look |
| Music | MPD + rmpc |

## 📁 Structure

```text
SamDotfiles/
├── btop/          # btop configuration
├── hypr/          # Hyprland, Hyprlock, Hyprpaper, fonts and colors
├── kitty/         # Kitty configuration and colors
├── nvim/          # Neovim / LazyVim configuration
├── nwg-look/      # GTK appearance settings
├── quickshell/    # Main desktop shell and UI components
├── rofi/          # Rofi configuration
└── scripts/       # Install, wallpaper, theming and utility scripts
```

### Quickshell

The current desktop UI lives in `quickshell/`.

It is split into reusable QML components rather than one enormous file that future me would eventually have to fear. The shell includes things such as:

- top bar
- clock
- taskbar
- system statistics
- system panel / popup
- tray
- volume controls
- idle inhibitor
- reusable buttons and animated components

The entry point creates a bar for every connected screen automatically, so monitors do not need to be manually listed in the shell configuration.

## 🎨 Dynamic theming

The setup uses the current wallpaper as the source for its color palette.

The scripts in `scripts/` handle color extraction and theme generation, with the resulting colors being consumed by Hyprland and the UI components.

The general flow is:

```text
Wallpaper
   ↓
Color extraction
   ↓
Generated palette
   ↓
Hyprland + Quickshell + other configs
```

Because choosing colors manually became too primitive. JKAKBAKSBDKAJJ

## 🚀 Installation

> **Warning:** these are my personal dotfiles. They are not a universal Arch Linux setup. Read the installer before running it, especially if you already have files in `~/.config` that you care about.

Clone the repository:

```bash
git clone https://github.com/Sammsz5204/SamDotfiles.git
cd SamDotfiles
```

Run the installer:

```bash
./scripts/install.sh
```

### Manual setup

If you prefer not to let a shell script rearrange your home directory, each directory can also be installed manually by symlinking it into `~/.config`.

For example:

```bash
ln -s "$PWD/hypr" ~/.config/hypr
ln -s "$PWD/quickshell" ~/.config/quickshell
```

## ⚠️ Notes

- This repository targets **Arch Linux**.
- The configuration assumes **Hyprland on Wayland**.
- Some paths and commands are specific to my machine and may need adjustment.
- The configuration is a work in progress and will change as the setup evolves.
- Old Waybar/Eww files may still exist while the repository is being cleaned up, but **Quickshell is the active UI implementation**.

## 📸 Screenshots

Screenshots will be added here as the rice stops changing every five minutes. :)

## 🛠️ Philosophy

I don't really aim for a "minimal" setup. I aim for a setup that feels coherent, is reasonably maintainable, and does what I want without making me fight it every time I change something.

This repo is primarily a backup and a record of the setup, but parts of it may be useful as references for other Hyprland / Quickshell users.

## 📜 License

See the individual project directories for their respective licenses. Configurations and scripts in this repository are provided as-is.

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
