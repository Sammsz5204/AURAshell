# Reproducing AURAshell checks

Run from the checkout as the desktop user.

## Startup

Run `python3 -B tests/session.py --startup /tmp/aura-startup-run` with a fresh output path. Add `--baseline /path/to/trusted-XIII.VII` for the earlier layout. The nested session uses the standard test prerequisites below plus Hyprpaper. Test-only probes in the temporary copy report the first startup swap, packed bar frame, keyboard focus and reveal finish. The harness records process CPU ticks and sampled PSS, writes `measurements.json` and captures the settings pages and a timestamped desktop sequence. The isolated fault cases delay or withhold readiness only in the temporary copy.

A cold run clears the private QML cache, leaving OS caches alone. Timing runs exclude screen recording. Test a real login separately on the intended monitors. See the [startup notes](Startup.md) for scope and limitations.

## Launcher playback

Use a fresh output directory for each run. The harness refuses a root session. It creates a private home, compositor, session bus, audio sink, MPD and test media. These modes use QtTest, ffmpeg, mpc, Python D-Bus and PyGObject, paplay, CAVA and grim in addition to the standard test prerequisites. They do not install packages. For a paired test, pass `--baseline /path/to/trusted/source` before the output directory. A baseline must expose the XIII.VI shell structure.

```sh
python3 -B tests/session.py --playback matrix /tmp/aura-matrix-1
python3 -B tests/session.py --playback input /tmp/aura-input-1
python3 -B tests/session.py --playback inspect /tmp/aura-ablation
python3 -B tests/session.py --playback render /tmp/aura-clipping
python3 -B tests/session.py --playback costs /tmp/aura-costs
python3 -B tests/session.py --playback stress /tmp/aura-correctness
python3 -B tests/session.py --playback visual /tmp/aura-motion
python3 -B tests/session.py --playback focus /tmp/aura-focus
python3 -B tests/session.py --playback enter /tmp/aura-enter
# After performing the second input and matrix runs in fresh directories
python3 -B tests/playback_report.py --input /tmp/aura-input-{1,2} --matrix /tmp/aura-matrix-{1,2}
```

Run timings sequentially on an otherwise quiet desktop. Repeat matrix and input at least twice per build. Matrix has lightweight IPC probes. Input adds signal, lifetime and swap counters. Inspect holds wave movement for one comparison. Render removes the clip only in a disposable copy. Costs adds 600 desktop entries and instruments matching, ranking, publication and file IPC. Stress requires the new implementation. It injects a late file response and checks playback isolation, real key events, scrolling, analyzer reuse and cleanup, theme changes, gaming and concurrent Files activity with Monitor pinned. Visual saves PNG sequences without timing assertions. Focus checks 16 normal openings. Enter withholds the initial exclusive keyboard request on four test layers and requires recovery each time. See [measurement definitions](Performance.md) before interpreting callback times.

## Core regression suite

```sh
python3 -B tests/validate.py
python3 -B tests/inventory.py
python3 -B tests/session.py
```

The first command compiles QML to temporary bytecode, compiles Python in memory, checks Lua and Bash, checks Java when javac is installed and runs the foundation, launcher and Files safety suites. It needs Qt 6 tooling at the Arch paths. The inventory produces JSON with source counts, imports, lexical references and paths. References can include false positives or miss dynamic lookups. Never delete a component solely from this report.

The graphical test needs the supported Wayland desktop plus a nested Hyprland compositor, D-Bus tools, PipeWire, WirePlumber, pactl, wpctl, MPD, mpc, FFmpeg, grim, libnotify, Cava, Lua LGI, the Wayland build tools and normal shell dependencies. The runner starts its own compositor, session bus, audio server, null sink, generated tone, MPD library and shell in a temporary home. It uses a 1920 × 1080 headless output at 100 Hz. A nested output can appear briefly during setup. It does not authenticate or unlock anything. Run the wrapper only. Internal helpers are tied to a private runtime.

To compare against a trusted older AURA X checkout in the same session, give the runner a new output directory and a baseline path. This runs code from both trees, so review the earlier checkout first.

```sh
python3 -B tests/session.py tests/results/comparison --baseline "$HOME/SamDotfiles/scripts/SamDotfiles"
```

