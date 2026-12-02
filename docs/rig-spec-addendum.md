# Rig Spec Addendum — AN3b (2026-12-02)

Companion to `docs/rig-spec.md`. This file is the **delivery record**
for the three runtime modules (`scripts/rig_animator.gd`,
`scripts/face_anim.gd`, `scripts/wet_dirt.gd`) plus the bone
requirements INT1's Blender rigs must meet. The modules exist and
pass their headless test (`tests/rig_test.gd`, 13/13 PASS);
`docs/animation-integration.md` (AN1b) did **not** exist when AN3b
started, so the API below follows `docs/rig-spec.md` exactly and
AN1b reconciles against this file when their doc lands.

## 1. What was delivered

| File | Class | What it drives |
|---|---|---|
| `scripts/rig_animator.gd` | `RigAnimator` | Finger bones (trigger/grip/reload/throw/climb/drive), legs/feet (run/sprint/crouch/prone/crawl/jump/land/climb/swim/parachute), hands/arms (aim/throw/climb/drive), spine/hips lean, hair bone chains, cloth sway, helmet knock-off |
| `scripts/face_anim.gd` | `FaceAnim` | Head turns, eye look-at (eyes lead head ~0.2 s), blinking (2–6 s), jaw + mouth for callouts/shouts (viseme cycle A/E/I/O/U/M), FACS expressions (smile AU6+AU12, worry AU1+AU4, wide eyes AU5, hurt AU4+AU23); ARKit blendshapes when present, bone fallback otherwise |
| `scripts/wet_dirt.gd` | `WetDirt` | Wetness 0–1, dirt 0–1, drying in heat (~45 s sun, ~120 s shade, faster sprinting), dirt washed off by water, shake-off, drip + dust particles, material darkening/tinting |
| `tests/rig_test.gd` | — | Headless proof: 13 checks (see §5) |
| `tests/rig_screenshot.gd` | — | Rendered close-ups at 1280×720 (xvfb) |

## 2. Bone requirements for INT1's Blender rigs (must include)

Everything in `docs/rig-spec.md` §5 — all **59 bones**, exact
case-sensitive names, hierarchy of §1:

- Core (10): `root, hips, spine_1, spine_2, chest, neck, head,
  jaw, eye_L, eye_R`
- Arms (8): `shoulder_L/R, upper_arm_L/R, forearm_L/R, hand_L/R`
- Fingers (28): per hand `finger_thumb_*_1..2`,
  `finger_index/middle/ring/pinky_*_1..3`, chained `_1 → _2 → _3`
  under each `hand_*`, +Y along the finger
- Legs (8): `thigh_L/R, shin_L/R, foot_L/R, toes_L/R`
- Hair (5): `hair_1 … hair_5`, chained under `head` (3 minimum for
  short hair / helmeted variants; omit the tail bones you do not need)

Plus, for the face driver to use blendshapes:

- **Blendshapes (shape keys) on the head mesh, ARKit names:**
  `jawOpen, mouthOpen, mouthClose, eyeBlinkLeft, eyeBlinkRight,
  browInnerUp, browDownLeft, browDownRight, mouthSmileLeft,
  mouthSmileRight, cheekSquintLeft, cheekSquintRight, eyeWideLeft,
  eyeWideRight, jawForward`. All optional — `FaceAnim` uses
  whichever exist and falls back to bones for the rest.
- **Materials:** every skinned character material must be a
  `StandardMaterial3D` (or a shader with the same parameters) so
  `WetDirt` can duplicate it and write `albedo_color` /
  `roughness` per rig-spec §7. Do **not** share one material
  resource across two characters.

Verification for INT1 (run after the rigs land):
`RigAnimator.setup(glb_root)` then `missing_bones()` must return
`[]`; `FaceAnim.setup(glb_root)` then `blendshape_names()` lists
the shape keys above. The AN3b test builds a 59-bone Skeleton3D
and proves this path (`RIG_TEST skeleton_setup: PASS`).

## 3. Interim primitive path (what runs TODAY)

INT1's rigs have not landed yet. The current characters
(`player.gd` `_build_body()`, `bot.gd` `_ready()`,
`civilian.gd` `_build_placeholder_rig()`) are Godot primitives
with pivots `ArmL/ArmR/LegL/LegR` under a `Rig` Node3D and meshes
`Head/EyeL/EyeR/Hair/Helmet/Gun/Backpack/Vest/Body`. All three
modules auto-detect this path:

- `RigAnimator` maps rig-spec bone names onto those pivots
  (upper_arm → Arm pivot, thigh → Leg pivot, head → Head mesh,
  hair → Hair mesh). Legs/arms/spine/hips animate for real.
- **Fingers do not exist on the primitive rig** — finger curl is
  kept as queryable state (`get_finger_curl()`, e.g. trigger
  0.10 → 0.55 on fire) and is applied to real bones the moment a
  skeleton lands. No finger motion is visible on primitives;
  this is a stated interim limit, not a hidden one.
- `FaceAnim` rotates the Head mesh and scales/shifts the Eye
  meshes (blink = eye scale Y → 0.1; look = eye shift ±3 cm).
- `WetDirt` duplicates the primitive materials and darkens/tints
  them — fully visible on primitives today.

When the GLB rigs land, `setup()` prefers the Skeleton3D bones
for every bone it has and the primitive pivots retire for that
character (rig-spec §3). No AN3b code change is needed.

## 4. player.gd / bot.gd / civilian.gd call sites (NOT edited by AN3b)

AN1b wires these in. Exact sites, by file and line (read
2026-12-02; line numbers are for the current revision):

### player.gd — add in `_ready()` (after `_build_body()`, ~line 181)
```gdscript
_rig_animator = RigAnimator.new()
_rig_animator.name = "RigAnimator"
add_child(_rig_animator)
_rig_animator.setup(self)
_face_anim = FaceAnim.new()
_face_anim.name = "FaceAnim"
add_child(_face_anim)
_face_anim.setup(self)
_wet_dirt = WetDirt.new()
_wet_dirt.name = "WetDirt"
add_child(_wet_dirt)
_wet_dirt.setup(self, _rig_animator)
```
Member vars to declare near `_rig` (~line 128): `var _rig_animator:
RigAnimator = null`, `var _face_anim: FaceAnim = null`,
`var _wet_dirt: WetDirt = null`.

### player.gd — `_physics_process()` (starts ~line 698)
- After the sprint/crouch/prone state is computed (aim flag is set
  near the end of `_physics_process`, `_aiming = ...`): call
  `_rig_animator.set_locomotion(horizontal_speed, sprinting,
  _crouching, _prone, not is_on_floor(), swimming, strafe)` and
  `_rig_animator.set_aim(_aiming, current_weapon)`.
- In `start_reload()` (~line 673): after `_reloading = true`,
  add `_rig_animator.start_reload(current_weapon,
  float(w["reload_time"]))`.
- In `_shoot()` (~line 1521): after the muzzle-flash block, add
  `_rig_animator.on_fire()` and `_face_anim.set_aim_target(
  -_camera.global_transform.basis.z)` (eyes track the aim).
- In `throw_grenade()` (~line 1178): before spawning the grenade,
  add `_rig_animator.pose_throw(0.0)` then drive the phase from
  the throw timer (0.0 wind-up → 1.0 release); simplest correct
  wiring is `pose_throw(1.0)` at the spawn line (release pose).
- In `deploy_parachute()` (~line 589): add
  `_rig_animator.pose_parachute()`.
- In `set_in_vehicle()` (~line 601): when `vehicle != null` add
  `_rig_animator.pose_drive()`; when `vehicle == null` add
  `_rig_animator.set_locomotion(0, false, false, false, false,
  false)` to release the drive pose.
- In `take_damage()` (~line 1636): after the blood hook, add
  `_rig_animator.on_hurt(from_dir)` (use the hit direction),
  `_face_anim.on_hurt()`, and
  `_rig_animator.knock_helmet_off(...)` when the hit is hard
  (damage ≥ 25 or a headshot — AN1b picks the threshold; the
  dropped node is returned for the pickup conversion, see §6).
- In `die()` (~line 1792): add `_rig_animator.on_death()`.
- Swimming: in the `swimming` branch of `_physics_process`,
  `_wet_dirt.update(delta, true, ...)` is handled by WetDirt's own
  `_process` — but the owner must tell it the truth: call
  `_wet_dirt.enter_water(0.6)` once on entering the river
  (waist-deep) and `_wet_dirt.exit_water()` on leaving; the
  per-frame `update()` runs itself. `_wet_dirt.set_heat_factor()`
  can stay at the default 1.0 (Dust Valley sun).
- Sand: where `_spawn_footprint()` runs (~line 1240), add
  `_wet_dirt.add_dirt(0.02)` per footprint on sand; on slide
  (`_sliding`, `_physics_process`) add `_wet_dirt.add_dirt(0.15)`.

