# Reproducing the X.V checks

Run from the checkout as the desktop user.

```sh
python3 -B tests/validate.py
python3 -B tests/inventory.py
python3 -B tests/session.py
```

The first command compiles QML to temporary bytecode, compiles Python in memory, checks Lua and Bash, checks Java when javac is installed and runs the foundation and Files safety suites. It needs Qt 6 tooling at the Arch paths. The inventory produces JSON with source counts, imports, lexical references and paths. References can include false positives or miss dynamic lookups. Never delete a component solely from this report.

The graphical test needs the supported Wayland desktop plus a nested Hyprland compositor, D-Bus tools, PipeWire, WirePlumber, pactl, wpctl, MPD, mpc, FFmpeg, grim, libnotify, Cava, Lua LGI, the Wayland build tools and normal shell dependencies. The runner starts its own compositor, session bus, audio server, null sink, generated tone, MPD library and shell in a temporary home. It uses a 1920 × 1080 headless output at 100 Hz. A nested output can appear briefly during setup. It does not authenticate or unlock anything. Run the wrapper only. Internal helpers are tied to a private runtime.

To compare against a trusted older AURA X checkout in the same session, give the runner a new output directory and a baseline path. This runs code from both trees, so review the earlier checkout first.

```sh
python3 -B tests/session.py tests/results/comparison --baseline "$HOME/SamDotfiles/scripts/SamDotfiles"
```

An existing results directory is never reused. Each run goes to a new directory under tests/results by default. Results include JSON, a launcher screenshot, control center, Files fixture and light theme capture. Baseline results go under baseline. Review all images locally before sharing. The system icon catalog, time, hardware and volume labels can still reflect the host. No personal music or document collection is needed.

Test-only IPC probes live in a disposable shell copy. They measure model completion and layer mapping, plus frame deltas from PanelFrame. Benchmark workloads include 32, 5,000 and 12,000 generated files, 18 JPEG copies and one 256 MiB sparse transfer. The runtime checks cover IPC, workspace switching, launcher, audio, route release, banners, notification center, settings, studios, emoji, clipboard, capture, editing, navigation races, split view, mini-player, reload and restart. Without wl-paste a separate client uses the bundled data-control protocol to read test clipboard bytes. Neither the reader nor the probes are installed. The process sampler reports CPU as a fraction of one logical core in percent. It includes matching workers present at both ends, so short-lived processes and external services are not fully accounted for.

For manual release validation, inspect the complete Quickshell warning log, check compositor config errors, compare the two screenshots of each surface and confirm the shell ID is unchanged on the installed desktop. Test physical devices, actual key events, multiple outputs and authentication separately with appropriate access. Disposable test data cannot validate a user's PAM setup. Never stop the live shell on a locked desktop.
