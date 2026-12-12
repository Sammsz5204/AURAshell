# AURAshell XI launcher measurements

December 11, 2026 · [Paired observations](launcher-measurements.json) · [Test procedure](Testing.md)

The 0.8.0 checkout at `1061bcf` ran first, followed by the XI launcher on the same nested Hyprland seat at 1920 × 1080 and 100 Hz. Each version had an empty preferences store and cold Quickshell cache. The OS cache, desktop load, shared memory and GPU caches were uncontrolled. The fixture contained three generated FLAC tracks with artwork and 301 documents. These samples preceded the final formatting and equal-score ordering fix.

| Measurement | X.V | XI |
| --- | ---: | ---: |
| Shell startup, ms | 895 | 757 |
| Idle helpers plus shell | 3 | 3 |
| Idle CPU over 4 seconds | 0.25% | 0.00% |
| Idle combined PSS, MiB | 195.27 | 189.03 |
| First launcher map, ms | 254 | 199 |
| Next two maps, ms | 139 / 115 | 183 / 147 |
| Open CPU over 2 seconds | 0.5% | 1.0% |
| Open combined PSS, MiB | 254.60 | 215.24 |
| 24 rapid input changes, CPU | 31.54% | 43.33% |
| Median IPC round trip, ms | 47.86 | 43.93 |
| Longest IPC round trip, ms | 76.17 | 77.04 |
| Closed CPU over 4 seconds | 0.50% | 0.00% |
| Closed combined PSS, MiB | 244.16 | 239.66 |

CPU uses clock ticks for the tracked shell processes present at both sample boundaries. 100% is one logical core. A zero reading means no measurable ticks in that window. Short-lived children and GPU work are outside this measurement. Mapping and typing include IPC client startup. X.V had no per-provider timing probe. Its comparison therefore covers the shared opening and typing workloads only.

Cold opening and memory improved in this pair. The two warm opens were slower, and rapid input consumed more CPU, about 0.47 versus 0.39 core-seconds. The universal workload searches multiple sources and draws previews. The engine reuses unchanged rows, skips entry motion during rapid input, limits per-source batches and delays slow sources. Repeating this on a large personal MPD library remains important. The earlier X.V report's 184 MiB idle sample varied even between X.V runs. The pair above measured 195 MiB for that same version. No new resident launcher process remained after close.

## Model timings

The XI engine starts the clock when it receives the query, including its 110 ms debounce for cold asynchronous sources. It stops when a model is published and when the current sources finish. Artwork decoding and compositor presentation are separate. One observation per row, in milliseconds.

| Query | First | Complete |
| --- | ---: | ---: |
| a · kitty | 1 | 1 |
| m · aurora, first catalog | 116 | 116 |
| m · céu, same catalog | 126 | 126 |
| f · Aurora, cold helper | 286 | 286 |
| s · movimento | 2 | 2 |
| c · 128*32 | 2 | 2 |
| p · qs, including CPU sampling | 252 | 252 |
| e · skull, first load | 180 | 181 |
| h · disabled | — | 4 |
| w · all workspaces | 17 | 17 |
| t · timer 5m | 2 | 2 |
| b · empty bookmarks | — | 1 |
| cmd · wallpaper | 3 | 3 |
| aurora · universal, default scope | 129 | 138 |

Separate interactive checks with opt-ins enabled produced clipboard results in 89–158 ms and a bookmark in 6 ms. A warm file lookup took 124 ms. The temporary Hyprland session reported the installed Qt 6.12.1 versus Quickshell build 6.12.0 warning and an intermittent portal registration warning. No packages were changed.

---

## Project AURA X.V performance report

December 11, 2026 · AURA X at `402e434` and the local AURAshell 0.8.0 source on the same Ryzen 5 3400G desktop. [Raw measurements](measurements.json) · [Reproduction](Testing.md)

## What changed

The original 5,000-file reproduction took 600.05–657.32 ms across three navigations. A separate private run after the first optimizations took 362.86–384.39 ms. A new-session repeat varied between 357.29 and 492.90 ms. Startup and memory also varied, so the primary comparison below reruns both trees back to back in one private session after retiring the live desktop's broken wallpaper monitor. The old code runs first. The compositor, D-Bus, audio server, MPD, fixtures, display and test probes stay the same. Shell state, thumbnails and Quickshell cache are reset between versions. The OS file cache, GPU caches and other process memory are uncontrolled. These are local observations, not statistical guarantees.

