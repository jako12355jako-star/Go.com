# Gunsmith — Desert Storm (AN2b, 2026-12-02)

The attachment / weapon-assembly system. Spec:
`research-reference/weapons-animation.md` §4 (10 slots; the
scope-on-sniper attach flow with a 1.2 s animation).
Status: **implemented + headless-proven** (66/66 checks,
`tests/gunsmith_test.gd`). No live phone test ran.

Original designs only — no real-world brand names, no copied
gunsmith UI, attachments or code from PUBG / Free Fire / CoD /
Battlefield. The claimed "Meta license" is unverified and is
NOT treated as authorisation to copy anything.

## 1. Files

| File | What it is |
|---|---|
| `scripts/attachments.gd` | The catalogue (was ORPHAN, zero callers — now wired). 10 slots, 29 attachments, stat deltas, validation, stat maths, procedural part meshes. |
| `scripts/gunsmith.gd` | NEW — `class Gunsmith`: attach/detach, slot validation, stat changes, the 1.2 s attach animation (as pure data), visible 3D parts, `apply_to_player()`. |
| `scripts/gunsmith_ui.gd` | NEW — `class GunsmithUI`: the screen logic (slots, stat bars, 3D preview, attach animation playback). |
| `scenes/gunsmith.tscn` | NEW — the gunsmith screen (Control + SubViewport 3D preview). |
| `scripts/weapons.gd` | Attachment sections ONLY (added `with_attachments`, `zoom_for`, `aim_fov_for`, `mount_attachments`, `unmount_attachments`). The INT3b BALLISTICS / PENETRATION section was NOT touched. |
| `tests/gunsmith_test.gd` | NEW — headless proof, 66 checks, PASS/FAIL per slot. |
| `tests/gunsmith_screenshot.gd` | NEW — renders the two proof screenshots under Xvfb. |

## 2. The 10 slots

From the spec §4.1 (PUBG Mobile + COD Mobile Gunsmith),
in `Attachments.SLOTS` order:

| # | Slot | What it changes | Socket on the weapon model |
|---|---|---|---|
| 1 | `scope` (Optic) | Zoom, spread, range, reload, ADS speed | `Socket_Scope` (top rail) |
| 2 | `barrel` | Range, recoil, reload (suppressor + compensator live here — see note) | `Socket_Barrel` (muzzle end) |
| 3 | `muzzle` | Recoil, flash, loudness | `Socket_Muzzle` (muzzle tip) |
| 4 | `grip` (Foregrip) | Recoil, spread, fire rate | `Socket_Grip` (underside rail) |
| 5 | `magazine` | Capacity, reload speed | `Socket_Magazine` (mag well) |
| 6 | `stock` | Recoil, spread, reload speed | `Socket_Stock` (rear) |
| 7 | `rear_grip` | Handling, fire rate, recoil | `Socket_RearGrip` (pistol grip) |
| 8 | `laser` | Hip-fire spread | `Socket_Laser` (side rail) |
| 9 | `ammunition` | Range, recoil, capacity (no visible part) | `Socket_Ammo` (internal) |
| 10 | `perk` | Reload / range / flinch (no visible part) | `Socket_Perk` (behaviour only) |

**Families with no gunsmith slots:** `rocket` (its forge slots
are tube / brace / tube-count) and `grenade` (throwable, not a
firearm) — `Attachments.NO_GUNSMITH_FAMILIES`. Every other
family (`rifle`, `pistol`, `shotgun`, `smg`, `sniper`, `lmg`)
has all ten.

**Muzzle vs barrel note:** the suppressor
(`barrel_suppressor`) and compensator (`barrel_compensator`)
were authored in the barrel slot before the 10-slot split and
stay there (stable IDs); the muzzle slot adds the flash hider
and muzzle brake. A future pass may move the two muzzle
devices — one `"slot"` value per entry, no API change.

**Catalogue count:** 29 attachments (sniper-compatible: 29 —
every slot has at least the default plus 1–3 real parts; see
`Attachments.list_attachments_for("sniper")`).

## 3. Attach flows

