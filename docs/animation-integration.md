# Animation Integration Interface — Desert Storm (AN1b, 2026-12-02)

**Status:** AN1b (per-weapon animation system) is **landed**. AN3b's
modules (`RigAnimator`, `WetDirt`, `FaceAnim`) are **NOT landed yet**
— no `rig_animator.gd`, `wet_dirt.gd` or `face_anim.gd` exists on
disk (audit-wiring.md, 2026-12-02). This document is the contract
AN3b implements to. `AnimationController` calls every AN3b function
through a **guarded dispatch** (`has_method()` + bound-node check),
so the game runs identically with or without AN3b's modules: when a
module is absent the call is a silent no-op and the procedural pose
system below is the whole animation. **No call site in this system
is ever left broken.**

## 0. What is procedural vs what is keyframed (honest label)

**Everything in this system is procedural at runtime.** There are
**no imported animation clips, no mocap clips, and no keyframed
`.glb` animations** in the build. Every pose below is computed each
frame from state — weapon family, aim blend, reload progress,
fire pulse, switch phase, throw stage, speed, crouch, air time —
by `WeaponAnims` (data + pose functions) and applied by
`AnimationController` (the state machine + blender). The finger
curls are computed scalar channels (`trigger_curl`, `grip_curl_*`,
`finger_spread`); on the current **primitive rig** (box/capsule
body parts in `player.gd:_build_body()`) there are **no finger
bones**, so curls are forwarded to `RigAnimator` for the future
GLB rig and only show on the primitive rig as hand/grip pose.
When the Blender rigs from `docs/rig-spec.md` land, the same curl
values drive the real `finger_*` bones.

