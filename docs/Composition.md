# AURAshell XIII.VI · Desktop composition

Open **AURA Settings → Composição**, search **cmd: open bar studio** or use the installed path.

```sh
qs -p ~/.config/quickshell ipc call composition studio
qs -p ~/.config/quickshell ipc call composition cycle
qs -p ~/.config/quickshell ipc call composition toggleFrame
qs -p ~/.config/quickshell ipc call composition reveal
qs -p ~/.config/quickshell ipc call composition classic
```

Studio and Reveal also appear in **Utilitários → Atalhos**, initially unbound. Give Reveal a key before hiding controls. Super+A still opens the launcher with its default binding. Keep the rescue command accessible from a terminal if disabling launcher popups.

## Cohesion and polish

Click the gear in Controls and use the back arrow in Settings to return. Escape closes the surface. A direct Settings shortcut reopens the last section on that output. A search result such as `s: screen frame` selects its own section. Click the bell on a banner to see history. Middle-click Music in the bar, then expand the deck for system volume. The library and mini player remain separate Music windows.

Under **Composição → Movimento**, choose Global or Superfície and change **Navegação**. Automática keeps direct Controls and Settings navigation continuous, including across different positions. Explicit panel navigation, including launcher commands and settings deep links, can move across the same output. Implicit handoffs require overlap. Pinned panels, other outputs and incoming alerts remain independent. Só sobreposição requires overlap for the shared panel too. Separada uses conventional exit and entry. Scope overrides use the same timing, curve and content controls. Select **Herdar movimento** to remove the local override. Reduced motion takes precedence. In JSON, `motion.handoff` accepts `auto`, `overlap`, or `separate`.

Changes activate Apply after a short edit pause. Returning to the original value restores the clean state. Use Undo after replacing a draft with a template. Selecting another saved profile parks a changed draft. Closing and returning to an editor restores pending edits within this shell session. Settings that already apply immediately still do. If saving fails, correct the storage issue and retry. Save pending work before reloading or exiting Quickshell.

## Bar Studio

Start with **Classic Islands** for the XII layout, **Full-width** for a continuous edge, **Floating** for an inset pill, **Integrated** for a bar and four-edge frame, **Vertical** for a left rail, **Zen** for a compact group or **Hybrid** for a continuous top bar and independent music island below. Each is an editable template. Applying a template under its existing name updates that profile. Change its name to save a copy. Cycling selects saved versions where present.

The diagram is a scaled 1920 × 1080 schematic with approximate module widths. Drag a group or its end handle, or fine tune using the numeric controls. The pin toggles guides and snapping. Select a bar and group, then click a module chip to edit it. The inspector switches between bar, island, module and global style. Arrows reorder siblings. The destination menu moves groups between bars or modules between groups. Split moves the second half into a new group. Merge joins the next group. Duplicate and remove act on the selected level. Undo and redo keep up to 30 draft edits.

Position runs along the selected edge. Zero is the start, 50 the middle and 100 the end. Width zero uses the available span for a bar and measured content for groups and modules. On vertical edges length runs down the screen. Minimum and maximum constrain the requested span. When space runs out, groups get scrollable shares. Use a wheel or drag to scroll. Tray and taskbar retain their page controls. Right-click the tray overflow arrow to change the visible budget. Use the return arrow by a field to clear its override or restore the schema default. The global style feeds the bar and independent islands. A group in a continuous bar stays transparent unless given a tone. Module backgrounds are optional. Tone roles respond to palette changes. A six-digit local hex value stays fixed.

- Use Aura Monitor for CPU, memory, temperature and GPU details. Existing profiles skip the old resource meters and volume indicator when loaded.
- Scroll over **Controles** to adjust volume. Middle-click for audio details, or right-click for EasyEffects or pavucontrol. The temporary volume readout has the same shortcuts. Left-click the readout to toggle mute, or drag the slider. Feedback hides 1.4 seconds after the last change. An open volume gesture provides its own feedback.
- In **Composição → Painéis**, choose **Volume** under **Superfície**. **Canto** selects any corner, with bottom right as the default. **Distância** adjusts the inset. Choose **Manual** for edge and position controls, or **Desativado** under **Estilo** to hide feedback. The output follows focus unless you choose one.
- Click the clock for a calendar. The arrow in the header opens time tools.
- Click Music for the full application and right-click for its mini player. Middle-click Music or playback for the deck. Hybrid also uses left-click on Music for the deck. The deck uses the existing player, artwork, progress and transport controls. With no track, it offers to open the library.
- The Files button follows the existing preference and appears during transfers. A newly inserted Files module can stay visible. Click during a job for its summary and use Files for operation management.

