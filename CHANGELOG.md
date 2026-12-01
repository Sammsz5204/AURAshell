# Changelog

## Unreleased

### Added

- Lockscreen Studio adds six editable presets and ten widget types, with a shared preview, grid snapping, resizing, keyboard controls, undo/redo and named layout storage. The Studio can preview media availability, authentication focus, light and dark colors and three aspect ratios.
- The lock surface can display a dedicated wallpaper, solid color or tonal gradient. System metrics and media are shared with the shell. Optional weather uses a manually entered city and the spectrum listens only during playback.

- AURA Settings previews the desktop and lock clock, extracts three wallpaper palettes, and applies wallpaper, contrast, transition duration, clock style and size. About displays the local version, Git revision and runtime information.
- The first AURA pass added MPD and MPRIS playback controls, an editable control center and a themed notification center. These features were present in the working tree before formal versioning began.

### Changed

- The lock background now uses wallpaper or theme colors. The session lock request no longer captures the unlocked desktop. The editable grid is clipped above the existing authentication area.

- Volume now uses a speaker inside a thick split track with a separate vertical handle. Playback progress uses a thick wave, a straight remainder and an end dot. Pointer seeking commits on release.
- Standalone bar buttons have balanced silhouettes. Connected controls use rounded outer ends, smaller inner corners and animated selection feedback.
- The settings tile opens AURA Settings. The original Hyprland configuration editor remains available under About.

### Fixed

- Panel Escape handling now follows keyboard focus. The old global shortcut could crash Qt during shell shutdown. The picker and Studio survived repeated private-session restarts, and Escape closed Settings, controls and the launcher.
- A cached wallpaper image now supplies the blurred background. The 4:3 preview fills correctly at its right edge.

- The emoji picker displays and copies full Unicode sequences, searches English and Portuguese names, aliases and keywords, and remembers the last 24 distinct selections. Clipboard bytes were verified for wilted flower, a variation selector, a skin tone, a flag and a ZWJ sequence.

- The first pass corrected MPD time parsing, seeking, tray submenu activation and named-workspace clipping. These fixes were verified on the installed desktop.

### Performance

- Across two cold starts per build on a private 1920 × 1080 output configured at 100 Hz, AURA III averaged 200.8 MiB RSS and its immediate backup averaged 212.5 MiB. Five-second idle samples ranged from 0.2% to 0.6% of one CPU core.
- In six-second warm samples, the static Studio used 277.3 MiB and 0.17% of one core. A lock presentation with media playing used 252.9 MiB and 0.50%. With the spectrum enabled, the shell used 2.00% and CAVA added 1.67% and 14.0 MiB. CAVA exited when the presentation was hidden or motion was reduced.
- Loading the wallpaper settings page on demand reduced the median time to the first Studio frame from 80.5 to 44.5 ms across eight openings per run. The final median and 95th-percentile frame-swap intervals during opening were 12 and 25 ms.
- The first pass averaged 203.8 MiB cold RSS across two starts, versus 202.7 MiB for its backup. On a private 1920 × 1080 Hyprland output at 100 Hz, the refined launcher and control center had 11 ms median frame-swap intervals and 20–21 ms 95th percentiles.
- AURA II averaged 207.2 MiB cold RSS across two starts, versus 207.8 MiB for its immediate backup. Both ran on the same isolated 1920 × 1080 Hyprland output at 100 Hz with a private PipeWire sink. Measured after three seconds of startup and six seconds idle.
- Across repeated panel openings at 300 ms toggle intervals, the final median / 95th-percentile frame intervals were 11 / 20 ms for the launcher, 12 / 22 ms for controls and 11 / 21 ms for Settings. Caching sampled palettes by image revision reduced the worst Settings interval observed in these runs from 138 to 35 ms. The music wave updates on playback or layout changes.

The repository had no release tags at the introduction of VERSION. The initial development version is a baseline for future releases. Earlier unversioned work is identified above.
