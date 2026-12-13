# Gesture Studio

XV adds optional interaction zones to the perimeter of each output. The desktop keeps its current bars, shortcuts and panel preferences until you choose a change.

## Try the session drawer

1. Open **Settings → Gestos**, use **Super+A** and search for `s: gestures`, or run `qs -p ~/.config/quickshell ipc call gestures studio`.
2. Keep **Classic Session**. Click **Desativado** to enable it and **Salvar** to persist. Close Settings.
3. Hold the pointer over the middle of the right edge for 70 ms. The activation band is four logical pixels deep and runs from 36% to 64% of the output height.
4. Drag parallel to the edge to adjust volume. A click on the speaker toggles mute. Drag perpendicular to the edge to move the whole control inward. Halfway through the default 84 px pull, the volume section has shifted 42 px. Continue to see lock, suspend, logout, restart and shutdown.
5. Release above the threshold to settle. Pull in reverse to contract. A deliberate first click arms a session button for three seconds. Click that same check mark again to confirm. The release, wheel and studio preview cannot invoke these actions.
6. Right-click to pin or unpin. Middle-click to close. Escape cancels a pull or closes a surface when the layer has keyboard focus. The terminal command `qs -p ~/.config/quickshell ipc call gestures close` dismisses active drawers.

## Design a profile

Use **Perfil** to add Classic Session, Distributed, Gesture-only Zen, Media, Productivity, Gaming-safe or Empty. Each creates an editable copy. Distributed includes optional audio output and microphone controls between volume and session, plus a left rail, top clock and media, notification region, lower app drawer and the lower-right system shortcut. Zen hides the underlying bars and frames for this profile. Disable gestures to restore them. Gaming-safe uses a small Shift-drag region and suspends during games.

- **Região** selects a monitor, composition, activation strip, position, thickness and priority. Click a border in Editar to create a zone. Drag its middle to move across edges or either end to resize. Positions snap near quarter points. Vertical positions run from top to bottom. Horizontal positions run from left to right. Place the start or end at a corner to use that edge's normal. A higher priority wins intersections, then the first region in profile order. Warnings list clipped or blocked regions on the displayed monitor. Duplicate and scope a higher-priority zone to override a shared region.
- **Etapas** shows each snap point. Drag a handle to reorder, duplicate or reset the selected step. The first step is always a reveal. **Inserir atrás** moves all existing sections inward and introduces the new section at the edge. **Adicionar à frente** leaves existing sections at the edge and grows toward the interior. **Substituir** interpolates the dimensions and fades between sections. A stage inherits the region order unless set explicitly. A zero distance or size selects automatic sizing.
- **Módulos** filters registered presentations. Click a name to replace the selected module or + to combine. Move entries with the arrows. Select the layout, padding and spacing in Etapas. Weight divides a single row or column. Grid cells share a common size. A semantic fill makes the module radius visible. The desktop palette supplies the colors.
- **Gesto** edits the region or profile defaults. Reset arrows remove an override. The hover and pull trigger accepts direct drags as well. The wheel can select a stage, step output volume, change workspace or skip tracks. Activation distance arms the gesture. Percurso maps pixels to one full stage. Abrir and Voltar set separate thresholds. A quick flick above the configured speed chooses the next snap in the flick direction. Set velocity or elasticity to zero to disable that effect. Reduced motion keeps direct control but removes automatic travel.
- **Simular** accepts hover and pulls on the diagram. Inspect the fractional stage number. The selected size or composition is for this preview only. It draws safe module representations, uses no desktop actions, and allows editing a disabled zone. The current monitor uses painted anchors. Other sizes and preset bars are schematic.
- **Aplicar** tries the draft on the desktop while this editor remains loaded. **Salvar** writes atomically. **Cancelar** discards the draft and trial. Unsaved changes survive navigation within the current shell session. Up to 32 undo states are kept while editing. Export writes one profile to the path shown on Perfil. Import adds a copy for review. File contents never define executable code.

## Size a stack

In **Gesto → Tamanho dos módulos**, choose the profile defaults or the current region. The diagram shows the full stack while editing this page. Use **Simular** to pull through the steps.

- **Maior na borda** is the default. Starting at the innermost visible module, each position toward the edge grows by **Aumento** (12 px by default). Classic Session starts at 72 px for volume and 84 px for session controls. **Maior no interior** reverses that order. Adding a stage in front recomputes the existing positions. Replacing a group starts a new sequence.
- **Uniforme** keeps the previous module-specific sizes and common length without adding progression. Use it to keep custom layouts that already have hand-tuned dimensions.
- **Base** uses each module's preferred depth at zero. A positive value gives the stack a common starting depth. Growth applies to rows or columns running toward the edge. Modules occupying the same depth share a rank. **Mínimo** and **Máximo** limit the progression. Equal sizes are possible at a limit.
- **Espaço entre etapas** separates stages. **Etapas → Intervalo** still separates modules within one stage. **Etapas → Escala** adjusts that step's preferred depth as a percentage. Explicit stage limits take priority. Use the existing module weights to divide a row or column. **Raio dos cantos** keeps the configured radii or scales them with depth.
- **Gesto → Raio da junção** sets the radius of the paired concave and convex curves between modules (1–64 px, default 26). The curves adapt to the space available during a pull. Choose the profile default or override it for one region. This leaves module sizes and outside corner radii unchanged.
- The shared outline follows the animated rows or columns. **Módulos → Margem externa** sets the padding along the screen edge for a single module (0–36 px). Reset it to inherit **Etapas → Margem**. The outline stays inside the available stage envelope. Modules at the same depth share the outer contour. Trimmed areas pass input through, apart from the activation strip and the temporary pointer lane during a pull.
- Automatic drag travel follows the change in stack depth. An explicit **Percurso** still wins. Oversized stacks compress to fit the output, which can reduce control sizes. Split very dense groups into replacement stages if needed.