### 3.1 The scope-on-sniper flow (spec §4.2 — the reference flow)

`Gunsmith.scope_on_sniper_flow()` returns the exact steps:

1. Loot a 6x/8x scope from the ground or a crate.
2. Open the backpack / Gunsmith; the scope slot on the sniper
   highlights (empty optic rail glows).
3. **Attach animation (1.2 s)** — `Gunsmith.attach_animation_phases("scope")`:
   | Phase | Time | What happens |
   |---|---|---|
   | `lower` | 0.00–0.30 s | Lower the rifle; left hand moves to the scope |
   | `mount` | 0.30–0.75 s | Left hand slides the scope onto the top rail from the front |
   | `lock` | 0.75–1.00 s | Click into place (audible click); right hand tightens the locking lever |
   | `raise` | 1.00–1.20 s | Raise the rifle; look through the scope once (brief scope overlay flash) |
4. Done — zoom 1x → 8x, ADS speed −10%, reticle changes to the
   scope crosshair.
5. Detach is the reverse: loosen lever, slide scope off, stow
   it in the backpack (the UI plays the same lower/raise flow
   with no incoming part; the old part is removed at the end).
6. **In-match quick version:** auto-pickup equips compatible
   attachments into empty slots automatically — no full
   animation, just a "Scope attached" toast. API:
   `Gunsmith.quick_equip(attachment_id)` — it only fills an
   empty/default slot and never silently replaces a part the
   player chose.

The animation is exposed as pure data so it is headless-
testable and so `player.gd` (which owns the rig) can apply it:
`Gunsmith.attach_animation_pose(t, slot)` returns
`{phase, phase_index, gun_offset, gun_rotation, part_offset,
part_visible, overlay_flash}` for any `t` in `[0, 1.2]`. The
UI preview plays exactly these poses in `_process`; the
rig/bone part of the animation is `player.gd`'s job (see §6).

### 3.2 Every other slot

Same 1.2 s, four-phase flow, with a slot-specific mount step
(`attach_animation_phases(slot)`): magazine = "seat the
magazine with a palm slap", stock = "slide the stock onto the
rear of the receiver", everything else = "slide the part onto
the rail". Detach returns the slot to its default part.

### 3.3 Validation

`Attachments.validate_slot(weapon, slot, attachment_id)` —
`weapon` is a family id (`"sniper"`) or a dict with a
`"family"` key (a forge variant dict). Returns
`{ok, reason, family, slot, attachment}`. It rejects, in
order: unknown slot, unknown attachment, attachment from a
different slot, families with no gunsmith slots, and
attachments that do not fit the family (e.g. 8x on a pistol).

## 4. Stat changes — measured numbers

Deltas are applied by `Attachments.apply_deltas(base, loadout)`
(the same clamps as `WeaponForge`: range 20–300 m, fire-rate
interval 0.05–2.0 s, spread 0.001–0.09 rad, mag 1–150, reload
0.8–4.0 s, kick 0–0.08 rad, yaw 0–0.03 rad). **Damage is never
changed** — spec §4.1: no attachment adds damage. The base
dict is never mutated; `apply_deltas` returns a new dict with
extra keys `zoom`, `ads_mult`, `move_mult`, `range_raw`
(pre-clamp range) and `attachments` (the loadout).

Aim FOV: `50 / zoom` degrees (unscoped aim is 50° in
`player.gd`; a 4x scope aims at 12.5°, an 8x at 6.25°). An
earlier draft of the `attachments.gd` header said 75 / zoom —
that double-counts the base 1.5x aim zoom and is corrected
here and in the file.

### 4.1 Sniper base (Dune Sniper, `WeaponsData`)

damage 90 · range 260 m · fire-rate interval 1.40 s (0.71 /s) ·
mag 5 · reload 2.80 s · spread 0.002 rad · kick 0.060 rad ·
yaw 0.010 rad · zoom x1.0 · aim FOV 50.0°.

### 4.2 Scope-on-sniper: 8x Long-Range Scope alone (measured, test output)

