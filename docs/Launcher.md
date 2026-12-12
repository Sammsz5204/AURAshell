# AURAshell XI · Busca universal

**Games** use the shared, on-demand [Game Hub catalog](Gaming.md). Prefix **g:** is enabled by default. Universal game results are opt-in.

XIII adds `s: bar layout`, `s: screen frame`, `s: motion studio`, `cmd: open bar studio`, `cmd: switch composition` and `cmd: toggle frame`. The same typed actions are used by the [composition studio](Composition.md).

Press **Super+A** or run `qs -p ~/.config/quickshell ipc call panels launcher`. Type normally for ranked local matches. Click a source, press Ctrl+Space or start a query with one of the prefixes below. A source disabled in Settings stays disabled even with its prefix.

| Prefix | Try | Result or action |
| --- | --- | --- |
| a | `a: kitty` | Installed desktop entries, keywords, categories, pinning, instance requests and registered desktop actions |
| m | `m: 25:00` | MPD tracks, artists, genres, albums, Aura playlists, `favoritas` and `recentes` |
| f | `f: capa` | Files, folders, favorites, recent locations, parent, terminal, copy path, reveal and Quick Look |
| s | `s: spectrum` | Settings sections with secondary theme, silence, widget and motion actions where applicable |
| c | `c: (2+3)^2` | Enter copies the answer. Try `sqrt(81)`, `pi`, `25% * 80` or `3 km em m` |
| p | `p: firefox` | Open details in Aura Monitor, preview, focus a matching window or reveal its executable |
| e | `e: skull` | Emoji Picker names and aliases, recent selections and category terms such as `flags` |
| h | `h: cargo` | Local text entries when clipboard history is enabled |
| w | `w: music` | Switch to windows and workspaces or explicitly move a window |
| t | `t: timer 5m` | Confirm the interpreted timer with Enter. Also stopwatch, capture and color tools |
| b | `b: docs` | Local bookmarks the user adds in Settings |
| cmd | `cmd: wallpaper` | Registered shell actions only |

## Keyboard and mouse

- Up and Down select results. Page Up and Page Down skip a viewport. Ctrl+Home and Ctrl+End reach the ends.
- Enter runs the first action. Ctrl+Enter invokes the second when available. Change that modifier in Busca → Busca e atalhos.
- Ctrl+J, Shift+F10, the menu key, right-click and the dots open actions. Navigate with arrows or Tab and press Enter.
- Tab completes a suggested prefix or cycles sources. Shift+Tab reverses. Ctrl+Tab cycles without completing. Ctrl+Space opens the source grid.
- Ctrl+K selects the query. Ctrl+U returns to universal search. Escape dismisses the current layer, then clears the query, exits the source and closes the launcher.
- Change Super+A under Utilitários → Atalhos. This uses the existing shortcut backup and restore flow. If you maintain a separate Hyprland config, use one binding for the IPC command above.

## Playback and search

**AURA Settings → Busca** still controls Now Playing, spectrum and motion. MPD and external MPRIS controls appear on Home and in Music results when there is room. Moving away hides the graph and stops launcher progress updates. A short edit followed by clearing the search can reuse the running analyzer. Closing the launcher releases it immediately unless another visible widget needs it. No new setting is required.

Local matches are published on input. With default timing, an explicit prefix gives a single asynchronous source a 32 ms coalescing window. Universal searches retain 110 ms for slower providers. A non-default user interval is respected in either case. Type **m:** for Music or **f:** for Files. Late results no longer scroll the view back to the selection. Arrow keys keep the current selection in view.

## Personalization and data

In **AURA Settings → Busca** reorder sources and home sections with arrows. Each source has its own switch, universal participation, priority, minimum universal query length and result cap. Prefixes start with a letter, are unique and accept up to 12 ASCII letters, digits, underscores or hyphens. Explicit queries bypass the universal minimum. Choose a startup source, layout, dimensions, category style, preview, artwork size, animated geometry, color emphasis, opacity, playback controls and optional spectrum. The typography link opens the shared Aura editor.

Search compares folded names, aliases and tokens, then weaker subsequences where supported. The ranking adds provider priority, pin and local usage bonuses. Universal search shows at most six results per source. Directed searches use the provider limit. Empty app browsing and home use separate bounds. Groups follow source order. Arrow navigation keeps the chosen item when matches arrive later.

Music normally plays the selected track without clearing the existing queue. Set the first action to play next, append or explicitly replace under Fontes → Música. Replacement removes prior queue IDs after playback starts and has no undo. MPD must be online and indexed. The first query can take longer on large libraries. External players decide how to handle new application instances.

File search without a prefix needs both the source enabled for universal search and the file search opt-in. Legacy `file ` and `arquivo ` work with that option. Directed searches can use `f:` immediately. Use absolute search roots or ~/ paths, one per line. The default scope is common XDG directories. Favorites may lie outside these roots. Recursive filename matching begins at two characters and is bounded to roughly 12,000 entries or 350 ms, with no symlink traversal. Files hidden preferences apply. Common private and build directories and credential extensions are skipped. This is a quick lookup. Use Aura Files for broader searches.

Set launcher history to **0** to erase and disable its usage ranking. It stores bounded action and app IDs and counts locally, without raw queries. Bookmarks are explicit and separate. Choose a site (HTTP or HTTPS), absolute file or folder path, installed desktop ID or registered action. Music, emoji, Files and clipboard retain their own existing histories. Clipboard and processes are excluded from general results by default. A clipboard preview uses the existing text excerpt and copying uses the original item. The process source samples over a short interval and has no termination controls. A Bluetooth settings result requires a recognized installed manager. The launcher does not install one.

## Adding a provider

1. In `quickshell/core/LauncherRegistry.js`, declare a stable ID, preview kind, allowed action families, prefix, label, glyph, description, universal minimum, limit, weight and opt-in defaults. Mark asynchronous and privacy-sensitive sources. Prefix changes never change stored IDs. Keep default names unique.
2. Add a local adapter in `shell/launcher/Providers.js` or dispatch from LauncherEngine's asynchronous branch. Return `row(provider, key, title, subtitle, [[actionKey, label]], data, extra)`. Use a stable key. Extras can include score, terms, entry, emoji, art, detail and pin. Display external strings as plain text. Limit work before ranking.
3. For slow providers, capture the generation when dispatching. Cancel previous requests, reject late replies before calling `accept`, and release subscriptions on hide or lock. Keep user text in data fields. Avoid persistent caches of private content.
4. Register a typed action in LauncherActions. Add reusable command targets to Actions.js and runCommand. For settings, record the stable ID, label, keywords, tab index, optional toggle and subsection in Actions.settings. Route new previews through ResultPane or ResultArt.
5. Add private fixture assertions in tests/test_launcher.py or tests/harness/launchbench.py. Cover no hits, stale responses, disabled state and a real action.

The `p:` source requests a cancellable snapshot from Metrics. The primary action passes PID and kernel start time to [Aura Monitor](Monitor.md). Ctrl+J offers a read-only preview. Use `p: cpu` or `p: memory` for a sorted list, `cmd: open monitor`, `cmd: monitor processes` or `cmd: monitor sensors` for pages and `s: cpu graph` or `s: monitor layout` for specific controls. No management operation is exposed through launcher commands.