A new Settings loader trial produced no consistent memory reduction. It was dropped. The stable changes target bounded work, fewer redundant metadata calls, obsolete scan cancellation and event-driven service lifetimes.

## Paired timings

Wall time in milliseconds. Directory timings include IPC, path resolution, enumeration, sorting, JSON exchange and publication to the pane. The first app time ends at a ready model for Files or a presented window for Music. Panel times run through layer mapping. Launcher search includes the cost of starting the IPC client. The first launch has an empty shell cache. Warm launch is the median of two restarts. Panel and large-directory rows are medians of three requests. Search uses eight queries. Other rows are individual observations.

| Workload | AURA X | X.V |
| --- | ---: | ---: |
| First startup | 554.12 | 624.85 |
| Warm startup | 653.03 | 669.45 |
| Launcher map | 148.02 | 141.90 |
| Control center map | 163.35 | 152.21 |
| Search with IPC | 51.87 | 53.84 |
| Music first presentation | 222.34 | 201.87 |
| Files first listing, 32 items | 464.30 | 500.08 |
| 5,000 Markdown files | 519.41 | 319.15 |
| 12,000 files with eight extensions | 1082.33 | 521.12 |
| First ten thumbnail cache entries | 3633.21 | 3303.47 |
| Revisit JPEG folder, listing ready | 133.87 | 143.75 |
| Sparse 256 MiB transfer | 367 | 435 |
| Panel frame median | 10.01 | 10.05 |
| Panel frame p95 | 10.92 | 10.81 |
| Longest sampled panel frame | 58.23 | 76.44 |

Median listing time decreased **38.6%** for 5,000 files and **51.9%** for 12,000 files. Results were consistent in direction across runs. Search and first Files presentation were slower in this pair. Both startup measurements rose. The thumbnail return time measures navigation, not a complete second decode. No sustained disk throughput conclusion is possible from one short sparse transfer. The transfer manager and integrity checks were retained.

A temporary FrameAnimation sampled opening transitions in PanelFrame at 1920 × 1080, 100 Hz. The first delta per animation was discarded, leaving 521 and 512 observations. Median intervals are near 10 ms. There are long frames and the worst sample increased. This does not measure actual compositor presentation, isolated shader time, GPU memory or input-to-photon latency. No claim of locked 100 FPS is warranted.

## CPU, memory and active helpers

CPU is percent of one logical core. PSS and RSS are in MiB. The totals include Quickshell and identified persistent helpers sampled at both ends. PSS apportions shared pages. RSS double counts shared pages. External compositor, MPD daemon, audio server, transient IPC clients and short-lived helpers are excluded. Probe time, decoding and transfer duration vary. The clock tick granularity limits short idle estimates.

| Stage | CPU X → X.V | PSS X → X.V | RSS X → X.V | Processes X → X.V |
| --- | ---: | ---: | ---: | ---: |
| First four seconds after startup wait | 2.50 → 3.00 | 194.98 → 186.36 | 291.55 → 278.90 | 4 → 3 |
| Following four seconds at rest | 0.50 → 0.25 | 194.99 → 184.28 | 291.55 → 276.86 | 4 → 3 |
| Files after leaving images | 67.50 → 2.00 | 324.74 → 297.71 | 445.03 → 415.59 | 5 → 4 |
| Transfer | 95.37 → 96.59 | 336.93 → 314.70 | 458.98 → 433.46 | 5 → 4 |
| Visible player | 20.00 → 18.67 | 330.96 → 302.09 | 454.31 → 421.94 | 5 → 4 |
| Player with 12 spectrum bars | 31.00 → 29.66 | 335.08 → 307.05 | 465.65 → 433.23 | 6 → 5 |
| Music and Files | 33.00 → 33.00 | 356.49 → 328.51 | 492.07 → 460.41 | 6 → 5 |
| Playback after closing UI | 2.67 → 3.67 | 318.02 → 291.81 | 439.89 → 409.89 | 5 → 4 |
| Desktop layout editor | 3.00 → 3.00 | 344.17 → 313.52 | 469.32 → 435.85 | 5 → 4 |
| Three wallpaper cover transitions | 50.37 → 48.60 | 325.20 → 290.61 | 447.71 → 409.65 | 5 → 4 |
| After workloads | 0.00 → 0.00 | 325.20 → 290.61 | 447.71 → 409.65 | 5 → 4 |