| Stat | Before | After | Change |
|---|---|---|---|
| Zoom | x1.0 | **x8.0** | +700% |
| Aim FOV | 50.00° | **6.25°** | 50 / 8 |
| Range | 260 m | **300 m** (raw 351 m) | +35%, then the 20–300 m forge clamp |
| Spread | 0.002 rad | **0.001 rad** | −0.008, clamped at the 0.001 floor |
| Reload | 2.80 s | **3.05 s** | +0.25 s |
| ADS speed | x1.00 | **x1.10** | −10% (spec §4.2) |
| Move speed | x1.00 | **x0.92** | −8% (weight) |
| Damage | 90 | 90 | unchanged |

### 4.3 Per-slot attach on the sniper (measured, one attachment at a time)

| Slot | Attachment | Measured change |
|---|---|---|
| scope | 8x Long-Range Scope | zoom x8.0, range 260→300 (raw 351), reload 2.80→3.05 |
| barrel | Whisper Suppressor | kick 0.060→0.051 (−15%), range 260→247, loudness ×0.5, flash ×0.4 |
| muzzle | Flash Hider | flash ×0.3, loudness ×0.95 (no recoil change) |
| grip | Vertical Foregrip | kick 0.060→0.051 (−15%) |
| magazine | Extended Magazine | mag 5→8 (+50%), reload 2.80→3.00 |
| stock | Cheek Rest Stock | kick 0.060→0.053 (−12%) |
| rear_grip | Stippled Grip Tape | kick 0.060→0.057 (−5%), fire-rate interval ×0.97 |
| laser | Tactical Laser | spread −0.006 (0.002→0.001, clamped) |
| ammunition | Stopping Power Rounds | range 260→273 (+5%), kick 0.060→0.064 (+6%) |
| perk | FMJ Rounds | range 260→286 (+10%), kick 0.060→0.062 (+3%) |

### 4.4 Full recoil stack (measured)

Suppressor + vertical grip + cheek stock on the sniper:
kick 0.060 × 0.85 × 0.85 × 0.88 = **0.0381 rad** (−37%).
All 10 slots filled at once: damage stays 90.

### 4.5 What each attachment changes (UI text)

`Attachments.delta_summary(id)` renders one line per part,
e.g. `Zoom x8.0 | Range +35% | Spread -0.008 | Reload +0.25s
| Move -8% | ADS -10%`. The UI shows this line under every
attachment name, and the stat bars move green (better) / red
(worse) against the base weapon.

## 5. 3D mounting — attachments visible on the weapon model

`Gunsmith.mount_parts(gun_node, loadout)` / instance
`mount_on(gun_node)` mounts every mounted part as a child of
the weapon node named `Attach_<slot>` (old parts removed
first). Mount points, per weapon family, are the
`Attachments.SOCKETS` names:

- `Socket_Scope` — top rail, above the receiver
- `Socket_Barrel` — muzzle end, forward of the receiver
- `Socket_Muzzle` — muzzle tip, forward of `Socket_Barrel`
- `Socket_Grip` — underside rail, forward of the trigger
- `Socket_Magazine` — magazine well, below the receiver
- `Socket_Stock` — rear of the receiver
- `Socket_RearGrip` — pistol grip, below/behind the trigger
- `Socket_Laser` — side rail, left of the receiver
- `Socket_Ammo` / `Socket_Perk` — no visible part (internal /
  behaviour only)

**Today the parts are procedural** (BoxMesh / CylinderMesh
built by `Attachments.build_part_mesh()` at the fallback
`Attachments.PART_OFFSETS`, measured from the current
primitive gun: a 0.09 × 0.12 × 0.70 m box at Rig position
`(0.35, 1.25, 0.35)`, muzzle toward +Z). Reason: the weapon
`.glb` files on disk are single-mesh exports with no named
part submeshes and no sockets yet (same note as
`weapon_forge.gd`). When the models specialist ships parted
`.glb` files with the exact socket names above, `mount_part()`
parents the part to the socket node at local origin instead,
and `glb_part` (e.g. `"Scope/scope8x"`) names the intended
part mesh. The `Attach_<slot>` node names stay the same, so
nothing else changes.

