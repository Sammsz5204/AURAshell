# AURAshell XV.I · Aura CLI 0.1.0

## Arch Linux requirements

Use a regular account with Hyprland Lua, a working Wayland session and PipeWire. Tested against Quickshell 0.3.2. Run `aura install --with-deps --dry-run` to preview missing packages using local core and extra indexes. Remove `--dry-run` to confirm one `sudo pacman -S --needed` transaction. Only Pacman runs elevated. The CLI checks requirements again before linking. Optional tools are skipped. Resolve unavailable requirements such as M3Shapes separately. Rollback and uninstall leave system packages installed.

- Core packages include `git quickshell hyprland hyprpaper qt6-base qt6-declarative qt6-wayland python python-gobject gdk-pixbuf2 gtk3 lua lua51 lua51-lgi iproute2 imagemagick kitty wayland gcc pipewire wireplumber xdg-utils`. Install the M3Shapes QML module separately in the Qt 6 import path. The clipboard helper builds locally with Wayland scanner and the Qt data-control XML.
- Check your session's authorization agent. The Lua configuration starts the polkit-gnome agent and assumes HDMI-A-1 at 1920×1080, 100 Hz. Review those settings before login. Supply your own wallpaper at `~/Pictures/Wallpapers/wall.png` or edit the wallpaper configuration. Use a locally licensed Nerd Font for glyphs.
- Optional tools include mpd, mpc, mpd-discord-rpc, cava, ffmpeg, poppler, gvfs, grim, slurp, hyprpicker, libnotify, pavucontrol, btop and neovim. See [Utilities](../UTILITIES.md). Doctor checks commands, key imports and files. It cannot certify live services, monitor compatibility or authentication.

## Install

Use the [repository](https://github.com/Sammsz5204/AURAshell) release bundle once published. From the unpacked directory, run `bash bootstrap.sh .`. With no directory the script queries GitHub for the latest published release and checks its assets and fails if unavailable. Verify the publisher and digest independently. Checksums detect corruption but do not authenticate the publisher.

The script installs only `~/.local/bin/aura`. Add that directory to PATH. End users do not need Rust. Run `aura --version`, `aura doctor`, then `aura install --dry-run`. Dry runs do not fetch or change links. The normal source is the canonical remote's default branch HEAD at installation time. To use a trusted local Git repository instead, pass `--source /absolute/path` to install. Only committed HEAD is cloned. This becomes the update origin.

**Switch configurations while logged out of the graphical session.** Save work and stop transfers first. Run `aura install` from a TTY. Existing targets require explicit opt-in. Inspect `aura install --backup-existing --dry-run` before using `aura install --backup-existing`. This moves the original btop, kitty, nvim, nwg-look, scripts, swaync, quickshell and hypr targets into recovery storage. It preserves symlinks as links. The config and recovery directories must support same-filesystem renames. Repeating install verifies existing managed links.

Use the same HOME, XDG_CONFIG_HOME and XDG_STATE_HOME throughout. Defaults are ~/.config and ~/.local/state. Some shell shortcuts assume the default config path. No existing checkout is reset. Launch Quickshell through its usual config link to retain shell settings.

## Updates and recovery

- `aura update` checks the managed checkout for edits and fetches a separate generation if HEAD changed. Generated palettes carry forward. One symlink switches the full set. The command updates the desktop source only. To upgrade the CLI itself review a newer bundle and explicitly replace the old binary.
- `aura rollback` switches to the preceding generation. At the initial generation rollback restores the pre-install configuration. Each generation retains its own local files. Back up manual edits before switching. Shared runtime preferences are never rewound.
- `aura uninstall` restores original targets and removes only CLI-owned links. Later replacements block restoration. The executable, generations, prior checkouts and personal runtime state remain. All commands accept `--dry-run`.
- Inspect `$XDG_STATE_HOME/aurashell/cli/active` (default `~/.local/state/aurashell/cli/active`). The current link selects a version tree. The saved directory contains originals, and individual marker files record which targets existed. After interruption, inspect this directory and run `aura uninstall --dry-run`. If a marker or backup is inconsistent, preserve the entire directory and reconcile the named target before retrying. Never remove this state while links point into it.
- Previous Python installations retain their [own journal procedure](Installation.md). Avoid mixing managers.

## Distribution review

The Git origin used for this build is recorded in `cli/origin`. Verify it before building or forking. Maintainers can run `cargo build --locked --release --manifest-path cli/Cargo.toml` with Rust 1.89+ and `bash tests/cli.sh` on a provisioned Arch system. The workflow builds a review artifact only. Publish the binary and SHA256SUMS as individual assets if enabling online bootstrap.

**Outstanding before public source publication** — No project-wide license is present. Choose terms and confirm rights to third-party files. Earlier revisions contain SF Pro Display, Suisse Int’l Mono, StretchPro and a JetBrains Mono Nerd Font build under hypr/Fonts. The exact distribution permissions for these copies and the sources of hypr/wall.jpg, hypr/wall.png and hypr/estrela.jpg were not established. The current tree excludes them. Full Git history still contains earlier copies. Resolve historical redistribution permissions before public distribution. Tests use a synthetic two-color gradient. The GIF chooser stores a local reference only. No test GIF is bundled.

Retain [Unicode’s notice](../quickshell/data/UNICODE-LICENSE.txt) with the emoji data and [the Neovim configuration license](../nvim/LICENSE) with that subtree. See the Music credits in the README. These notices do not grant rights to unrelated assets.
