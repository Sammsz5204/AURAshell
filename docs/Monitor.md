# Aura Monitor

Use **Super+Shift+M** to toggle the dashboard. Change the binding in **Utilitários → Atalhos**. You can also use the Aura Monitor tile, click CPU, RAM, disk or temperature in the bar, or add a **Sistema** widget in Desktop Studio. The widget reuses its existing compact and single-metric layouts. The btop terminal tile is available in the panel editor.

Drag the header to move, the lower right corner to resize, and use the pin to work with another window. The saved rectangle is clamped to the current output. Expand fills the available workspace. The sidebar becomes an icon rail in narrow panels. Escape backs out of a process confirmation, selection or filter before closing the panel. Locking closes Monitor.

From **Super+A**, try `p: firefox`, `p: qs`, `p: cpu`, `p: memory`, `cmd: monitor sensors`, `s: cpu graph` and `s: monitor layout`. For other shell modules, call `Monitor.open("gpu")`. IPC is limited to navigation.

```sh
qs -p ~/.config/quickshell ipc call monitor toggle
qs -p ~/.config/quickshell ipc call monitor open processes
qs -p ~/.config/quickshell ipc call monitor close
```

Page IDs are `overview`, `cpu`, `memory`, `gpu`, `storage`, `network`, `processes`, `sensors`, `system`, `bench`, `studio` and `settings`.

## Read the dashboard

Select a tile to inspect the corresponding page. A dash means unknown, unavailable or waiting for another sample. CPU on the dashboard is whole-machine utilization. In the process table and Aura recorder, 100% represents one logical CPU. RSS counts resident pages, including shared pages. PSS in the inspector apportions shared pages.

Memory shows the Linux-visible total and the estimate available for applications. The GPU page separates the driver's VRAM accounting, which includes the graphics reservation on this APU, from GTT usage and its shared-memory limit. Do not add the GTT limit to installed RAM. Network totals are per interface, with IPv4 when available. Disk activity is estimated from physical device counters. The sensor page lists detected channels. Edit the text field to rename one, use the eye to hide it and **Ver todos** to bring it back.

The pause button freezes history and plotted samples. Current values and enabled services continue updating. The software redraws charts on samples, layout changes and theme changes. Time plots show recent history collected during the current panel session. Reopening starts fresh. Histograms count readings in equal-width bins. Bars show readings in order. A dual graph uses the same scale for two metrics of the same unit. Dynamic scales use the displayed range. Missing history stays blank.

## Build a dashboard

1. Open **Studio** and choose Hardware, Minimal, Gaming, Development, Processes or Full telemetry. Processes emphasizes the shell family. The live task list is a separate page.
2. Select a module. Drag it onto another module to reorder, drag the corner marker to resize or set the column and row counts. The grid packs left to right and adapts to available width. Use the arrows for moves beyond the viewport.
3. Add with **+**. Duplicate or remove from the module toolbar. Choose a metric or sensor, chart style, secondary series where applicable, time window, sample interval, label, color, corner style, type size, decimal precision, opacity and motion. The per-core style selects CPU. Hidden modules remain selectable in Studio.
4. Name the layout and use the save icon. Edits are live drafts until saved. Saving an existing personal name updates that layout. Switching presets or closing discards unsaved edits. Built-ins remain available. Limits are 16 personal layouts and 32 modules each.
5. Export writes a local JSON file in `~/Documents/Aura Monitor`. To import, place the file there and enter its basename. Use a unique layout name. Only version 1 data is accepted. The decoder copies known fields, bounds geometry and ignores unknown style fields. The file size limit is 64 KiB.

## Inspect processes

Search the current user's processes by PID or letters in order. Sort with a column header, drag the header divider to resize and use the columns button to choose fields. Scroll horizontally for wide tables. The tree connects visible parent and child PIDs. The application view groups by executable path. Shared interpreters can group unrelated applications. Ctrl-click selects several rows to total RSS or copy PIDs. Actions always target one process.

Select a row for live CPU, RSS, PSS, shared memory, state, thread count, open descriptors and disk bytes. Expand for command line, cgroup, up to 48 thread names and limits. Command lines can contain secrets. Focus a matching Hyprland window, copy the PID or path, or reveal the executable in Aura Files.

Every signal and nice change requires confirmation. **Encerrar** requests termination. **Forçar saída** can lose unsaved work. Suspending a process can stall applications that depend on it. Nice changes apply to the selected Linux task. Permissions may prevent restoring a previous priority. Known session processes are protected. See the [identity checks and limits](Telemetry.md).

## Alerts and recording

**Preferências** is also linked from **Utilitários → Sistema**. Set the panel opacity, interval and history window. One optional sustained alert can watch CPU or GPU temperature, CPU load, memory pressure or free space on the root filesystem. Alerts default to off. An enabled rule can sample while closed, pauses on lock and has a five-minute cooldown. A missing reading resets the duration. The root capacity cache updates about every 30 seconds.

**Gravações** records selected numeric metrics locally at a configurable interval. Start, stop and compare the last two sessions in stacked tables with minimum, maximum, median and arithmetic mean. Closing the panel stops recording. Each session retains its latest 3,600 samples in memory. Restarting the sampler clears them. CSV and JSON exports create new files in `~/Documents/Aura Monitor` without replacing existing files. Column names and units are listed in [Telemetry](Telemetry.md). AURA totals estimate a process family and cannot isolate an individual QML module.