Measured: 8 visible parts mount on a sniper gun node
(scope, barrel, muzzle, grip, magazine, stock, rear_grip,
laser); ammunition + perk have no mesh by design.
`Gunsmith.unmount_from(gun_node)` removes them all.

## 6. player.gd call site (DOCUMENTED — player.gd NOT edited by AN2b)

`player.gd` belongs to another specialist. The coordinator
wires these lines in; the API already exists and is proven by
the test (`apply_to_player` on a fake player with a `Rig/Gun`
node).

### 6.1 The API

```gdscript
var smith: Gunsmith = Gunsmith.create_for_family(player.current_weapon)
# ... player attaches parts in the gunsmith UI ...
var res: Dictionary = smith.apply_to_player(player, player.current_weapon)
# res = {ok, reason, mounted: Array, effective: Dictionary, aim_fov: float}
# It mounts the visible parts on Rig/Gun and stores:
#   player meta "gunsmith_effective_<weapon>"  -> effective weapon dict
#   player meta "gunsmith_loadout_<weapon>"    -> loadout dict
```

`Gunsmith.effective_for_player(player, weapon_id)` returns
the stored effective dict, or the base `WeaponsData` dict
when nothing is stored — so `player.gd` can swap it in
without branching.

### 6.2 Exact lines to change in `scripts/player.gd` (verified 2026-12-02)

Line numbers are from the file as it stands now; re-grep
before editing (another agent is editing `player.gd`
concurrently).

| # | Line (now) | What is there | Change |
|---|---|---|---|
| 1 | `:618–633` (`_input`, `match key_event.keycode:`) | `KEY_Q` drop, `KEY_1`–`KEY_4` weapon switch | Add `KEY_B:` → open the gunsmith for `current_weapon`: `GunsmithUI.open_for_weapon(get_tree().current_scene, current_weapon, Gunsmith.effective_for_player(self, current_weapon).get("attachments", {}))`. B is free (Q/1–4/E/R/G/T/C/Space/Shift/Esc are taken). While the UI is open, `player.gd` must ignore movement/shoot input — the UI sets `Input.mouse_mode = VISIBLE` on open and restores the previous mode on close; the caller should also gate `_physics_process` combat input on "gunsmith open" (e.g. check `get_tree().current_scene.has_node("Gunsmith")` or a flag the opener sets). |
| 2 | `:972` | `_camera.fov = lerpf(_camera.fov, 50.0 if _aiming else 75.0, delta * 10.0)` | Aim FOV must come from the loadout: `var aim_fov: float = Gunsmith.effective_for_player(self, current_weapon).get("zoom", 1.0)` → `lerpf(_camera.fov, 50.0 / aim_fov if _aiming else 75.0, ...)`. (Zoom is stored on the effective dict by `apply_deltas`; unscoped it is 1.0, so unscoped behaviour is unchanged.) |
| 3 | `:735` (`start_reload`), `:751` (`_finish_reload`), `:989` (bloom/recoil recovery), `:1001` (fire), `:1634` (`_shoot`) | `var w: Dictionary = WeaponsData.get_weapon(current_weapon)` (5 call sites; `:1634` also feeds `kick` at `:1649` and `mag` at `:1638`) | Replace each with `var w: Dictionary = Gunsmith.effective_for_player(self, current_weapon)`. That one swap carries the attachment stats (range, fire-rate, mag size, reload time, spread, recoil, loudness, muzzle scale) into reload, shooting and feel recovery. Do NOT change the INT3b ballistics call — penetration uses `WeaponsData.penetration_power()` (family-level, unaffected by attachments). |
| 4 | `:720` (`switch_weapon`) | Sets `current_weapon`, clears `_reloading` | After the switch, re-apply the stored loadout for the new weapon: `Gunsmith.from_save({"family": weapon_id, "loadout": <stored loadout>}).apply_to_player(self, weapon_id)` (or keep one `Gunsmith` per owned weapon on the player). The visible parts must re-mount because the `Gun` node is shared across weapons. |
| 5 | `:259` (`_build_body`), `:369` | `_gun_mesh.name = "Gun"` under `Rig` | No change needed — `apply_to_player` finds it via `get_node_or_null("Rig/Gun")`. If the rig is ever rebuilt from `.glb` files, keep a node named `Gun` (or a `WeaponSocket` node — see §5) or `apply_to_player` fails with `"Player has no Rig/Gun node"`. |