**Clip-driven poses (INT1's parallel work) plug into the same
interface:** a future clip source implements
`get_weapon_pose(family, action, t) -> Dictionary` in the pose
channel format of §4 and is registered with
`AnimationController.set_clip_pose_provider(node)`. The controller
queries the provider first and falls back to procedural poses when
it returns an empty Dictionary. Until INT1 lands a clip source,
procedural is the only source. **Never claim mocap clips that are
not imported.**

True soft-body cloth / per-strand hair is **not** in this system
(PC/console tech — see `research-reference/weapons-animation.md`
§6.2–6.3 and `docs/animation-resume.md`): hair/cloth are bone
chains + shader states owned by AN3b (`RigAnimator` hair sway,
`WetDirt` material states).

## 1. Ownership (one writer per bone/part — rig-spec.md §6)

| System | Writes | Never writes |
|---|---|---|
| `AnimationController` (AN1b) | Weapon-layer pose on the **primitive rig**: `ArmL`/`ArmR` rotations, `Gun` position/rotation, `MuzzleFlash` follow, `Head` pitch, `Rig` lean — via the pose channels of §4 | Legs, whole-body transform, camera, capsule. Locomotion (stride, crouch dip, landing, parachute) stays in `player.gd:_update_character_animation()` and is passed to the controller as context (§3). |
| `RigAnimator` (AN3b) | GLB rig bones when a rig exists: `hips`, `spine_*`, `chest`, `shoulder_*`, `upper_arm_*`, `forearm_*`, `hand_*`, all `finger_*`, `thigh_*`, `shin_*`, `foot_*`, `toes_*`, `hair_*` | `neck`, `head`, `jaw`, `eye_*` |
| `FaceAnim` (AN3b) | `neck`, `head`, `jaw`, `eye_L`, `eye_R` (look / blink / shout / visemes) | Everything below the neck |
| `WetDirt` (AN3b) | Material parameters only (albedo darkening / sand tint / roughness) + hair-sway weight handed to `RigAnimator` | Bone transforms (never rotates a bone itself) |
| `player.gd` / `bot.gd` | Whole-character transform, camera, gun mesh, capsule | Bone rotations (that is the animators' job) |

If a future system needs a bone another system owns, it goes
through that system's public function (e.g. `RigAnimator.on_fire()`),
never by writing the bone directly.

## 2. Files (AN1b)

| File | Class | Role |
|---|---|---|
| `scripts/weapon_anims.gd` | `WeaponAnims` (RefCounted, static API) | Per-family animation **data + pose functions**. No node, no state — pure functions of (family, phase). |
| `scripts/animation_controller.gd` | `AnimationController` (RefCounted) | The central animation **brain**: state machine (idle / fire / reload / switch / melee / throw), blending, guarded AN3b dispatch, clip-provider hook. Owned by `player.gd`. |
| `scripts/player.gd` (animation sections only) | — | Calls the controller from `_shoot()`, `start_reload()`, `_finish_reload()`, `switch_weapon()`, `throw_grenade()`, `melee_attack()` (new), and `_update_character_animation()` / `_process()` (gun sway). A2 input functions and P1 physics sections untouched. |
| `tests/animation_test.gd` | SceneTree test | Drives fire / reload / switch / throw / melee for every family against a real `player.tscn` instance and prints PASS/FAIL per family. |

## 3. AnimationController — public API (AN1b, implemented)

```gdscript
var controller := AnimationController.new()
controller.setup(player)                 # player: the CharacterBody3D; grabs Rig parts, Gun, MuzzleFlash
controller.bind_rig_animator(node)       # AN3b RigAnimator node (optional; null until AN3b lands)
controller.bind_wet_dirt(node)           # AN3b WetDirt node (optional)
controller.bind_face_anim(node)          # AN3b FaceAnim node (optional)
controller.set_clip_pose_provider(node)  # INT1 clip source (optional; see §6)

controller.set_weapon(family: String)    # family in WeaponAnims.FAMILIES; unknown -> "rifle"
controller.on_fire(family: String)       # trigger pull: fire pulse + recoil + RigAnimator.on_fire()
controller.on_reload_start(family: String, duration: float)   # begins step-by-step reload
controller.on_reload_finish()            # reload completed (ammo already applied by player)
controller.on_reload_cancel()            # interrupted (switch / death) — pose returns to stance
controller.on_switch(from_family: String, to_family: String)  # lower old, raise new
controller.on_melee(family: String, kind: String) -> bool     # strike; false if family has no melee
controller.on_throw_start()              # grenade: pin pull + wind back
controller.on_throw_release()            # grenade leaves the hand: throw + follow-through
controller.set_aiming(aiming: bool)      # aim state (controller also reads it from ctx)
controller.update(delta: float, ctx: Dictionary) -> void       # every _process; applies the weapon-layer pose

controller.is_busy() -> bool             # true while reload / switch / melee / throw is playing
controller.get_state() -> Dictionary     # {action, action_t, action_dur, family, reload_step,
                                         #  reload_step_name, reload_progress, trigger_curl,
                                         #  grip_curl_l, grip_curl_r, melee_kind, throw_stage}
controller.reload_step() -> int          # current reload step index (-1 when not reloading)
controller.reload_step_name() -> String  # current reload step name ("" when not reloading)
```

**`update()` context dictionary** (keys the controller reads; all
optional, missing keys fall back to safe defaults):

| Key | Type | Meaning |
|---|---|---|
| `speed_blend` | float 0..1 | Smoothed horizontal speed (locomotion) |
| `aim_blend` | float 0..1 | Smoothed aim (right-mouse) blend |
| `crouch_blend` | float 0..1 | Smoothed crouch blend |
| `air_blend` | float 0..1 | Smoothed airborne blend |
| `strafe_blend` | float -1..1 | Smoothed strafe (left/right) |
| `bob_phase` | float | Walk-bob phase (drives arm swing / gun bob) |
| `aiming` | bool | Currently aiming |
| `reloading` | bool | Reload in progress |
| `reload_progress` | float 0..1 | Reload progress (0 = start, 1 = done) |
| `parachuting` | bool | Parachute arms-out pose |
| `in_vehicle` | bool | Riding — weapon layer passes through (no weapon pose) |
| `knockdown` | bool | Knockdown — weapon layer passes through |
| `sway_x`, `sway_y` | float | Mouse-look gun sway (springs back to 0) |
| `gun_kick` | float | Gun-mesh kickback along the barrel (decays in player) |

**State machine.** One action at a time; priority
`melee > throw > reload > switch > fire-pulse`. Starting a
higher-priority action cancels a lower one (switch cancels a
reload — `player.gd` already clears `_reloading` on switch, and
the controller mirrors it with `on_reload_cancel()`). Fire is a
pulse, not a state: it spikes `trigger_curl` and the recoil
offsets and decays in ~0.12 s, so full-auto fire re-pulses every
shot. Reload/switch/melee/throw are timed actions with a
duration; when the timer expires the controller returns to the
stance/aim pose. `update()` is safe to call with no weapon set
(defaults to `"rifle"`).

## 4. Pose dictionary (the channel contract)

Every pose function returns a `Dictionary` with these keys
(all optional — a missing key means "leave that channel alone"):

| Key | Type | Meaning |
|---|---|---|
| `arm_l`, `arm_r` | Vector3 | Target rotation (radians) of the `ArmL` / `ArmR` pivots. Convention: `rotation.x` negative = arm raised forward (aim ≈ −1.05); `rotation.z` = arm spread (parachute ±0.6). |
| `gun_pos` | Vector3 | Target `Gun` position in rig space (hip ≈ `(0.35, 1.25, 0.35)`, aim ≈ `(0.0, 1.32, 0.45)`). |
| `gun_rot` | Vector3 | Target `Gun` rotation (radians) — dip during reload, tilt during switch. |
| `gun_kick` | float | Extra gun kickback along +Z (added to the player's `_gun_kick`). |
| `rig_lean` | float | Extra `Rig.rotation.x` lean (positive = forward) for reload dips / recoil rock. |
| `head_pitch` | float | Extra head pitch (radians, negative = look down at the weapon during reload). |
| `trigger_curl` | float 0..1 | Right index finger curl: 0.1 = resting on receiver, 0.55 = trigger pulled. |
| `grip_curl_l`, `grip_curl_r` | float 0..1 | Left/right hand grip curl: 0.05 = open (releasing mag), 0.9 = tight (seating mag). |
| `finger_spread` | float 0..1 | Finger spread (grenade throw release, climb reach). |
| `thumb_curl` | float 0..1 | Thumb curl (mag-release press, slide pinch). |

`WeaponAnims` pose functions (all static, all pure):

```gdscript
WeaponAnims.FAMILIES: Array[String]          # ["rifle","pistol","shotgun","smg","rocket","sniper","lmg","knife","grenade"]
WeaponAnims.is_family(id: String) -> bool
WeaponAnims.family_data(family: String) -> Dictionary   # full data row (stance/aim/recoil/reload/melee)
WeaponAnims.stance_pose(family: String, aiming: bool) -> Dictionary
WeaponAnims.fire_impulse(family: String) -> Dictionary  # {gun_kick, arm_kick, rig_rock, trigger_curl}
WeaponAnims.reload_steps(family: String) -> Array       # [{id, name, weight, pose: Dictionary}, ...]
WeaponAnims.reload_pose(family: String, progress: float) -> Dictionary  # pose + _step/_step_name
WeaponAnims.switch_pose(from_family: String, to_family: String, phase: float) -> Dictionary
WeaponAnims.melee_pose(family: String, kind: String, t: float) -> Dictionary
WeaponAnims.melee_kinds(family: String) -> Array[String]
WeaponAnims.throw_pose(stage: int, t: float) -> Dictionary  # stage 0 pin-pull, 1 wind-back, 2 throw, 3 follow-through
WeaponAnims.switch_duration(from_family: String, to_family: String) -> float
WeaponAnims.melee_duration(family: String, kind: String) -> float
```

## 5. AN3b module interfaces (TO IMPLEMENT — exact signatures)

### 5.1 RigAnimator (`scripts/rig_animator.gd`, class `RigAnimator`)

Drives the GLB rig bones of `docs/rig-spec.md` (§1–§2, §6).
Look bones up **by the exact rig-spec names**; skip any missing
bone (never crash). One writer per bone (§1 above). All methods
are called by `AnimationController` **only through the guarded
dispatch** — if the node is not bound, or the method does not
exist, the call is skipped.

```gdscript
func setup(character: Node) -> void
    # Bind to a character node (player / bot / civilian). Find the
    # Skeleton3D / bone nodes by rig-spec names; cache them. Safe to
    # call on a primitive-rig character (no bones found -> idle).

func set_weapon_pose(pose: Dictionary) -> void
    # Apply one pose Dictionary (§4 channels) to the GLB bones:
    # arm_l/arm_r -> upper_arm/forearm/hand chain, gun_pos/gun_rot
    # -> GunMount, trigger_curl/grip_curl_*/finger_spread/thumb_curl
    # -> finger_* bones (curl 0.05..0.9 rad across segments 1/2/3,
    # rig-spec §2), rig_lean -> spine_1/spine_2/chest, head_pitch
    # is NOT applied here (FaceAnim owns the head).

func on_fire(weapon_family: String) -> void
    # Trigger-finger pull: finger_index_R curl 0.1 -> 0.55 -> 0.1
    # in ~0.08 s, plus the family recoil kick on the arms/chest.
    # Called by AnimationController.on_fire() after it sets its own
    # fire pulse; the two must agree on timing (same frame).

func on_reload(weapon_family: String, step_index: int, step_name: String, progress: float) -> void
    # Called every frame during a reload with the current step
    # (see WeaponAnims.reload_steps). Finger work per step:
    # mag release = thumb press, mag out = fingers open (0.05),
    # mag seat = fingers close (0.9) + palm slap, charge/slide =
    # fingers pinch the charging handle / slide serrations.

func on_switch(from_family: String, to_family: String) -> void
    # Lower the old weapon (hands leave the gun), raise the new
    # one, re-grip. Duration from WeaponAnims.switch_duration().

func on_melee(weapon_family: String, kind: String) -> void
    # Strike pose for the kind (WeaponAnims.melee_kinds). The whole
    # body moves (shoulder -> hip -> front foot steps in), not just
    # the arm; the hand never leaves the weapon.

func on_throw(stage: int, progress: float) -> void
    # Grenade throw stages (WeaponAnims.throw_pose): 0 pin pull
    # (ring visibly pulled), 1 wind back (fingers clamp the spoon),
    # 2 throw (arm snap, spoon flies off), 3 follow-through.

func set_aim(aiming: bool, aim_target: Vector3) -> void
    # Aim pose: arms to the weapon, cheek to stock for long guns,
    # trigger finger extended along the receiver while aiming.

func set_hair_sway(amplitude: float, droop: float) -> void
    # Hair bone-chain sway (rig-spec §4): amplitude from speed +
    # wind, droop from WetDirt wetness (wet hair hangs heavier).
    # Called by RigAnimator itself each frame from WetDirt state;
    # AnimationController does NOT call this directly.

func get_weapon_pose(family: String, action: String, t: float) -> Dictionary
    # CLIP PROVIDER HOOK (INT1): if a keyframed clip exists for
    # (family, action) at time t, return its pose in §4 channels;
    # otherwise return {}. AnimationController queries this first
    # when a clip provider is registered (see §6).
```

### 5.2 WetDirt (`scripts/wet_dirt.gd`, class `WetDirt`)

Material-parameter states only — never rotates a bone
(rig-spec §7). Called by `AnimationController` **only** for the
state setters; the per-frame material update is WetDirt's own
`_process` (or an explicit `update(delta)` called from the
character's `_process`).

```gdscript
func setup(character: Node) -> void
    # Duplicate each character material once, store the authored
    # base colour per part (shirt / pants / skin / hair). Never
    # edits the shared .glb material resource.

func set_wetness(v: float) -> void   # 0..1, rises in water, dries in sun/heat over ~45 s
func set_dirt(v: float) -> void      # 0..1 sand/mud tint (Color(0.76, 0.66, 0.45) by 0.6 at dirt=1)
func set_blood(v: float) -> void     # 0..1 blood decal darkening (persists for the match)
func set_snow(v: float) -> void      # 0..1 white dusting (Ember Coast nights; melts near fire)
func get_wetness() -> float
func get_dirt() -> float
func update(delta: float) -> void    # apply current values to the duplicated materials
```

Wet values (rig-spec §7): wet cloth albedo × 0.55, wet skin/hair
× 0.75, roughness +0.10 wet / +0.05 dirty, metallic unchanged.

### 5.3 FaceAnim (`scripts/face_anim.gd`, class `FaceAnim`)

Owns `neck`, `head`, `jaw`, `eye_L`, `eye_R` only (rig-spec §6).
Cheap in-match set: head look-at + blink + 4 mouth shapes + 3
expressions. Full FACS only on hero/menu characters.

```gdscript
func setup(character: Node) -> void
    # Bind neck/head/jaw/eye bones by rig-spec names; skip missing.

func set_aim_target(pos: Vector3) -> void
    # Eyes lead the head by ~0.2 s toward the target (enemy, sound,
    # teammate). Cleared with Vector3.ZERO (look forward).

func look_at(pos: Vector3) -> void
    # Immediate head turn toward pos (same target as set_aim_target;
    # kept as a separate call for dialogue / cutscene use).

func set_expression(name: String, weight: float) -> void
    # name in ["neutral","smile","worry","hurt","focused","surprised"];
    # weight 0..1. Staggered, never all at once (research §6.1).

func blink() -> void
    # One blink (eyelid bones / blend shape). Auto-blink every
    # 2–6 s is FaceAnim's own timer; blink() is the manual trigger
    # (e.g. double-blink on surprise).

func speak(viseme: String) -> void
    # viseme in ["A","E","I","O","U","M","closed"]; drives jaw +
    # mouth shape for callouts ("Enemy spotted!", "Reloading!").
    # No lip-sync from live mic audio (consent-gated, Phase 3).

func set_squint(amount: float) -> void   # 0..1, aiming into the sun
```

## 6. Clip-driven poses (INT1 hook — how clips land later)

1. INT1's clip source is a Node with
   `get_weapon_pose(family: String, action: String, t: float) -> Dictionary`
   returning §4 channels, or `{}` when no clip covers that
   (family, action).
2. The player (or world) registers it once:
   `controller.set_clip_pose_provider(clip_node)`.
3. `AnimationController` asks the provider first for every
   fire / reload / switch / melee / throw pose; an empty return
   falls back to `WeaponAnims` procedural poses. A clip that
   covers only some families/actions mixes freely with procedural
   for the rest — no all-or-nothing switch.
4. Clips must be **originally authored** (Blender, this rig,
   rig-spec bone names) or from the licensed sources in
   `research-reference/weapons-animation.md` §8 (Mixamo / UAL
   CC0 / Cosindra / Limes730). **Never import another game's
   ripped animations or models.**

## 7. Wiring status (2026-12-02, AN1b handoff)

| Call | Status |
|---|---|
| `player.gd` → `AnimationController` (fire / reload / switch / throw / melee / update) | **WIRED** — real call sites in `player.gd` (see §2). Proven by `tests/animation_test.gd` + main90/world600 headless runs. |
| `AnimationController` → `RigAnimator.*` | **PENDING (AN3b)** — guarded dispatch; no `rig_animator.gd` on disk. Calls are no-ops until `bind_rig_animator()` is given a node. |
| `AnimationController` → `WetDirt.set_wetness/set_dirt` | **PENDING (AN3b)** — guarded; `player.gd` already computes `swimming` / `_on_sand()` state the controller can forward once bound. |
| `AnimationController` → `FaceAnim.set_aim_target` | **PENDING (AN3b)** — guarded; no face module on disk. |
| `AnimationController` → clip provider | **PENDING (INT1)** — hook exists (`set_clip_pose_provider`); no provider registered. Procedural poses are the only source today. |
| Melee input binding (key / touch button → `player.melee_attack()`) | **PENDING (A2 input / touch)** — `player.melee_attack()` is public and tested; no input action exists in `project.godot` yet. |
| `bot.gd` animation | **NOT WIRED** — bots keep their own (primitive) animation; wiring bots to the same controller is follow-up work (bot.gd is outside AN1b's file list). |

## 8. Verification

- `~/godot/godot --headless --path ~/workspace/battle-royale --import`
- `... res://scenes/main.tscn --quit-after 90` (main90)
- `... res://scenes/world.tscn --quit-after 600` (world600)
- `... -s res://tests/animation_test.gd` — per-family PASS/FAIL
  (fire / reload / switch / throw / melee for all 9 families).
- Screenshots: `screenshots/anim_*_1280x720.png` (xvfb, opengl3
  — headless renders black, same as `tests/blood_screenshot.gd`).
