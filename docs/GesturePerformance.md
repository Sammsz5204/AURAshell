# Gesture Experience measurements · 2026-12-12

AURAshell 0.13.0 compared with XIV dff3247 on the same desktop, Quickshell 0.3.2, private Hyprland, one 1920 × 1080 headless output at 100 Hz, private audio, MPD and a synthetic track. See [reproduction](Testing.md#gestures). No video capture ran during timing. Loading, page sharing and the rest of the host desktop can affect these short observations.

## Resource use

Combined proportional set size and CPU for the shell, Music bridge and metrics worker. Active spectrum adds CAVA. CPU is a percentage of one logical core from process ticks over each interval. The compositor, MPD, private audio and test controller are outside this count.

| Workload | Seconds | Processes | PSS MiB | CPU % |
|---|---:|---:|---:|---:|
| XIV before development, idle | 4 + 4 | 3 | 177.65 / 177.65 | 0.50 / 0.00 |
| XIV repeat immediately after XV | 4 + 4 | 3 | 207.15 / 206.99 | 0.00 / 0.00 |
| XV disabled | 4 | 3 | 200.58 | 0.25 |
| XV Classic enabled, inactive | 4 + 4 | 3 | 204.80 / 204.79 | 0.25 / 0.25 |
| XIV repeat, Music and spectrum | 3 | 4 | 288.96 | 28.67 |
| XV Classic, Music and spectrum | 3 | 4 | 288.91 | 30.33 |
| Music window closed, MPD playing | 3 | 3 | 266.33 | 0.67 |
| Closed after first set of pulls | 2 | 3 | 268.02 | 0.00 |
| Closed after 18 more interactions | 3 | 3 | 264.34 | 0.00 |
| Distributed, seven inactive regions | 3 | 3 | 289.64 | 0.33 |
| Volume and live media spectrum drawers together | 3 | 4 | 294.71 | 35.67 |
| Distributed after launcher and drawer dismissal | 3 | 3 | 309.83 | 1.00 |

The most direct incremental measurement is **+4.22 MiB** for enabling Classic within the same XV instance. No new permanent process appeared. An earlier XIV/XV/XV/XIV four-launch comparison with gestures off showed 195.52 / 196.57 / 178.08 / 177.03 MiB. The two adjacent comparisons both put the disabled change near +1.05 MiB. The larger spread across independent desktops makes subtraction across unrelated launches misleading.

The seven-zone profile costs substantially more. A single compositor input band still requires a native layer and Qt window resources. Resting hover bands allocate their strip until approach. Drag-only handles reserve their travel envelope to stabilize the press coordinates. A 64 px input lane exists only during a pull. A dedicated layer per zone lets each stay small and transfer to a larger, interactive panel. The measured Distributed increase over warmed Classic was 25.3 MiB. In the combined run CAVA exited and CPU dropped after dismissal, but PSS stayed 20.19 MiB above the initial Distributed reading. The test does not separate graphics and QML cache retention from other allocations or establish long-term memory behavior. Classic showed no cumulative growth over the repeat sample.

## Direct manipulation

The first positive geometry sample followed pointer entry by 96 ms including the 70 ms dwell. The private virtual pointer then traversed the volume-to-session range in both directions four times while MPD was playing. Timestamps use millisecond resolution. Each matching rounded depth was paired with the latest preceding unused pointer sample in sequence. Four initial movements preceded the drag grab.

| Observation | Count | Median ms | P95 ms | P99 ms | Max ms |
|---|---:|---:|---:|---:|---:|
| Virtual pointer send to geometry | 276 of 280 | 1 | 5 | 12 | 21 |
| Send to next strictly later Qt swap | 276 | 8 | 15 | 22 | 23 |
| Qt frame swap interval during pull | 267 | 10 | 15 | 21 | 24 |

Pointer delivery, Qt scheduling, rendering and the synthetic sender cadence all contribute. Swap timestamps give an estimate of presentation timing. They cannot establish physical input-to-photon latency or prove which frame reached a monitor. The median matched a 100 Hz interval. The tail exceeded two intervals. Recordings were made separately at screencopy throughput.

## Playback and launcher

The external IPC benchmark sets the search field and reads the model 24 times per case. Its wall time includes process startup. Median silent / playing round trips were 42.95 / 56.17 ms in the initial XIV sample, 69.49 / 86.75 ms on XV and 56.75 / 58.94 ms in the subsequent XIV repeat. The two active XV drawers with Launcher measured 58.21 ms playing. The slower standalone XV IPC samples warranted an in-process comparison.

With a single warmed XV launcher, Music playing MPD and spectrum active, the latency probe ran a disabled / Classic / Classic / disabled sequence. A final block pulled the top media stage over the open launcher. All blocks edit the actual search field, spelling and erasing “aura” repeatedly, with a target cadence of 48 ms. The probe records time to the next Qt frame swap and waits for one before advancing.

| State | Edits | Median ms | P95 ms | Max ms |
|---|---:|---:|---:|---:|
| Gestures off | 96 | 14 | 30 | 38 |
| Classic idle | 96 | 13 | 30 | 35 |
| Media drawer and Music consuming the shared spectrum | 48 | 12 | 28 | 32 |

The paired sample showed no measurable typing penalty from enabling gestures. Differences of a few milliseconds are too small here to conclude a speedup. This measures changes to a focused text field and the next observed swap. It excludes physical key delivery and asynchronous provider completion. It cannot establish equal latency in every workload. The launcher kept focus after the media pull. The separate layer timing run above preceded the change to include active gesture windows in the launcher's focus grab. This typing test includes that change.

## Regression coverage

The private tests checked hover timing, drag progress, release, reversal, all four edges and corners, three insertion orders, thin handles, session confirmation with a counter, two outputs and disconnect during a grab, composition switching, lock/startup/gaming gates, shared spectrum release, layer handoff and editor persistence. A separate film pass exercised live and simulated motion. The automated suite substitutes the lock flag. No user session was locked or terminated to run these checks.

The existing benchmark and regression modes ran during development. These included the launcher, startup, monitor, composition, fluidity, cohesion, gaming, surface costs and all nine playback modes. The desktop regression rerun passed 33 checks, including clipboard, edited screenshots, Files, Music, notifications and reload. The first combined pass missed the edited PNG check. The monitor test now targets its actual private shell PID, and the render fixture waits for the bar after restarting. Both affected suites passed their reruns. The isolated desktop logs also include a portal registration warning and the existing Quickshell warning about Qt 6.12.0 at build time versus 6.12.1 at runtime. System packages were left unchanged.
