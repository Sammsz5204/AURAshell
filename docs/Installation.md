# Installation and recovery

For **XV.I 0.13.1** and Aura CLI 0.1.0 see [binary installation and recovery](Distribution.md). This page covers the separate source workflow. Use one manager at a time.

AURAshell XV.I targets Arch Linux with Hyprland Lua configuration, a Wayland session, Quickshell 0.3.2, Qt 6 and M3Shapes. The canonical remote is [Sammsz5204/AURAshell](https://github.com/Sammsz5204/AURAshell.git). Run as the desktop user. The Python installer leaves packages unchanged. Aura CLI supports `install --with-deps`.

## XV upgrade

Version 0.13.0 uses the existing Quickshell directory, services and runtime packages. The installer already links this directory. Keep your current composition and shortcuts. No migration script runs. Explore [Gesture Studio](Gestures.md) and save only when ready.

If an edge is hard to reach or a Zen profile hides the bar, use the existing launcher shortcut and search for `s: gestures`. A terminal can run `qs -p ~/.config/quickshell ipc call gestures disable` to switch off all gestures while retaining profiles. This also removes the temporary Zen override. A previous XIV shell ignores the separate gestures.json file. Restore the complete previous source together with its matching VERSION if reverting. Close panels and Music and wait for file transfers or capture jobs to finish before restarting. Keep your state directory.

## XIV upgrade

0.12.0 uses the same Quickshell config link, state identity and dependencies. The supplied Hyprland Lua config marks the login launch with `env AURA_SESSION_START=1 qs -n`. If you maintain your own autostart, use this command once at login and ordinary `qs -n` for manual starts. Keep the environment flag local to that command. The `aura-startup` layer rule leaves its fade to Quickshell.

Existing preferences need no conversion. Save work, finish transfers and close panels before switching versions while unlocked. Restore both the previous Hyprland Lua file and the previous shell sources together for rollback. Preserve your config links and XDG state. 0.11.3 ignores the new group and may drop it on its next preference write.

## XIII.VII upgrade

0.11.3 uses the same config link, package set, schema, shortcuts and service processes as 0.11.2. The extra playback probes are optional development tools. Save work and close panels before restarting the shell. To go back, restore the exact 0.11.2 source snapshot including local edits, then restart through the same config link. Keep the state directory in place.

## XIII.VI upgrade

The existing Quickshell link includes the surface host, the local Steam reader and the Game Hub. No new required packages. The rounded content clip uses Quickshell.Widgets. Set the two optional game shortcuts only after updating the utilities Lua command table. No default binding changed. No data migration is required. Version 0.11.2 keeps schema 1. Close the panels, save edits and return to automatic Game Mode before restoring a source snapshot. Restore the exact 0.11.1 tree and restart through the existing link. Older versions can omit newer game preferences on their next save, so keep a separate backup of your state.

## XIII.V upgrade

The installer already links the complete quickshell directory. The new bar, motion settings and profile reader use existing runtime dependencies. Node is optional for the standalone geometry tests. No new package or compositor rule is required. Use the same symlink entry path so Quickshell retains its state directory. Verify the version of a checkout with `cat ~/AURAshell/VERSION`. The XIII.V sources report 0.11.1. Existing composition profiles load without conversion. Back up the working tree including untracked files and the active state directory before updating. To reverse, close panels and restore the saved XIII source while Quickshell is stopped and the session is unlocked. Restart using the same entry path. XIII reads the previous schema and ignores the new optional handoff policy. Keep a copy of edited profiles before saving in XIII.

For a layout problem, first try `qs -p ~/.config/quickshell ipc call composition classic`. See [profile recovery](Composition.md#storage-migration-and-recovery) before restoring source. For source recovery use a known-good snapshot of the exact preceding installation, including any unpublished work. Keep the shell unlocked and idle during a restart. Existing desktop preferences and the new composition file are separate.

## Preflight

For a fresh installation from the published repository, use the following once. Existing installations should use their verified local checkout directly.

```sh
git clone https://github.com/Sammsz5204/AURAshell.git "$HOME/AURAshell"
```

Run these from any directory.

```sh
python3 -B ~/AURAshell/scripts/install.py --check
python3 -B ~/AURAshell/scripts/install.py --check-update
```

The second command compares local and upstream HEAD without pulling. A matching HEAD says nothing about uncommitted work. Review `git -C ~/AURAshell status --short` and preserve local work before updating. Only apply reviewed updates to the canonical checkout. Rerun the checks and apply the links again when needed. A development checkout may contain unpublished changes. Cloning the current remote will omit those changes.

The installer resolves its own real path. Use `--dir` for an existing checkout or `--clone` for the fixed home destination when absent. It never clones into the current directory or an existing Git tree. The Java source launcher `java ~/AURAshell/scripts/AURAshellInstaller.java --check` delegates to the same Python entry point. Both legacy Java names remain compatibility symlinks. Use Python 3 for the normal installation.

The preflight checks Git, Python 3, PyGObject with GioUnix and GdkPixbuf, Quickshell, Hyprland tools, iproute2, Lua, Lua 5.1 with LGI, ImageMagick, Kitty, M3Shapes, a C compiler, Wayland scanner and the data-control protocol. The native clipboard helper uses the Wayland client library. GTK 3 provides icon lookup. The compositor config also expects a working PipeWire session, Hyprpaper, the configured policy agent and the user's existing authentication environment. Check the output and your hardware-specific Hyprland monitor and input sections. Optional features depend on MPD, Cava, FFmpeg, Poppler, GVfs, grim, slurp, hyprpicker, GTK launch tools or notification tools. See [Utilities](../UTILITIES.md) for fallbacks. Use `--fonts` with `--apply` to copy missing fonts from your own local hypr/Fonts directory if present. Font copies are independent of link recovery.

## Switch and verify

Finish transfers, review undo history, save edits and stop any recording before restarting. Leave the desktop unlocked. Check `qs -p ~/.config/quickshell ipc call lock isLocked` and `qs -p ~/.config/quickshell ipc call utilities statusRecording` on older versions. X.V also exposes `qs -p ~/.config/quickshell ipc call maintenance busy`. Never restart a locked session. Shut down only the installed instance with `qs -p ~/.config/quickshell kill` just before switching, or migrate while logged out. Retire an old standalone wallpaper loop before switching. The new configuration owns its watcher.

```sh
python3 -B ~/AURAshell/scripts/install.py --apply
hyprctl reload
hyprctl configerrors
qs -n -d -p ~/.config/quickshell
qs -p ~/.config/quickshell ipc show
python3 -B ~/AURAshell/scripts/install.py --check
```

The last check should report zero pending links. The default config directory is `~/.config`. The installer respects XDG config and state paths. Some Hyprland bindings use the default config path, so verify them separately on custom deployments. Linked directories are btop, kitty, nvim, nwg-look, scripts, swaync, quickshell and hypr. Unrelated targets cause a refusal. Only after reviewing the entire plan, `--backup-existing` also permits moving existing directories or files into recovery storage. Renaming a directory across filesystems fails safely. The installer records previous link strings, then switches each link by atomic rename under an installation lock. The set of links is recoverable as a group, with a small interval between replacements.

## Recovery

Save the exact path printed as **Recovery journal**. It lives under `$XDG_STATE_HOME/aurashell/backups` or `~/.local/state/aurashell/backups`. Each migration has its own directory. A second run with no changes produces no new journal. While unlocked and idle, stop only the installed instance as above. Substitute your journal for the example path.

```sh
python3 -B ~/AURAshell/scripts/install.py --rollback /absolute/path/to/links.json --apply
hyprctl reload
hyprctl configerrors
qs -n -d -p ~/.config/quickshell
```

The journal can also recover an interrupted switch. It refuses to overwrite targets modified after migration. Review such a target manually. Recovery leaves all three repositories, generated colors in the new tree and current XDG user data in place. It does not restore old playlists or layouts over newer edits. The old wallpaper loop requires a working inotifywait. Do not relaunch that loop when the command is absent.

The former active checkout at `~/SamDotfiles/scripts/SamDotfiles` and the separate outer `~/SamDotfiles` are recovery copies. The outer directory contains the nested checkout and its own uncommitted work. Retain both until every old link is retired, unique work is independently archived, the release is preserved, and recovery is no longer needed. Inspect both Git statuses and ignored files before considering any later manual cleanup. No cleanup is automatic.