An existing results directory is never reused. Each run goes to a new directory under tests/results by default. Results include JSON, a launcher screenshot, control center, Files fixture and light theme capture. Baseline results go under baseline. Review all images locally before sharing. The system icon catalog, time, hardware and volume labels can still reflect the host. No personal music or document collection is needed.

Test-only IPC probes live in a disposable shell copy. They measure model completion and layer mapping, plus frame deltas from PanelFrame. Benchmark workloads include 32, 5,000 and 12,000 generated files, 18 JPEG copies and one 256 MiB sparse transfer. The runtime checks cover IPC, workspace switching, launcher, audio, route release, banners, notification center, settings, studios, emoji, clipboard, capture, editing, navigation races, split view, mini-player, reload and restart. Without wl-paste a separate client uses the bundled data-control protocol to read test clipboard bytes. Neither the reader nor the probes are installed. The process sampler reports CPU as a fraction of one logical core in percent. It includes matching workers present at both ends, so short-lived processes and external services are not fully accounted for.

For manual release validation, inspect the complete Quickshell warning log, check compositor config errors, compare the two screenshots of each surface and confirm the shell ID is unchanged on the installed desktop. Test physical devices, actual key events, multiple outputs and authentication separately with appropriate access. Disposable test data cannot validate a user's PAM setup. Never stop the live shell on a locked desktop.

## Launcher comparison

Run `python3 -B tests/session.py --regress` for only the functional shell checks, including the independent clipboard reader. Run `python3 -B tests/session.py --launcher` for the shorter launcher workload. Add `--baseline /absolute/path/to/trusted-X.V` to run the same IPC sequence on an older checkout first. Both paths must be sources you trust. The runner uses a new output directory, a generated MPD library, a local cover and temporary documents.

Inspect `launcher.json` and `home.png`. The three opening times include IPC and compositor map detection. Round trips include the IPC client. XI records [first result ms, completion ms, count] at the model level, with -1 meaning no result. The first lookup in each source includes its lazy setup. The test also checks restricted arithmetic, unavailable clipboard history, prefix changes, Unicode, selection after cancellation and headless MPD playback. Process enumeration is scoped to the desktop user's UID and may include processes outside the nested session. Do not publish screenshots without reviewing them.

## Monitor

```sh
python3 -B tests/test_monitor.py
python3 -B tests/session.py --monitor
python3 -B tests/session.py --launcher
```

Run as the desktop user. The unit tests exercise missing sensors, the kernel snapshot, cancellation of demand, simulated PID reuse, bounded exports and confirmed actions on two child sleep processes. The Monitor harness adds probes only in the private test copy. It measures the dashboard, paused charts, expanded and detailed pages, process view, recording and fifteen reopen cycles. It exercises process exit, filtering, grouping, Studio import and export, layout persistence, output removal, the launcher, reduced motion and lock refusal. It locks only the temporary compositor. It never enters a password.

The session shares the host kernel, so process lists can include other same-user applications. Inspect screenshots locally before sharing. The aggregate report excludes process names and command lines. See [performance methodology](Performance.md).

## Composition

Run from a signed-in Wayland session as the desktop user. Use fresh result directories. A comparison checkout must be a trusted XII installation.

```sh
python -B tests/validate.py
python -B tests/session.py /tmp/aura-xiii-gallery --composition
python -B tests/session.py /tmp/aura-xiii-idle --surfaces --baseline /path/to/trusted-XII
```

The optional Node test exercises the runtime JS planner with real schema values. The composition session uses private Hyprland outputs, state, fixtures, MPD and audio. It probes actual masks and compositor reservations, edits a draft, imports and exports JSON, exercises 30 short toggles, records PNG sequences and checks profile persistence through restart. The editor probes call the underlying actions. They do not generate physical mouse events. The compositor's own animation can alter the captured frames. Inspect the PNGs and qs.log even if all assertions pass. The idle comparison runs XII, XIII, XIII, XII (or XIII, XII, XII, XIII with `--reverse-order`) with four-second settled windows and counts the bar window's frameSwapped signals. It uses a test-only IPC hook. No hooks are installed into the live shell.

## Cohesion