### 6.3 Menu / inventory open path (no menu rebuild — Stage 2, F2's job)

- **From the menu:** F2 adds one button (e.g. "Gunsmith") that
  calls `GunsmithUI.open_for_weapon(menu_root, Network.selected_weapon_or_default)` — the UI is a self-contained scene; the menu does not need to know its internals. The weapon the menu edits is the one the player will spawn with; the loadout must be saved (see §7) and re-applied on spawn via §6.2 step 4.
- **In-match:** `KEY_B` (see §6.2 row 1). There is no
  backpack/inventory UI in `player.gd` / `world.gd` today, so
  the gunsmith IS the inventory entry point for attachments;
  the in-match open edits the currently held weapon.
- **Persistence across the match:** the loadout lives in the
  `Gunsmith` object the UI owns and in the player metadata
  (§6.1). When the player picks up a new weapon, its loadout
  starts at defaults unless a saved loadout exists for that
  family (§7).

## 7. Forge variants

`Gunsmith.create_for_variant(variant_dict)` — the function
`attachments.gd`'s header referenced before it existed.
Forge part ids map onto the gunsmith slots of the same name:

| Forge slot | Forge id → gunsmith attachment |
|---|---|
| barrel | `std`→`barrel_standard`, `long`→`barrel_extended`, `short`/`compact`/`sawn`→`barrel_standard` (no gunsmith equivalent; closest match) |
| stock | `std`→`stock_standard`, `tactical`→`stock_cheek`, `folding`→`stock_folding`, `padded`→`stock_cheek` |
| magazine | `std`→`mag_standard`, `extended`→`mag_extended`, `drum`→`mag_drum`, `single`→`mag_standard`, `dual`→`mag_extended`, `triple`→`mag_drum` |
| scope | `none`→`scope_none`, `reddot`→`scope_reddot`, `scope4x`→`scope_4x`, `scope8x`→`scope_8x` |

Forge colour is cosmetic and is not a slot. Grip / muzzle /
rear_grip / laser / ammunition / perk start at their defaults.
The variant's own stats are the BASE the gunsmith deltas
apply to — forge deltas are not re-applied. Rocket / grenade
variants produce a gunsmith with no slots (`has_slots() ==
false`).

Save format: `Gunsmith.to_save()` →
`{family, loadout}`; `Gunsmith.from_save(dict)` restores it,
skipping unknown/incompatible entries (never crashes on an
old save).

## 8. UI

`scenes/gunsmith.tscn` + `scripts/gunsmith_ui.gd`
(`class GunsmithUI extends Control`):

- Left: 3D weapon preview in a `SubViewport` (own world,
  studio backdrop), rotatable by dragging; the 1.2 s attach
  animation plays on the preview gun using
  `Gunsmith.attach_animation_pose()`.
- Right: 10 stat bars (damage, range, fire rate, recoil,
  spread, magazine, reload, zoom, move speed, ADS speed) with
  green/red deltas against the base weapon. Damage always
  shows "fixed".
- Bottom: 10 slot buttons (5×2 grid); tapping a slot lists
  only the attachments that fit THIS weapon, each with its
  delta summary; the mounted one is marked ●. Tapping one
  attaches it (with the animation). The default entry detaches.
- Close: `Close [Esc]` button or Esc; mouse mode is restored
  on close. Signals: `closed`, `loadout_changed(weapon_id,
  loadout)`.

