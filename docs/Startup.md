# Startup in AURAshell XIV

Open **Controls → Settings → Inicialização**. The preview uses the same native M3Shapes component as the full-screen indicator. It keeps running while the editor is visible so you can try changes even if the startup screen is off.

- **Exibição** controls login, manual restart and configuration reload independently. Login and restart are on by default. Reload is off. You can disable the entire screen, skip the reveal or turn off the entrance of bars and frames or desktop widgets.
- **Indicador** lets you select a slot and replace its shape, add or remove slots, and set size, rotation period, morph period and easing. Use two to eight slots and at least two different shapes. Lower periods produce faster motion. Global motion speed applies.
- **Cores** offers theme roles and custom six-digit hex colors. The AURAshell wordmark is optional. Default colors use the base and primary roles from the last available wallpaper palette and active light or dark scheme.
- **Restaurar padrão** resets the draft. **Salvar** writes the complete group through DesktopPrefs in one transaction. Leaving the page parks an unsaved draft until this shell process ends or the configuration reloads. A failed write exposes the shared retry action.

The global reduced-motion preference takes precedence. Choose a static indicator or skip it entirely. Motion for bars and widgets also respects the respective global panel and widget switches.

## What happens at launch

The Hyprland start hook runs Quickshell immediately, alongside Hyprpaper. Only that invocation sets `AURA_SESSION_START=1`. Manually launching Quickshell uses the restart preference. A process-local marker identifies ordinary file watcher and IPC reloads. No additional service, wallpaper decode or palette generation is needed for the splash.

The original indicator from revision `5355927` used Cookie9Sided, Cookie6Sided, Pentagon and Pill. XIV retains that order, a 120 px default size, a 900 ms rotation and a 580 ms change of shape, with a continuous morph and scale pulse. A fast machine can finish before one cycle completes.

The cover is a non-exclusive Wayland overlay per screen with an empty input mask and no keyboard focus. It yields to session locking. It provides no authentication or privacy protection. The shared reveal starts when the desktop component has loaded and all visible strips have submitted a packed frame on the attached screens. A composition with no visible strips needs only its registered host. Optional app backends and wallpaper completion do not block the reveal. The default 300 ms reveal runs while the desktop accepts input.

A five-second watchdog releases the cover if readiness stalls. Like other Qt timers it runs on the event loop and can fire late under load. If it fires, inspect `qs log -p ~/.config/quickshell --no-color` for `desktop frame timeout` and earlier QML errors. Disabling the screen leaves service startup and session locking unchanged.

See [reproduction steps](Testing.md#startup) and [version recovery](Installation.md#xiv-upgrade).

## Startup measurements

December 12, 2026. One private Hyprland session, one 1920 × 1080 headless output at 100 Hz, Quickshell 0.3.2. The [raw measurements](startup-measurements.json) cover one cold QML cache and two repeated launches per mode. Values below are medians. They start at process launch. A physical login, boot, disk cache flush and monitor scanout were outside these tests.

| Mode | Indicator swap | Packed bar | CPU to bar | CPU to end | Peak PSS | Retained PSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| XIII.VII | — | 835 ms | 850 ms | 850 ms | 172.5 MiB | 172.5 MiB |
| XIV disabled | — | 859 ms | 910 ms | 910 ms | 166.6 MiB | 166.5 MiB |
| XIV enabled | 414 ms | 887 ms | 1020 ms | 1110 ms | 155.6 MiB | 149.8 MiB |

CPU time sums user and system ticks of the Quickshell process across cores. The end marker is the reveal finish or the first bar frame when no cover is present. PSS comes from Linux smaps_rollup, sampled at roughly 20 ms intervals until 1.25 seconds after the bar frame. The peak is a sampled maximum. Drivers and Qt can retain allocations after the window is destroyed.

The median reveal finished at 1182 ms. Test probes confirmed surface destruction at a median of 1182 ms. In separate runs, launcher keyboard focus arrived at 1128 ms with the cover and 1173 ms without it. These are single focus checks and include IPC and launcher construction.

The previous Lua login hook also slept for two seconds before the measured process start. XIV removes that wait. In this sample the median bar time with the cover was 28 ms higher than with it disabled. Times vary with desktop load. A full login speedup cannot be inferred precisely from a nested session.