Run `python3 -B tests/session.py /path/to/new-results --cohesion` in a Wayland desktop. The test uses a temporary home. It creates a deliberate directory collision at its own copy of composition.json, checks the error and retained draft, then restores that fixture and retries. The expected warning appears in transactions.log. Additional checks use real layer addresses, slider signals, a fullscreen Qt client where available, interruption, two headless outputs, profile switching, launch results and intermediate PNG samples. The probes only exist in the test copy.

With `--surfaces --baseline /path/to/trusted-XIII`, the harness alternates four starts, measures layer map and unmap, and switches between controls and settings five times in each direction. It samples memory again after closing. Run the measurements separately from other graphical workloads.

## Fluidity and gaming

In the checkout, choose fresh output paths. Replace the baseline path with a trusted XIII.V checkout. Each command starts an isolated desktop. Keep other tests and recordings stopped during timing runs.

```sh
python3 -B tests/session.py --fluidity /tmp/aura-host
python3 -B tests/session.py --gaming /tmp/aura-games
python3 -B tests/session.py --surfaces --baseline /path/to/trusted-XIII.V /tmp/aura-forward
python3 -B tests/session.py --surfaces --baseline /path/to/trusted-XIII.V --reverse-order /tmp/aura-reverse
```

The fluidity harness samples the compositor layer address, visible pose, focus, input and background while capturing ten navigation sequences. Compare the PNGs in order. The slow test preset makes travel easier to inspect. Run the cohesion checks above for all four edges, interrupted navigation, transactions and rollback. Retaining the originating layer namespace is expected during a replacement. Inspect the active provider to identify the destination.

Gaming tests use a temporary Steam catalog, a desktop entry that creates a test marker and an inert fullscreen Qt window. No real game is required. The tests exercise the optional HUD, preferences, launcher, work reduction, reload, exclusions and restoration. The two surface runs alternate baseline and candidate versions in opposite orders. The IPC clock includes process and handler time. FrameAnimation intervals are application callbacks, with no direct measure of scanout or game FPS.

## Gestures

Run as the desktop user with the private session and launcher playback prerequisites. Static checks include `node tests/test_gestures.js`. The isolated pointer driver also needs a C compiler, wayland-scanner, the Wayland client development files and wlr-virtual-pointer-unstable-v1.xml. Motion capture adds wlr-screencopy-unstable-v1.xml and FFmpeg with libx264. Override the XML paths with `AURA_POINTER_XML` and `AURA_SCREENCOPY_XML` if the files are outside `/usr/share/wlr-protocols/unstable`. These are test tools only. Each output directory must be new.

```sh
python3 -B tests/session.py --gestures baseline --baseline /path/to/trusted-XIV /tmp/aura-xiv-baseline
python3 -B tests/session.py --gestures validate /tmp/aura-xv-check
python3 -B tests/session.py --gestures measure /tmp/aura-xv-profile
python3 -B tests/session.py --gestures latency /tmp/aura-xv-typing
python3 -B tests/session.py --gestures motion /tmp/aura-xv-motion
```

Run the timing samples separately from recordings and other benchmarks. The virtual pointer and screencopy clients run inside the private compositor only. Temporary QML instrumentation records progress, frame swaps and active layers, substitutes a counter for session actions and tests the visibility gate for lock, startup and gaming. No simulated confirmation should reach the host. Studio tests edit private profiles. The harness checks cancellation, hotplug, all four edges and corners, multiple concurrent surfaces, launcher focus and display cleanup.

Latency runs use a warmed launcher under MPD with Music and spectrum active. Each block inserts and removes the letters of “aura” six times with a 48 ms QML timer. The probe waits for at least one swap before advancing. It alternates disabled, enabled, enabled and disabled, then pulls a separate media drawer with the launcher still open. Check both the post-pull focus report and frame samples.

Inspect the six MP4s frame by frame. Classic covers short and committed pulls and reversal. Audio adds the optional output and microphone step. Handoff follows the bottom layer into the launcher. Media exercises playback, queue and spectrum. Zen includes a corner and four coexisting gestures. Studio edits and simulates a region. Capture times in the adjacent JSON files describe the screencopy stream. See [performance](GesturePerformance.md) for the separate frame and input measurements.