### bot.gd — same modules, bot call sites
- `_ready()` (~line 118, after the body is built ~line 139–179):
  same three `setup(self)` lines as the player (bot body is
  primitive today; skeleton path when INT1 lands).
- `_bot_shoot()` (~line 767): add `_rig_animator.on_fire()` and
  `_face_anim.set_aim_target(direction_to_target)`; on the
  reload branch (~line 774–775, where `callout_reloading` plays)
  add `_rig_animator.start_reload(current_weapon, 1.8)` and
  `_face_anim.shout("Reloading!", 1.2)`.
- First-sighting callout (~line 610–614, `callout_spotted`):
  add `_face_anim.shout("Enemy spotted!", 1.0)` and
  `_face_anim.set_expression("wide_eyes", 0.8)`.
- Retreat callouts (~line 629–631 `callout_retreat`, ~line 639–641
  `callout_help`): add `_face_anim.shout("Cover me!", 1.0)` /
  `_face_anim.shout("Need help!", 1.0)`.
- `take_damage()` (~line 800): add `_rig_animator.on_hurt(...)`
  + `_face_anim.on_hurt()` (same as the player).
- Bot locomotion: in `_physics_process()` (~line 592) after the
  velocity is set, add `_rig_animator.set_locomotion(
  horizontal_speed, false, false, false, not is_on_floor(),
  false)` and `_face_anim.look_at_point(_target.global_position)`
  when `_target != null`.

### civilian.gd — face + wet/dirt only (no weapons, no trigger finger)
- `_ready()` (~line 118, after `_load_model_or_placeholder()`):
  `FaceAnim.setup(self)` + `WetDirt.setup(self)` (no RigAnimator
  weapon poses; civilians never hold weapons — rig-spec §2).
- `_physics_process()` (~line 515): `_face_anim.look_at_point(
  nearest_player_pos)` when a player is near; `shout(...)` on
  the escort / help lines (civilian callouts are scripted text
  in `civilian_manager.gd`, not live mic).

## 5. API reference (exact signatures)

### RigAnimator (`scripts/rig_animator.gd`)
`setup(character: Node3D) -> bool` · `has_skeleton() -> bool` ·
`has_primitive_rig() -> bool` · `bone_names() -> Array` ·
`missing_bones() -> Array` · `update(delta, wind := Vector3.ZERO)` ·
`set_locomotion(speed, sprinting, crouching, prone, airborne,
swimming, strafe := 0.0, climbing := false, driving := false,
parachuting := false)` · `set_aim(aiming, weapon := "")` ·
`on_fire()` · `start_reload(weapon, duration)` ·
`is_reloading() -> bool` · `reload_progress() -> float` ·
`on_jump()` · `on_land(hard := false)` · `on_hurt(from_dir)` ·
`on_death()` · `on_knockdown(active)` · `pose_throw(phase)` ·
`pose_climb(phase)` · `pose_drive()` · `pose_swim(phase)` ·
`pose_parachute()` · `set_grip(weapon)` ·
`set_finger_curl(finger_key, curl)` — key like `"index_R"` ·
`get_finger_curl(finger_key) -> float` ·
`set_hair_state(wetness, dirt)` (called by WetDirt) ·
`knock_helmet_off(impulse := Vector3(0, 2.5, 0)) -> Node` ·
`put_helmet_on()` · `has_helmet() -> bool` ·
`get_pose_summary() -> Dictionary`

### FaceAnim (`scripts/face_anim.gd`)
`setup(character: Node3D) -> bool` · `has_blendshapes() -> bool` ·
`blendshape_names() -> Array` · `has_face_bones() -> bool` ·
`look_at_point(world_pos)` · `look_at_direction(dir)` ·
`set_aim_target(dir)` · `clear_look_target()` ·
`shout(text, duration := 1.0)` · `set_expression(name, weight :=
1.0)` — `"smile" | "worry" | "wide_eyes" | "hurt" | "neutral"` ·
`clear_expression()` · `blink_now()` · `on_hurt()` ·
`update(delta)` · `get_state() -> Dictionary` ·
`current_viseme() -> String`