## Screen Frame

Edit each edge separately in **Moldura**. Decorative edges have empty input masks and no exclusive zone. Reserved edges reserve their thickness. Integrated edges can continue the geometry of an integrated bar. The top and bottom edges own the respective pairs of inner corner radii. The inverse corners require adjacent sides. Bar and island corners are convex. All dimensions are logical pixels. A bar's reservation is measured from the physical edge, including its inset. One reservation per edge covers the entire reserved depth. Autohidden bars are overlays while revealed.

Visibility options include always, hide on fullscreen, edge handle and shortcut. The handle is a small visible target at the center of the edge and disappears during fullscreen. The reveal action lasts 3.5 seconds. Workspace 0 matches all. Timeouts do not poll while hidden. Use a named output to restrict an element. The output selector by Apply assigns a profile to one display. Global sets the default. Explicit monitor assignments override it until changed to Global under **Perfis**. Select the same profile on two monitors to mirror its settings. Disconnected outputs retain their assignment.

## Panels and motion

Choose the popup separately in **Painéis**. The shell resolves the position against the active monitor's visible composition. Choose the edge, percentage and gap in every preset. A position of −1 retains automatic alignment. Use the original edge and position for the previous placement, including the draggable Files and Monitor coordinates. Automatic mode uses a real continuous parent when possible. Classic Islands defaults to separate fully rounded panels. Explicit island expansion requires the chosen module to be present and enough free space to contain the original island without invading either neighbor. When attachment fails, the configured floating placement wins. An island never receives concave wings.

Controls, history, banners, launcher, media, volume, clipboard, emoji, calendar, audio, file transfers, metrics, Files, Monitor, Game Hub and Settings use the shared presenter. Individual optional surfaces can be turned off. Settings, Files and Monitor remain reachable. Conventional popup, fade and instant presentations opt out of spatial travel. Floating surfaces can travel independently of the bar. Pinned panels have priority over normal panels, followed by banners and the volume overlay. Transients try unused sides before reusing a crowded area. On a completely occupied screen there may be overlap.

In **Movimento**, select a global, surface, bar, island or module scope. Choose Expressive, Fluid, Snappy, Soft, Minimal, Reduced or Instant. The curve plot and Test button work on the draft. Duration, return time, reveal timing, opacity, origin, corner interpolation and bounded spring parameters are adjustable. Existing global reduced motion and category preferences take precedence. A surface override wins over the motion inherited from the connected origin. Reversals retarget from current progress. Overshoot is bounded inside the layer envelope. Only compatible panels on one continuous interval keep their concave connection during a handoff. Layout changes invalidate the previous join immediately.

## Storage, migration and recovery

XII requires no settings conversion. An absent or invalid store uses Classic Islands. No desktop preference file is rewritten for this migration. Apply serializes the validated profile library through Quickshell's atomic FileView. Revert restores the previous saved library during this process. Assignments and removals on the Profiles page save immediately. Profile export writes one local JSON file at the path shown on that page, replacing the previous export. Import loads a draft for review. Give a draft a unique name before applying to keep both versions.

The store is `composition.json` inside the active Quickshell state directory, next to `desktop-preferences.json`. The exchange file is `aura-profile.json`. Version 1 of the library contains `active`, `outputs` (output name to profile name) and `profiles`. Each exported object has version 1 and a name. A minimal input follows.

```json
{
  "version": 1,
  "name": "Music desk",
  "bars": [
    {"kind":"islands","edge":2,"inset":12,"groups":[
      {"pos":50,"modules":["music","play","clock"]}
    ]}
  ],
  "popups":{"media":{"style":"island","anchor":"music","edge":2,"pos":50}}
}
```

Edges are top, right, bottom, left from 0 to 3. The optional `frame` array uses this order. `look` holds paint defaults and `motion` holds timing. `popups` maps surface IDs to validated presentation data. See `quickshell/core/Geometry.js` for the accepted IDs and bounds. The importer reconstructs data from an allowlist. No command, QML URL, file path or expression is accepted as a module. Limits are 24 profiles, 8 bars per profile, 12 groups per bar, 24 modules per group and 96 modules in total. Excessive bar stacks are capped at 36% of either screen dimension. Shrink or move excess bars to expose them.

Use the classic IPC action to restore the fallback across outputs. With a damaged store, preserve a copy of composition.json and move that one file aside while the shell is stopped, then relaunch the same installed path. Existing lock, wallpaper, widget and desktop preferences remain independent.
