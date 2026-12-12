# AURAshell XIII.VII · Playback and launcher responsiveness

December 12, 2026 · [Per-run measurements](playback-measurements.json) · [Test commands](Testing.md#launcher-playback)

## What reproduced

Playback alone keeps an otherwise settled launcher rendering. In a 2.1 s probe on 0.11.2 with MPD playing and the Music window closed, the shared host produced 228 swap callbacks at 22.9% of one CPU. Holding **only the wave** still in the private copy reduced this to 39 callbacks at 5.2%. Hiding Now Playing gave 10 at 1.9%. A separate spectrum sample produced 49 distinct level updates in 2.1 s. The configured rate is 60 Hz and identical consecutive lines are filtered. That trace cost 38.1% with the wave and 21.9% without it. These short ablations isolate contributors, separate from the matched runs below.

The playhead changed three times. No result model changes, new queries, delegate creation, placement changes, corner changes, MPD metadata or artwork changes were counted in the settled MPD trace. The default wave alone kept the full-output surface swapping at refresh rate. The GUI and render threads share CPU and memory bandwidth with the driver and compositor. No measurement identifies a GPU hardware limit. Removing rounded clipping in a separate candidate probe gave 14.6% versus 14.2% with it. The deployed build keeps clipping and shared navigation.

MPD uses the existing event bridge. MPRIS updates through the shared session. The regression fixture emits repeated identical metadata every second during real private audio playback. The controller gates time by observers and keeps artwork independent. Progress has no path into provider ranking, geometry or palette generation. A change of track, theme, visibility, window list, bar anchors or settings can legitimately invalidate other data.

## Playback matrix

Two independent sessions per build. Entries show both runs, with **one logical CPU = 100%**. Idle uses two seconds with the focused launcher open. Typing here consists of 20 serial IPC edits. The last two columns are median / P95 / P99 / maximum **CLI** round trip in ms including process launch. Use the input probes below for in-process response. Music open uses its mini window. Spectrum is off except on its own row.

| Playback | Idle before % | Idle after % | Typing before % | Typing after % | Round trip before | Round trip after |
|---|---:|---:|---:|---:|---:|---:|
| No source | 1.5 / 1.5 | 1.5 / 1.5 | 50.6 / 51.6 | 46.2 / 48.5 | 68.48 / 87.18 / 130.01 / 130.01 | 59.33 / 81.73 / 93.77 / 93.77 |
| Paused MPD | 0.5 / 0.5 | 1.5 / 2.0 | 54.9 / 52.9 | 51.2 / 46.8 | 65.97 / 104.9 / 211.49 / 211.49 | 60.01 / 79.68 / 106.58 / 106.58 |
| MPD | 24.5 / 22.0 | 14.5 / 14.5 | 54.1 / 53.0 | 52.4 / 49.1 | 57.33 / 96.72 / 122.49 / 122.49 | 59.88 / 85.33 / 91.86 / 91.86 |
| MPD + spectrum | 27.0 / 25.5 | 29.5 / 32.5 | 57.1 / 57.1 | 56.2 / 56.0 | 59.66 / 111.03 / 288.46 / 288.46 | 56.5 / 103.37 / 104.84 / 104.84 |
| MPD, row hidden | 1.5 / 1.0 | 1.0 / 1.5 | 53.1 / 52.8 | 50.7 / 59.9 | 61.55 / 98.33 / 116.75 / 116.75 | 65.51 / 120.73 / 242.25 / 242.25 |
| MPD, Music open | 26.0 / 27.0 | 22.0 / 19.0 | 59.1 / 65.4 | 56.2 / 54.9 | 82.12 / 252.78 / 278.53 / 278.53 | 53.14 / 71.44 / 100.22 / 100.22 |
| MPD, Music closed again | 22.0 / 28.4 | 15.0 / 14.5 | 65.2 / 51.7 | 50.1 / 50.5 | 67.44 / 145.04 / 253.79 / 253.79 | 56.95 / 212.83 / 277.83 / 277.83 |
| External MPRIS | 23.5 / 27.5 | 14.5 / 16.0 | 50.6 / 54.9 | 59.9 / 52.9 | 64.37 / 104.18 / 181.25 / 181.25 | 69.78 / 122.68 / 233.14 / 233.14 |
| MPRIS, row hidden | 1.5 / 1.0 | 1.0 / 1.5 | 54.6 / 49.8 | 49.4 / 49.4 | 65.41 / 88.11 / 101.41 / 101.41 | 64.25 / 82.33 / 94.84 / 94.84 |

## Opening and memory

Times below are milliseconds. Four values indicate median / P95 / P99 / maximum. A cold opening is the first invocation after a fresh shell start, without flushing the OS cache. Warm timings pool the next nine openings in each run. The clock starts before invoking the IPC client. Focus is the first swap callback with active input focus. Interactive also requires an enabled input and visible viewport. Initial results can precede focus. The unmap check includes the closing transition and CLI polling.

| Measurement | 0.11.2 | 0.11.3 |
|---|---:|---:|
| Cold visible, both starts | 377 / 253 | 268 / 223 |
| Warm layer discovered | 193.84 / 462.6 / 462.6 / 462.6 | 155.14 / 255.4 / 255.4 / 255.4 |
| Warm visible | 227.0 / 479 / 479 / 479 | 189.5 / 287 / 287 / 287 |
| Warm interactive | 227.0 / 480 / 480 / 480 | 198.0 / 371 / 371 / 371 |
| Warm focused | 227.0 / 480 / 480 / 480 | 198.0 / 371 / 371 / 371 |
| Warm initial rows | 178.0 / 401 / 401 / 401 | 143.5 / 243 / 243 / 243 |
| Warm request signal → visible | 141.0 / 293 / 293 / 293 | 114.5 / 142 / 142 / 142 |
| Warm close | 368.15 / 418.97 / 418.97 / 418.97 | 346.26 / 368.17 / 368.17 / 368.17 |
| Cold interactive | 315.0 / 377 / 377 / 377 | 245.5 / 268 / 268 / 268 |
| Focused at end / 20 | 20 | 20 |
| Closed idle CPU % | 0.5 / 0.0 | 0.5 / 0.5 |
| Closed idle PSS MiB | 218.3 / 202.1 | 228.7 / 209.9 |
| Closed idle processes | 3 / 3 | 3 / 3 |
| Open idle CPU % | 1.5 / 2.0 | 1.5 / 1.0 |
| Open idle PSS MiB | 284.4 / 265.2 | 276.4 / 260.2 |
| Open idle processes | 3 / 3 | 3 / 3 |
| Incremental PSS MiB | 66.1 / 63.2 | 47.7 / 50.3 |
| Closed after 3 cycles, MiB | 278.2 / 263.0 | 260.9 / 250.2 |
| Closed after 10 cycles, MiB | 261.1 / 274.1 | 268.0 / 251.6 |
| Processes after 10 | 3 / 3 | 3 / 3 |

## Interaction and frame pacing

Each input run includes 28 insert/delete events at 35 ms requested spacing, 18 navigation events at 45 ms and 24 wheel steps at 35 ms per condition. Timing starts on dispatch to the input or launcher handler. Wheel and hover use QtTest. The response column measures start to the next observed swap callback after the handler. Multiple edits can share a callback, and a callback can already be in flight. The interval column uses positive callback gaps during input, including gaps while a view was stationary. Neither metric measures photons, compositor presentation, keyboard hardware latency or GPU render duration. Four values are median / P95 / P99 / maximum in ms. CPU columns show each run.

| Activity | Response before | Response after | Interval before | Interval after | Before % | After % |
|---|---:|---:|---:|---:|---:|---:|
| stopped typing | 10.0 / 32 / 93 / 93 | 6.5 / 41 / 92 / 92 | 10.0 / 22 / 34 / 40 | 10.0 / 20 / 44 / 64 | 57.8 / 56.9 | 58.6 / 50.9 |
| stopped selection | 10.0 / 18 / 18 / 18 | 7.0 / 10 / 10 / 10 | 10.0 / 18 / 20 / 27 | 10.0 / 12 / 18 / 26 | 55.5 / 48.5 | 51.5 / 38.4 |
| stopped scroll | 8.0 / 12 / 14 / 14 | 7.0 / 8 / 9 / 9 | 10 / 14 / 20 / 24 | 10.0 / 12 / 19 / 19 | 31.4 / 36.3 | 36.3 / 32.4 |
| paused typing | 8.0 / 43 / 58 / 58 | 8.0 / 24 / 49 / 49 | 10.0 / 27 / 42 / 45 | 10 / 16 / 25 / 25 | 60.3 / 56.9 | 47.4 / 46.5 |
| paused selection | 7.0 / 9 / 13 / 13 | 7.0 / 11 / 12 / 12 | 10.0 / 13 / 18 / 26 | 10.0 / 12 / 13 / 15 | 43.4 / 44.4 | 51.5 / 37.4 |
| paused scroll | 5.0 / 13 / 16 / 16 | 6.0 / 10 / 11 / 11 | 10.0 / 13 / 19 / 32 | 10 / 11 / 13 / 13 | 40.2 / 39.2 | 32.4 / 33.3 |
| playing typing | 10.0 / 48 / 88 / 88 | 7.0 / 21 / 31 / 31 | 10 / 27 / 75 / 102 | 10.0 / 16 / 27 / 27 | 64.7 / 57.8 | 47.4 / 50.0 |
| playing selection | 10.0 / 13 / 15 / 15 | 4.0 / 17 / 18 / 18 | 10 / 11 / 15 / 18 | 10 / 15 / 20 / 22 | 39.3 / 33.3 | 33.3 / 44.4 |
| playing scroll | 10.0 / 11 / 14 / 14 | 3.0 / 8 / 12 / 12 | 10.0 / 11 / 14 / 16 | 10 / 11 / 12 / 14 | 28.4 / 31.4 | 38.2 / 28.4 |
| spectrum typing | 9.0 / 37 / 42 / 42 | 9.0 / 24 / 29 / 29 | 10 / 23 / 42 / 44 | 10.0 / 16 / 27 / 32 | 59.5 / 57.8 | 64.7 / 68.1 |
| spectrum selection | 10.0 / 15 / 19 / 19 | 10.0 / 12 / 13 / 13 | 10.0 / 16 / 19 / 21 | 10 / 12 / 13 / 15 | 122.2 / 102.0 | 40.4 / 39.4 |
| spectrum scroll | 10.0 / 11 / 15 / 15 | 4.0 / 10 / 24 / 24 | 10 / 12 / 15 / 16 | 10.0 / 11 / 21 / 33 | 36.3 / 38.2 | 45.1 / 32.4 |
| hidden typing | 7.0 / 34 / 52 / 52 | 9.0 / 29 / 56 / 56 | 10.0 / 28 / 46 / 52 | 10.0 / 22 / 38 / 45 | 62.1 / 55.2 | 68.8 / 44.0 |
| hidden selection | 7.0 / 11 / 13 / 13 | 7.0 / 10 / 12 / 12 | 10.0 / 13 / 16 / 21 | 10 / 12 / 14 / 18 | 39.4 / 39.4 | 45.5 / 39.4 |
| hidden scroll | 6.0 / 12 / 18 / 18 | 5.0 / 7 / 7 / 7 | 10 / 14 / 18 / 21 | 10.0 / 11 / 13 / 14 | 34.3 / 32.4 | 34.3 / 32.4 |
| hover | 10.0 / 17 / 19 / 19 | 3.0 / 11 / 11 / 11 | 10.0 / 11 / 14 / 19 | 10 / 12 / 13 / 18 | 24.4 / 24.4 | 36.7 / 31.1 |
| context | 10.0 / 12 / 14 / 14 | 6.0 / 13 / 13 / 13 | 10.0 / 12 / 15 / 18 | 10.0 / 20 / 37 / 38 | 28.7 / 27.8 | 30.6 / 24.1 |
| providers | 16.5 / 51 / 55 / 55 | 12.0 / 51 / 52 / 52 | 10 / 22 / 44 / 121 | 10 / 20 / 53 / 84 | 46.8 / 44.4 | 48.1 / 44.1 |
| size | 21.0 / 43 / 43 / 43 | 15.0 / 18 / 18 / 18 | 10.0 / 13 / 21 / 38 | 10.0 / 28 / 43 / 45 | 32.9 / 27.8 | 27.2 / 24.1 |

| Measurement | 0.11.2 | 0.11.3 |
|---|---:|---:|
| playing-typing GUI % | 37.1 / 31.9 | 20.7 / 24.1 |
| playing-typing render thread % | 12.1 / 10.3 | 11.2 / 13.8 |
| playing-typing gaps above 15 ms / all | 23 / 191 | 15 / 190 |
| stopped-typing GUI % | 31.0 / 27.6 | 24.1 / 20.7 |
| stopped-typing render thread % | 12.9 / 12.1 | 24.1 / 17.2 |
| stopped-typing gaps above 15 ms / all | 25 / 190 | 22 / 184 |
| spectrum-typing GUI % | 31.9 / 31.0 | 21.6 / 20.7 |
| spectrum-typing render thread % | 12.1 / 10.3 | 10.3 / 11.2 |
| spectrum-typing gaps above 15 ms / all | 24 / 199 | 10 / 190 |
| MPD typing · model | 28 / 28 | 16 / 16 |
| MPD typing · search | 28 / 28 | 28 / 28 |
| MPD typing · created | 56 / 57 | 24 / 24 |
| MPD typing · destroyed | 55 / 56 | 26 / 26 |
| MPD typing · startPlayer | 2 / 2 | 0 / 0 |
| MPD typing · stopPlayer | 2 / 2 | 0 / 0 |
| MPD typing · placement | 0 / 0 | 0 / 0 |
| MPD typing · corners | 0 / 0 | 0 / 0 |
| Spectrum sequence CPU % | 71.6 / 65.3 | 50.8 / 47.6 |
| Inputs missing callback | 0 | 0 |

## Providers

Results shown as first / complete / count for each query. Engine timestamps begin at search generation and include debounce, worker response and publication. A missing first match is marked with a dash. Bookmarks and clipboard are empty here. These probes follow the switching workload, so libraries and catalogs can be warm.

| Query | Before 1 | Before 2 | After 1 | After 2 |
|---|---:|---:|---:|---:|
| `a: fire` | 9 / 9 / 1 | 2 / 2 / 1 | 2 / 2 / 1 | 2 / 2 / 1 |
| `s: audio` | 1 / 1 / 2 | 3 / 3 / 2 | 2 / 2 / 2 | 1 / 1 / 2 |
| `m: frequency` | 229 / 229 / 1 | 233 / 233 / 1 | 47 / 47 / 1 | 41 / 41 / 1 |
| `f: Frequency` | 153 / 153 / 10 | 138 / 138 / 10 | 59 / 59 / 10 | 59 / 59 / 10 |
| `e: heart` | 21 / 21 / 16 | 18 / 18 / 16 | 63 / 63 / 16 | 61 / 61 / 16 |
| `p: qs` | 235 / 235 / 3 | 258 / 259 / 2 | 166 / 167 / 2 | 178 / 178 / 3 |
| `b:` | — / 2 / 0 | — / 2 / 0 | — / 1 / 0 | — / 2 / 0 |
| `h:` | — / 0 / 0 | — / 0 / 0 | — / 0 / 0 | — / 0 / 0 |
| `t: 1m` | 3 / 3 / 1 | 6 / 6 / 1 | 5 / 5 / 1 | 4 / 4 / 1 |
| `w:` | 6 / 6 / 5 | 1 / 1 / 5 | 1 / 1 / 5 | 2 / 2 / 5 |
| `g: installed` | 3 / 3 / 1 | 1 / 1 / 1 | 1 / 1 / 1 | 2 / 2 / 1 |
| `cmd: open` | 1 / 1 / 4 | 1 / 1 / 4 | 1 / 1 / 4 | 1 / 1 / 4 |
| `c: 2+3` | 1 / 1 / 1 | 2 / 2 / 1 | 1 / 1 / 1 | 2 / 2 / 1 |
| `frequency` | 159 / 160 / 1 | 122 / 122 / 1 | 109 / 109 / 1 | 124 / 128 / 1 |

### Larger catalog probe

A separate instrumented process adds 600 local desktop entries. Timing wrappers use a millisecond clock. Publication includes synchronous reactions triggered by updating the model. The first file request includes a cold worker and uses the same five searches in each process. Settings dispatch measures command invocation to detecting live Settings IPC on the reused host.

| Measurement | 0.11.2 | 0.11.3 |
|---|---:|---:|
| Total entries | 631 | 631 |
| Local app matching and row construction, ms | 12.5 / 25 / 30 / 30 | 7 / 18 / 23 / 23 |
| App ranking, ms | 1.0 / 4 / 4 / 4 | 1 / 4 / 4 / 4 |
| Publish, ms | 2.0 / 27 / 37 / 37 | 1 / 31 / 34 / 34 |
| Files dispatch to parsed reply, ms | 180 / 7 / 9 / 6 / 16 | 190 / 7 / 5 / 6 / 8 |
| Worker service, ms | 74.8 / 5.5 / 7.8 / 5.0 / 14.8 | 77.6 / 6.4 / 4.4 / 5.0 / 6.4 |
| Reply length in characters | 1741 / 1740 / 1740 / 1740 / 1740 | 1741 / 1740 / 1740 / 1740 / 1740 |
| Activate Settings, ms | 491.79 | 301.64 |

## Interpretation and limits

The 0.11.2 baseline is the live checkout including uncommitted edits before this change, based on `672ed3df`. Tests used private 1920 × 1080 at 100 Hz on the same Ryzen 5 3400G desktop. The input and matrix workloads ran sequentially. Sessions had distinct private homes, PipeWire sinks, MPD databases, D-Bus sessions and Hyprland compositors. Desktop background load was uncontrolled. The media matrix was measured after the transport and model fixes, before subsequent emoji worker, focus and Controls lifetime changes. The final input pair includes those changes. The large catalog comparison is a single diagnostic pair, separate from the two-run results.

- The small wave now moves 32 px per 1,450 ms in elapsed-time steps, typically 0.88 px per 40 ms. It translates the existing curve. The input and list animations retain their own clocks. A visible spectrum can still keep the surface busy.
- The transport used to be destroyed twice and built twice in each playing query loop. Now it stays alive until the session ends. On query changes it detaches the watch, drops the graph and stops wave animation. A rapid return can reuse the same CAVA PID. Real sample notifications, identical metadata, artwork, queries, geometry and view creation are counted separately in the stress probe.
- Opening an explicit provider uses the existing asynchronous path. The default delay for an explicit source drops from 110 to 32 ms. The 3,781-entry emoji load caused a 222 ms callback gap in one intermediate switching trace. The existing worker now prefilters candidates. A warm explicit emoji query can take longer because it completes asynchronously. The original picker still works independently.
- CPU sums user and kernel ticks of matching processes present at both ends, including Quickshell, resident services and surviving helpers. The CLI driver and private compositor are excluded. This undercounts short processes and restarts. CAVA alone accounted for 70.7–80.8% of one CPU in the baseline selection window after it restarted. Its startup now overlaps the typing window. The sequence row is time-weighted across typing, selection and scrolling. Isolated spectrum-on idle CPU increased from 25.5–27% to 29.5–32.5%. Default MPD fell from 22–24.5% to 14.5%. External MPRIS open idle improved, but its CLI round-trip tail and typing CPU regressed. A controlled external D-Bus player with real PCM and repeated metadata was used. This does not measure every third-party client.
- Memory values are combined PSS from Linux smaps at the end of each sample. Three resident processes remain. Closing releases the page, graph, file worker and observers. Ten cycles show retained memory above a cold start. They cannot rule out long-term leaks. Open caches, QML compilation, allocation and shared graphics memory vary.
- A 100 Hz interval is 10 ms. The 15 ms threshold is an indicator of uneven callbacks. Intervals above it are not a count of missed presentations. Neither the 100 ms warm target nor consistent 10 ms frames were achieved. A prior 43.3% typing result came from a different historical workload. The diagnostics use test-only signal counters, elapsed times, process and thread accounting and isolated rendering changes. No GPU utilization or exact scanout trace was collected.

A window could briefly become active before the search field was enabled. In a separate rapid reopening test the inactive window had no active item despite the field's local focus flag. Calling forceActiveFocus again failed. The host now waits for keyboard entry and bounds recovery to the first acquisition. Once the query has obtained focus, normal focus loss stays under compositor control. Before the final field-focus guard, 16/16 ordinary openings and 4/4 intentionally withheld requests recovered in dedicated tests, but one longer session still lost initial focus. The final input runs also assert actual focus during all five workload phases.

The stress fixture delays a file response by 1.25 seconds and sends it even after cancellation. It checks the calculator result survives the late message. Tests also exercise the original Settings, Files, Monitor and Games transitions. Motion sequences use separate 12 fps image captures for visual review, so they cannot establish 100 Hz delivery.

---

# AURAshell XIII.VI · Fluidity and gaming

December 12, 2026 · [Raw samples](fluidity-measurements.json) · [Reproduction](Testing.md#fluidity-and-gaming)

Four starts of unmodified 0.11.1 before editing averaged 173.72 MiB PSS and 0.25% CPU. All four entries in the raw `base` group use that same build. For the comparison, `pair` ran old, new, new, old and `counter` ran new, old, old, new. Both used the same host and fresh private Hyprland sessions at 1920 × 1080 and 100 Hz with Classic Islands, default motion and isolated media and audio services. This benchmarks the release candidate during development. The final override reload fix and explicit launcher navigation adjustment were verified in separate functional runs.

The table combines Quickshell, the Music bridge and the shared metrics backend. One logical CPU is 100%. RSS counts shared pages in each process. PSS apportions them. Values are means over four starts per version except the pooled callback percentiles and marked rows. Each idle sample lasted four seconds after four seconds to settle.

| Metric | XIII.V | XIII.VI | Change |
|---|---:|---:|---:|
| Idle RSS (MiB) | 280.35 | 282.21 | +1.86 |
| Idle PSS (MiB) | 183.51 | 185.41 | +1.90 |
| Idle CPU (%) | 0.25 | 0.38 | +0.12 |
| Resident processes | 3.00 | 3.00 | +0.00 |
| Bar swaps over 4 seconds | 3.75 | 3.75 | +0.00 |
| Controls map (ms) | 139.57 | 160.73 | +21.16 |
| Controls unmap (ms) | 344.15 | 348.83 | +4.68 |
| Handoff dispatch (ms)¹ | 84.44 | 83.39 | -1.04 |
| Controls ↔ Settings CPU (%) | 27.20 | 30.54 | +3.34 |
| Rapid Controls ↔ Notifications CPU (%)¹ | 80.62 | 68.05 | -12.57 |
| After ten handoffs, PSS (MiB) | 194.25 | 199.51 | +5.26 |
| Increase over idle (MiB) | 10.74 | 14.10 | +3.36 |
| Callback p50 (ms) | 10.03 | 10.03 | 0.00 |
| Callback p95 (ms) | 10.85 | 10.91 | +0.06 |
| Callback p99 (ms) | 19.18 | 19.11 | -0.07 |

¹ In the reverse run only, two starts per build. Dispatch includes the IPC process, handler and synchronous preparation for five round trips. It ends at command return, before the animation settles. The rapid test alternates 18 requests with a 60 ms pause after each one. Map and unmap use compositor layer presence. Each animation sample comes from QML FrameAnimation during the final ten switches per start. The 10 ms median is close to the display interval. The tail misses that budget. This measures callbacks on a headless output, with no scanout measurement.

The body now uses a rounded clip. Regular Controls and Settings switching costs more CPU and retains more memory immediately after closing. Rapid switches between independent modules cost less CPU in these runs. The after sample lasts two seconds, so it includes warm caches. Idle PSS varies substantially with launch order. These short tests cannot establish a long-term trend or attribute a difference to one renderer change.

## Gaming fixture

Game Hub first mapped in 173.49 ms in one run, including command startup. Artwork and discovery complete asynchronously. The same private session opened the library and settings, exercised launch queries, closed the panels and used a framed composition. Gaming Mode hid bars and the frame. The optional HUD stayed off for sampling.

| Mode | CPU (%) | RSS (MiB) | PSS (MiB) | Processes |
|---|---:|---:|---:|---:|
| Off | 0.50 | 403.67 | 304.63 | 3 |
| On | 0.00 | 360.88 | 264.77 | 3 |
| On after hot reload | 0.00 | 350.97 | 255.33 | 3 |

Four seconds per sample. Idle CPU below timer resolution can read zero. Releasing previous pages and graphics buffers also affects memory. These warm results are separate from the fresh starts above. The fixture used an inert desktop entry and fullscreen Qt client. No game FPS, driver changes or external gaming wrappers were involved.

# AURAshell XIII.V · Cohesion and polish

December 12, 2026 · [Raw samples](cohesion-measurements.json) · [Test commands](Testing.md#cohesion)

Before editing, four unmodified XIII starts averaged 170.65 MiB PSS and 0.25% CPU. The matched comparison below uses two new private sessions on the same machine. Each has a 1920 × 1080 headless Hyprland output at 100 Hz, an isolated home, D-Bus, MPD and PipeWire. Classic Islands and default motion were used for both versions. The first session ran XIII, XIII.V, XIII.V, XIII. The second reversed this order. Each launch had four seconds to settle followed by four seconds of idle sampling. The matched runs were kept separate from the graphical stress tests and recordings.

| Mean of four matched starts | XIII | XIII.V | Change |
|---|---:|---:|---:|
| Idle PSS, MiB | 175.82 | 177.93 | +2.11 |
| Idle CPU, % of one logical core | 0.25 | 0.56 | +0.31 |
| Process count | 3.00 | 3.00 | +0.00 |
| Bar frame swaps in 4 seconds | 3.75 | 4.75 | +1.00 |
| Controls map, ms | 157.16 | 161.77 | +4.61 |
| Controls unmap, ms | 435.94 | 346.25 | -89.70 |
| Switching workload CPU, % of one core | 29.77 | 21.83 | -7.94 |
| Settled PSS after a Controls open and close, MiB | 182.75 | 184.73 | +1.98 |
| Settled PSS after 10 switches, MiB | 201.42 | 187.46 | -13.97 |
| Change from idle after 10 switches, MiB | 25.60 | 9.53 | -16.07 |

XIII PSS samples were 190.52, 168.48, 171.95, 172.34 MiB. XIII.V samples were 173.51, 177.79, 187.2, 173.22 MiB. Small differences should be interpreted with caution. Process accounting includes the shell, shared metrics sampler and Music bridge. One 10 ms CPU tick contributes 0.25 percentage point in a four-second sample. Intermittent bar redraws include changing system indicators. The measurements give no evidence of a continuous idle animation. Map and unmap latency include launching the IPC client and observing the layer through hyprctl.

The switching workload opens Controls, makes five round trips to the initial Settings page, waits 720 ms per state and closes. After 1.25 s the harness measures settled memory and CPU again. This measures short-term retention. It cannot rule out long-session growth. XIII swaps separate layers and XIII.V retains one.

For the last ten instrumented animation sequences per start, positive Qt Quick FrameAnimation intervals were measured including the first callback. Results below give median, p95 and p99. They reflect different entrance and handoff paths. These samples are not compositor presentation timestamps.

- XIII recorded 1156 intervals, 10.02 / 13.61 / 74.95 ms.
- XIII.V recorded 1520 intervals, 10.04 / 10.84 / 18.30 ms.

Both versions have outliers above the 10 ms display interval. The separate screenshot test slows motion to 760 ms for visual inspection and does not contribute frame or idle measurements here.

# AURAshell XIII · Desktop composition

December 11, 2026 · [Measurements](composition-measurements.json) · [Run the tests](Testing.md#composition)

## Closed desktop

An initial four-start-per-version comparison found 15.60 MiB additional average PSS. The common one-strip layout now owns its exclusive zone directly and the presenter creates Shape fillets only for a real join. A second comparison tested these changes. The dedicated test started XII and XIII twice each in one private Hyprland compositor, then repeated in the opposite order in another session. Both used Classic Islands at 1920 × 1080 and 100 Hz. Each sample follows four seconds of settling. Each side had three processes in steady state (Quickshell, the Music bridge and the shared sampler). The extra hook counts frameSwapped on the bar, including changing metrics. Calling the bar action over IPC includes client startup, QML dispatch and observing a layer via hyprctl. It is a proxy for interaction latency.

| Mean over four starts | XII | XIII | Change |
| --- | ---: | ---: | ---: |
| Idle PSS, MiB | 182.24 | 180.11 | -2.12 |
| CPU, % of one logical core | 0.19 | 0.25 | +0.06 |
| Bar action to control layer, ms | 155.71 | 154.98 | -0.72 |
| Bar swaps in 4 s | 3.25 | 3.50 | +0.25 |

XII PSS samples in MiB were 192.31, 171.26, 188.1, 177.27. XIII samples were 175.2, 168.85, 197.18, 179.22. The measured average difference was -2.12 MiB. Across both versions much of the variation was in anonymous pages. The observed spread makes a blanket 5–10 MiB guarantee unwarranted. This test also distinguishes intermittent redraws from a 400-frame continuous loop over four seconds. No new resident worker was added. Decorative layers and reservations now load only for enabled edges.

## Broader workloads

The full workload harness ran separately before and during this update. It uses independent temporary homes, MPD, PipeWire and Wayland sessions. The XIII performance phase finished before the final reservation, lazy fillet, notification exit and launcher ordering refinements. The later standalone functional rerun covered the notification and launcher fixes. The dedicated composition and idle tests cover the reservation and fillet changes. Aggregate process PSS is sensitive to launch order and shared mappings. The single-launch delta here is much larger than in the same-compositor comparison and exceeds the budget. These runs do not isolate a cause for that discrepancy.

| Metric | XII | XIII |
| --- | ---: | ---: |
| Closed CPU, % of one core | 0.0 | 0.5 |
| Closed PSS, MiB | 144.16 | 210.14 |
| Settled PSS after workloads, MiB | 244.52 | 318.16 |
| First shell startup, ms | 797.95 | 686.24 |
| Median launcher map, ms | 268.45 | 152.0 |
| Median Controls map, ms | 176.04 | 152.54 |
| Panel frame intervals, count | 529 | 311 |
| Median / p95 / p99, ms | 10.03 / 10.93 / 43.2 | 10.01 / 11.06 / 41.54 |
| Music player CPU, % | 18.0 | 15.0 |
| Music with spectrum CPU, % | 28.33 | 20.67 |
| Music and Files CPU, % | 32.5 | 19.5 |
| Transfer CPU, % | 85.56 | 92.56 |

FrameAnimation records positive intervals during entry, omitting the initial callback of each sequence. These are Qt timings, not presentation timestamps. The median approaches a 10 ms frame, with p99 well over budget. Opening three times per surface is a small sample. The file-copy sample used more CPU in this run.

## Stress and outputs

The separate composition session toggled controls and notification history 30 times at a requested 97 ms interval. The process group averaged 39.45% of one core including settling. After the workload, one output used 274.64 MiB PSS. Adding a second headless display with an independent vertical profile used 286.53 MiB (+11.89 MiB). Removing that display during opening left 277.33 MiB after a short settle. Some other isolated tests overlapped this stress run. It measures virtual outputs, not physical multi-GPU or fractional-scale performance.

# AURAshell XII · Monitor measurements

December 11, 2026 · [Raw measurements](monitor-measurements.json) · [Reproduction](Testing.md#monitor)

## Closed and open cost

The existing full suite ran on XI at `0b032a2` and on the XII build. In the second four-second rest window, combined RSS / PSS changed from 294.76 / 195.95 MiB to 288.68 / 189.27 MiB. CPU was 0.50% then 0.25% of one logical CPU. Both runs had three measured processes, Quickshell, the Music bridge and the existing sampler. The sampler alone changed from 5.74 to 7.72 MiB PSS. Page sharing and memory pressure change between runs. A lower reading does not establish a saving.

The following release run uses a separate clean private Hyprland session at 1920 × 1080 and 100 Hz on the Ryzen 5 3400G. Each delta subtracts **that run's own fresh closed PSS**. RSS sums resident pages, including shared pages. PSS comes from smaps_rollup. CPU is the change in user and kernel ticks divided by elapsed wall time, summed for matching processes alive at both ends. One logical CPU can reach 100%. Divide by eight for total machine load. No compositor GPU cost is included.

| State | Seconds | RSS MiB | PSS MiB | Δ PSS MiB | One CPU | Machine |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Fresh, closed | 5 | 308.20 | 209.07 | +0.00 | 0.20% | 0.03% |
| Dashboard · 1000 ms | 6 | 340.14 | 235.86 | +26.79 | 3.66% | 0.46% |
| Dashboard · 500 ms | 6 | 340.08 | 235.94 | +26.87 | 6.50% | 0.81% |
| Dashboard · 2000 ms | 6 | 339.32 | 235.72 | +26.65 | 2.17% | 0.27% |
| Paused plots · 1000 ms | 4 | 339.36 | 235.81 | +26.74 | 0.50% | 0.06% |
| Expanded | 4 | 343.76 | 239.83 | +30.76 | 4.50% | 0.56% |
| CPU page | 4 | 343.36 | 237.84 | +28.77 | 3.00% | 0.38% |
| Processes | 5 | 345.45 | 239.80 | +30.73 | 2.20% | 0.28% |
| Recording | 5 | 351.31 | 245.49 | +36.42 | 1.60% | 0.20% |
| After full tour, closed | 4 | 334.50 | 230.75 | +21.68 | 0.25% | 0.03% |
| Closed after 5 cycles | 1 | 350.01 | 244.56 | +35.49 | 0.00% | 0.00% |
| Closed after 10 cycles | 1 | 345.50 | 240.20 | +31.13 | 0.00% | 0.00% |
| Closed after 15 cycles | 1 | 342.96 | 237.75 | +28.68 | 0.00% | 0.00% |

At the default rate the incremental CPU cost was 0.43 percentage points of total capacity. First map took 186 ms. The median of 15 repeat maps was 202 ms. This includes starting the IPC client and detecting the layer with hyprctl. It excludes most of the entrance animation.

The 30 MiB open target is close enough to vary across launches. A second same-seat trial measured 34.58 MiB above startup and 11.30 MiB after the first close. **The 5 MiB target after use was missed.** The surface, plot objects and subscriptions unload. Process memory stays higher after closing. These measurements cannot attribute the retained pages to individual modules. The 15-cycle test checks short-term retention only.

## Where time goes

The process page sampled 105 live same-user processes. Reordering ScriptModel identities in a development build took 18.8% of one CPU across the shell family. Keeping stable virtualized row positions and tracking selection separately by PID and start time brought the release measurement to 2.20%. The two runs had different workloads. The change also guards a pointer press against selecting a newly reordered row.

Fifty warm calls with real kernel inputs, excluding UI rendering, measured median CPU times of 0.548 ms for base metrics, 2.727 ms for the dashboard groups and 8.833 ms for process enumeration (105 rows, 9.650 ms wall median). JSON encoding took 0.664 ms. Discovery and initial reads are excluded. The Python sampler met the ordinary dashboard CPU target without a new worker or framework.

Canvas instrumented 42 paint callbacks over six seconds at the default interval, 11 ms cumulative JavaScript wall time at millisecond resolution. The 500 and 2000 ms windows produced 84 and 21 callbacks. Pausing held the count constant. These numbers measure drawing commands only. They do not measure GPU completion or prove a sustained 100 FPS. A synthetic long recording exercised 4,100 input samples per session and retained 3,600, with two sessions kept.

## Other applications

Milliseconds include IPC. Repeated navigation uses medians. These represent single suite runs on a busy desktop. Files listing times rose in this comparison. The workload varies and the measurements do not establish the cause.

| Task | XI | XII |
| --- | ---: | ---: |
| Shell startup | 755.49 | 810.44 |
| Launcher map | 191.56 | 196.45 |
| Search round trip | 61.71 | 62.33 |
| Files first open | 561.11 | 724.43 |
| 5,000 files | 347.39 | 393.19 |
| 12,000 files | 581.27 | 751.35 |
| Music first open | 233.58 | 232.68 |

A separate XII trial alternated closed, pinned and closed again while playing a private MPD fixture. The first row includes cold application startup. The second and third use warm caches. Each directory count uses two visits. No live user files entered this test.

| Monitor | Music map ms | 5,000 files ms | 12,000 files ms |
| --- | ---: | ---: | ---: |
| closed | 398.37 | 1116.01 | 1624.81 |
| pinned | 126.04 | 347.74 | 805.89 |
| reclosed | 125.23 | 307.37 | 793.39 |

The new module directory requires a clean Quickshell start during the upgrade from XI on this installation. An isolated soft reload of XI did not discover the new namespace. Reload and restart with XII already installed both passed. The packaged Quickshell 0.3.2 reports Qt 6.12.0 at build time and 6.12.1 at runtime. Some private sessions also reported an existing portal registration warning.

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