### WetDirt (`scripts/wet_dirt.gd`)
`setup(character, rig_animator := null) -> bool` ·
`enter_water(depth_frac := 1.0)` · `exit_water()` ·
`add_dirt(amount)` · `add_mud(amount := 0.6)` · `wash_off()` ·
`shake_off_dirt()` · `set_wetness(v)` · `set_dirt(v)` ·
`set_heat_factor(f)` · `set_speed(s)` · `is_wet() -> bool` ·
`is_dirty() -> bool` ·
`update(delta, in_water := false, in_heat := true, speed := 0.0)` ·
`get_state() -> Dictionary` · `get_part_color(part_name) -> Color`
Public vars: `wetness: float`, `dirt: float` (0..1, clamped).
Constants: `DRY_TIME_HEAT = 45.0`, `DRY_TIME_SHADE = 120.0`,
`WET_DARKEN_CLOTH = 0.55`, `WET_DARKEN_SKIN = 0.75`,
`DIRT_TINT = Color(0.76, 0.66, 0.45)`.

## 6. Helmet knock-off — where the pickup lives

`RigAnimator.knock_helmet_off()` owns the knock-off (picked over
`wet_dirt.gd` because it owns the headgear node). It hides the
worn helmet, spawns a loose helmet prop that falls with gravity,
bounces once and rests in group `"helmet_pickup"`, and returns
the node. **The pickup itself is player/inventory territory and
is NOT implemented here** — AN1b (or the inventory owner) converts
the returned node into a real pickup: in `player.gd`
`_collect_pickup()` / `_try_interact()` (near line 1124), treat
group `"helmet_pickup"` like any other pickup (walk up + E →
`put_helmet_on()` on the wearer + remove the prop), and in
`world.gd` / `minimap.gd` read the group for the lost-item marker
(RDR2 does exactly this with hats — research §7).

## 7. Honest soft-body note (read this before claiming anything)

**This is NOT true soft-body cloth or per-strand hair simulation.**
What is implemented: bone-chain sway (hair = a 3–5 bone chain
with a travelling wave + wind, damped by wet/dirt; cloth = sway
on loose parts — backpack/vest — plus material/shader states).
True soft-body cloth (APEX Cloth) and per-strand hair (TressFX)
are PC/console solvers: they need a GPU compute solver, per-strand
collision and far more memory than a mid-range phone budget
allows in Godot 4.7.2. The README Animation section must say
exactly "bone chains + shader states, not true soft-body
simulation on mobile" — never claim real soft-body or per-strand
hair. The same note is in the headers of all three scripts and
in `research-reference/weapons-animation.md` §6.2–6.3 / §7.

## 8. Test results (2026-12-02, Godot 4.7.2)

`tests/rig_test.gd` — **13/13 PASS** (headless, exit 0):
`skeleton_setup` (59 bones, `missing_bones() == []`) ·
`grip_rifle` (index_R 0.10, middle_L 0.85) · `trigger_pull`
(index_R 0.55, finger bone angle 0.41 rad) · `reload_mid`
(progress 0.50, left fingers open 0.10) · `reload_done`
(progress 1.00, grip restored) · `sprint_stride` (max thigh
angle 0.38 rad) · `crouch_drop` (hips −0.280) ·
`face_look_left` (head yaw 0.60, eye yaw 1.10 — eyes lead) ·
`face_shout_smile` (jaw 0.58, smile weight 1.00) ·
`wet_dirt_materials` (13 materials tracked, wet r 0.20→0.11,
dirty r 0.50) · `dry_and_wash` (45 s heat → wetness 0.000,
wash → dirt 0.00) · `primitive_path` (LegL max rot 0.29 rad) ·
`helmet_knockoff` (dropped node in group `helmet_pickup`,
restored by `put_helmet_on()`).
The only ERROR/WARNING lines in the run are the known benign
headless-quit leaks (ObjectDB / dummy-renderer RIDs), the same
as every other `-s` test in this project.

## 9. Not done / limits

- **Not wired into the game yet** — `player.gd`, `bot.gd`,
  `civilian.gd` are read-only for AN3b; AN1b wires the call
  sites in §4. Until then the modules run only in the test and
  the screenshot scene. This is by design (audit rule: no call
  site = orphan; the wiring owner is named, not skipped).
- **No live phone test** — none ran, none claimed.
- **Fingers invisible on the primitive rig** (no finger bones
  exist there yet) — state only, applied when INT1's rigs land.
- **No keyframed animation clips** — all animation is procedural
  at runtime (rig-spec §9), by design.
- **No blendshapes exist yet** — no head mesh with shape keys
  has been delivered; `FaceAnim` runs on the bone/mesh fallback
  until INT1 adds them (see §2).
- `docs/animation-integration.md` (AN1b) did not exist when this
  was written; AN1b reconciles against this addendum.
