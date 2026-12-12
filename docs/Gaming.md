# Aura Game Hub and Game Mode

Open the launcher with **Super+A**. Use **cmd: open game hub** for the library, **cmd: toggle gaming mode** for a temporary override, and **s: gaming profiles** for Settings. The gamepad in Game Hub changes the shell's workload. Clicking a game requests a launch through its original application. The gear on a tile selects its profile. The folder action opens its installed Steam directory in Aura Files.

## Shortcuts and IPC

Configure **Game Hub** and **Modo de jogo** in **Utilitários → Atalhos**. Both start unbound to preserve existing bindings. A running Hyprland session reads the two new command names on the next compositor configuration reload. The existing launcher and IPC work immediately.

```sh
qs -p ~/.config/quickshell ipc call gaming hub
qs -p ~/.config/quickshell ipc call gaming settings
qs -p ~/.config/quickshell ipc call gaming toggle
qs -p ~/.config/quickshell ipc call gaming follow
qs -p ~/.config/quickshell ipc call gaming active
```

**g:** lists games. Search with **g: orbit** or use **g: installed**, **g: favorites**, **g: recent**. The games provider starts in prefix-only mode. Enable universal results under **Jogos** or change its prefix and priority in **Busca**. Use the secondary actions to favorite an entry or reveal its directory. Only launches requested from the Hub or this provider contribute to the optional recent list. A request does not verify that a game finished starting.

## Local discovery

One on-demand Python scan reads local Steam libraries, installation flags and artwork paths. It supports conventional native and Flatpak Steam paths. A manifest needs a numeric matching app ID, installed flag and existing directory under steamapps/common. Known runtime entries are filtered. Other Steam tools and demos may appear. Steam launches use a fixed argument vector with the numeric ID. No store requests, login, game hooks or process list are needed.

The same catalog includes visible Game category desktop entries and applications registered via **Jogos → Biblioteca e perfis**. Choose an installed app and select **Adicionar jogo**. Registration changes only Aura's list. Heroic and Lutris games are available through exported desktop entries. Their private databases are not imported. Use refresh after installing or removing games. Artwork uses local files and bounded asynchronous delegates. Closing the Hub releases its view. Scanned metadata stays in session memory.

## Detection and restoration

Automatic detection and the HUD start off. Enable detection under **Jogos** and use the exact window class or Wayland app ID, case insensitive. **Incluir classes** and **Excluir classes** accept comma-separated values. The Steam option recognizes steam_app_ followed by digits. A fullscreen video alone is insufficient. The foreground workspace must contain a matching window. A per-game rule can also match windowed play. Use **Aplicar perfil** to save a class and choose default, quiet, HUD or never. Explicit exclusions win over automatic matches. If two games match, the first match in Hyprland's toplevel list supplies the policy.

A manual on override lasts until disabled, reset to automatic or a fresh shell process starts. Turning off an automatic activation suppresses it until matching windows leave. **Automático** or the follow IPC restores detection. Hot reload keeps the temporary override in the shell scene. A crashed or closed game drops off Hyprland's window list. Aura then recomputes the effective settings using the current preferences.

Hidden bars take one-based numbers, for example **1, 3**, or **\*** for all bars. Island numbers use **bar.group**, for example **1.2, 2.1**. Hiding everything still leaves launcher and IPC access. The other switches independently control the frame, desktop widgets, volume feedback, notification interruptions, previews, motion and sampling. User DND and muted applications remain authoritative. Optional critical and named application exceptions apply only to temporary quiet mode. History still follows notification preferences.

The pointer-transparent HUD on the focused output accepts **cpu, gpu, ram, temp, gtemp, clock**. RAM shows available memory in GiB. Unavailable readings are omitted. Explicit leases for the HUD, alerts and Monitor take priority over the eight-second economy fallback. Closing the HUD drops its lease. There is no shell-derived game FPS counter, MangoHud injection, GameMode launch wrapper, Steam configuration edit or hardware tuning.