At rest, Quickshell alone changed from 171.83 to 161.25 MiB PSS and 250.39 to 237.51 MiB RSS. Its CPU reading was 0.50% and 0.25%. Other observed helpers used 23.16 and 23.03 MiB PSS and both rounded to zero CPU. The legacy FIFO reader is absent on X.V. Earlier standalone startup samples ranged from 136 to 194 MiB combined PSS on X.V. A repeat with both versions immediately adjacent showed only a 1.1 MiB difference in the other direction. Memory savings depend on shared pages and previous workloads.

The two-second Files window starts 450 ms after leaving the image view. It tests the cost of finishing work that has lost its consumers. CPU fell from 67.5 to 2.0% in that window. It is not a general idle comparison. Cava still adds around 11 percentage points of one core during visible playback, and the background playback sample rose by one point. The desktop editor sample is unchanged. The wallpaper sample measures the transition cover with a local image, separately from color extraction. The post-workload sample still includes the Files worker with an undo group.

## Installed desktop and source inventory

The running user desktop was sampled for approximately eight seconds on each side of migration. The old watcher could not find inotifywait and unconditionally ran the generator. Its children used 4.48% of a core. Quickshell registered 52.52% plus 26.51% in exited children during that disturbed window. After switching, the standalone monitor and FIFO were gone, no watcher children appeared, and Quickshell registered 0.62% with another 0.12% for metrics. Quickshell PSS rose from 224.79 to 240.91 MiB and RSS from 286.00 to 296.16 MiB. The old and new processes had different ages and surrounding activity. These observations diagnose the broken loop, and are unsuitable as a steady-state speedup percentage.

| Static inventory | AURA X | X.V |
| --- | ---: | ---: |
| QML files | 144 | 149 |
| QML lines | 19,387 | 19,720 |
| Timer declarations | 34 | 35 |
| Process declarations | 32 | 31 |
| Code lines including tests | 25,426 | 25,694 |
| Test lines | 100 | 801 |
| Code bytes | 1,006,872 | 1,016,875 |

Inventory includes QML, JS, Python, Lua, Bash, C and Java. Generated color files and symlink aliases are excluded. A timer declaration can be a debounce or one-shot retry. It does not imply active polling. The reporting scripts and isolated runner account for much of the added code.

## Release checks

Fourteen automated cases passed. A private desktop run passed 26 assertions covering utility and panel behavior, IPC, configuration persistence and service lifecycle. The visual comparison used the launcher, control center and a grid of generated Markdown files. A light palette included a playing-surface fixture and a test notification. No material changes in spacing, clipping or hierarchy were observed. No private screenshots or real library data are stored in this repository.

A separate test exercised a real Hyprpaper output and all 12 palette roles. A repeated identical change preserved the timestamps of all four generated palette outputs. Another test locked only the disposable compositor. It denied capture and Files requests. No credentials were entered and PAM was not tested. Playback continued after closing the app and the shell released the route subscription after the panel closed.

The installed Qt runtime reports 6.12.1 while Quickshell 0.3.2 was built against 6.12.0. The package warns this can cause crashes. Resolve this through a matching Arch package build during normal system maintenance. No packages were changed. The private bus also produced an intermittent host portal registration warning. It did not appear in the installed instance. The final logs showed no QML binding loops, missing component imports or backend failures.

In a separate private session, synthetic Super+A and Super+E events opened and closed the launcher and Files using the installed binding definitions. Attaching a second 1920 × 1080 headless output created a bar on each screen. The control panel appeared on one screen. Removing the output returned to one active monitor. The test did not exercise physical cables, mixed DPI, real disk removal or credential submission.