## Interaction boundaries

- Hover stays passive. Outside-click dismissal uses a Hyprland focus grab and can require focus. The launcher retains priority. Use **Manual** for a drawer that stays open until dismissed. **Voltar ao início** leaves the compact stage visible. The remaining policies close on exit or inactivity. Under one-per-monitor or one-per-edge ownership, a pinned drawer blocks competitors. Independentes allows overlap. Substituir até fixadas deliberately permits displacement of pinned gestures.
- A stage with one full-panel destination offers a button and can hand off on deliberate click or drag release. Hover and wheel alone never transfer focus to another panel. Disable **Abrir painel ao soltar** to require the button. Multiple destinations always require a button. Panel settings still govern availability, output and separate transitions. Another output or an independent app cannot inherit the same native layer. Aura Music remains standalone.
- Pointer motion, clicks, wheel and local Qt drag events work inside the configured regions. A touchpad acting as a mouse uses those same events. No global touchpad swipe hook is installed. Qt may deliver direct touch drags to the layer. Physical touch and touchpad hardware were not verified. Direction filtering uses motion delivered within the region. Wayland provides no pre-entry path to an ordinary client. Very thin zones work best with **Qualquer**. Modifiers gate actions, but the configured strip remains a compositor input region.
- No edge handles exist while the desktop is starting, while locked, or on an exclusive fullscreen output. In windowed Gaming Mode, regions default to off. A region can opt into manual input, Shift, volume only if volume is in its first stage, or normal operation. All overrides are temporary.
- Use a separate stage or a larger size when controls become cramped. Panels use fixed upright content, shrink sections to fit the available normal axis, and clip at the outline. Extremely dense custom combinations can lose legibility. There is no general nested layout editor, global brightness action or direct embedding of arbitrary desktop applications.

## Saved schema, version 1

The file lives at `Quickshell.stateDir/gestures.json`. The profile exchange uses `aura-gestures.json` alongside it. Both are JSON documents. The export deliberately sets enabled to false. Import takes the selected profile into the current draft. The UI does not evaluate expressions, accept paths to components, or dispatch imported commands. Unknown properties, invalid ranges, repeated names, unsupported modules and empty visible stages fail validation.

```json
{
  "version": 1,
  "enabled": false,
  "active": 0,
  "profiles": [{
    "name": "Classic Session",
    "policy": "monitor",
    "zen": false,
    "defaults": {},
    "zones": [{
      "id": "session",
      "edge": 1,
      "start": 36,
      "end": 64,
      "stages": [
        {"items": [{"id": "volume"}]},
        {"order": "behind", "items": [{"id": "session"}]}
      ]
    }]
  }]
}
```

| Level | Contract |
|---|---|
| Root | One to 16 profiles. Active is a zero-based index. Enabled is a boolean. |
| Profile | Unique name, defaults object, optional zen, policy of monitor, edge, multiple or replace. Up to 32 zones. |
| Zone | Unique id, enabled, output and composition names (empty matches all), edge 0 top, 1 right, 2 bottom or 3 left. Unit is % or px. Start precedes end. Thickness 1–32, priority −100 to 100 and handle visibility. |
| Defaults and zone overrides | trigger pull, hover, click or drag. Modifier none, shift, ctrl or super. Approach any, normal, positive or negative. Scroll stage, volume, workspace, media or none. Collapse exit, compact, outside, manual or idle. Game off, manual, shift, volume or allow. Animation spring, ease or instant. Join is boolean. |
| Sizing | Profile defaults and zones accept `sizing` (outward, inward or uniform), `baseSize` (0–320), `growth` (0–64), `minSize` (40–320), `maxSize` (40–640), `stackGap` (0–48) and `cornerMode` (inherit or scale). Stages accept `sizeScale` (50–200 percent). |
| Timing | dwell, exit and timeout in ms. Hysteresis and activation in logical px. ClickStage is one-based. Velocity in px/s. Stiffness and damping scale the Motion profile. Resistance bounds overscroll. |
| Stage | One to 12 per zone. Order behind, front or replace. Distance in pixels, threshold and release in percent inherit from the zone. Depth, length, min, max, radius, tone, layout, align, padding, gap and reveal customize presentation. autoOpen is valid only for a single panel destination. |
| Item | One to eight per stage. Registered id, variant compact, standard or expanded, show flag, weight, tone and radius. |

The precise numeric limits and defaults live alongside validation in [GesturePlan.js](../quickshell/core/GesturePlan.js). The [registry](../quickshell/core/GestureModules.js) lists all identifiers. See [registration](Architecture.md#register-a-presentation) for the trusted component contract.