Layout note (measured, fixed during this task): with
`clip_text = true` a Button's minimum width collapses to
~8 px, so slot buttons also need `SIZE_EXPAND_FILL` or the
`GridContainer` leaves every column at 8 px; and the whole
screen must fit 1280×720 — the first draft was 1507 px wide
(long attachment text) and overflowed vertically, which
pushed the title off the top and the Close button off the
bottom. The shipped layout is verified to fit (title at
y=12, Close at y=677).

## 9. Verification

Commands (Godot 4.7.2, 2026-12-02):

```bash
~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/gunsmith_test.gd
# GUNSMITH_TEST RESULT: 66/66 PASS, exit 0
~/godot/godot --headless --path ~/workspace/battle-royale --import
# exit 0, no script errors (only a TLS handshake error to the asset-library network)
~/godot/godot --headless --path ~/workspace/battle-royale res://scenes/main.tscn --quit-after 90
# exit 0, no script errors
~/godot/godot --headless --path ~/workspace/battle-royale res://scenes/world.tscn --quit-after 600
# exit 0, no script errors
xvfb-run -a ~/godot/godot --rendering-driver opengl3 --path ~/workspace/battle-royale \
  --resolution 1280x720 -s res://tests/gunsmith_screenshot.gd
# GUNSMITH_SHOT RESULT: PASS, both frames saved
```

Caveat (pre-existing, not mine — documented in the README's
Known limits): running a script with `-s` reports
`Identifier not found: Sfx` in `scripts/explosion_fx.gd:191`
because `-s` mode does not load autoloads, which cascades
into `weapons.gd` → `gunsmith.gd` → the test script as
"Failed to compile depended scripts" — yet the test still
runs to completion and passes. The full project import and
the `main.tscn` / `world.tscn` headless runs (which DO load
autoloads) are clean, so this is the documented `-s`
artefact, not a gunsmith error. `explosion_fx.gd` was not
touched by this task.

Screenshots (1280×720, real rendered frames):

- `screenshots/gunsmith_ui_1280x720.png` — the gunsmith
  screen on the Dune Sniper with 8x scope, suppressor,
  muzzle brake, vertical grip, extended mag, cheek stock and
  tactical laser mounted. Honest judgement: complete and
  readable (title, preview, 10 stat bars with green/red
  deltas, 10 slot buttons, scope attachment list with the
  mounted 8x marked). The preview gun is dark and
  procedural (box/cylinder parts, not a detailed model) —
  the models specialist's parted `.glb` will replace it.
- `screenshots/gunsmith_sniper_scoped_1280x720.png` — close-up
  of the sniper with the 8x scope visibly mounted on the top
  rail, suppressor, grip, extended mag and cheek stock.
  Honest judgement: the mount is clearly visible and the
  sand reads as sand; the gun is a procedural
  box/cylinder build (dark, barrel runs off the left edge),
  not a finished weapon model.

No live phone test ran (none claimed).

## 10. Not done / open

- `player.gd` wiring (§6.2) — documented, not implemented:
  `player.gd` is outside this task's file list. Until the
  coordinator wires it, the gunsmith runs standalone (UI +
  tests) and does not change in-match shooting.
- Menu button — Stage 2 (F2). The one-call open is
  `GunsmithUI.open_for_weapon(parent, weapon_id, loadout)`.
- Real parted weapon `.glb` files with the §5 socket names —
  models specialist's job; procedural parts are the fallback
  until then. Mount-point offsets are measured for the
  0.70 m primitive gun; a longer sniper barrel puts the
  suppressor mid-barrel rather than at the muzzle tip in the
  preview — cosmetic only, same offsets the in-game gun uses.
- Weapon level / XP unlocks for attachments (spec §4.3) —
  not implemented; every attachment is available. That is a
  progression-design decision for the coordinator.
- The attach animation's rig/bone half (hands lowering the
  rifle, fingers on the lever) — `player.gd` / the rig
  animator's job; this task delivers the timing, the gun/part
  poses and the UI playback.
- Bipod sway bonus: the spec's scope flow mentions "sway
  −25% (with bipod)" — there is no bipod attachment and no
  sway stat in the game yet, so no number is implemented.
  The 8x scope's measured changes are in §4.2.
