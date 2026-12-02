# P5 Interface — Wave 3 Physics + Movement Set (2026-12-02)

Owner: Physics Specialist P5. Files owned (NEW, do not edit others):
`scripts/climb_system.gd`, `scripts/concealment.gd`,
`scripts/cave_system.gd`, `scripts/sand_notes.gd`, `scripts/mines.gd`,
`scripts/vehicle_hide.gd`. Tests: `tests/test_p5_systems.gd` +
`tests/test_p5_systems.tscn` (scene-based, 19/19 PASS, exit 0).

Status of every P5 system: **BUILT + STANDALONE-TESTED, API-READY**.
None is wired into the live game yet — every hook below is a
documented call site for the file owner + integration pass.
Nothing here claims "WIRED+WORKING". No live phone test ran.

## §1 Climb — `ClimbSystem` (scripts/climb_system.gd)

- `ClimbSystem.grip_points_for_rock(center, radius, face_dir, count=12) -> Array[Vector3]`
  Deterministic grips, 1.4 m apart, first at 1.2 m, on the face
  toward the player. Pure function.
- `ClimbSystem.can_start(stamina, on_floor, dist_to_grip) -> bool`
  Needs stamina >= 15, on floor, grip within 2.2 m.
- `try_start_climb(player_pos, rock_center, rock_radius, stamina, on_floor) -> bool`
- `update_climb(delta, moving_up, climb_top_y, player_y) -> String`
  "climbing" | "topped_out" | "fell" | "idle". Drains 12 stamina/s
  at 1.6 m/s; stamina 0 -> "fell".
- `stop_climb()`, `current_grip() -> Vector3`, `apply_pose(rig) -> bool`
  (calls `RigAnimator.pose_climb(phase)` — EXISTS — plus
  `set_locomotion(..., climbing=true)`), `get_state() -> Dictionary`.

### player.gd hook (owner: whoever owns player.gd — P5 may not edit it)
In `player.gd _physics_process`, near the crouch/prone block
(~line 785, where `_prone` toggles on the "crouch" action):
```gdscript
# P5 hook — add once, next to the prone toggle:
var _climb_sys: ClimbSystem = null  # create in _ready(): ClimbSystem.new(); add_child(_climb_sys)
# When the player presses "jump" while against a rock face (raycast
# forward hits a boulder/mountain within 2.2 m) and not swimming:
#   if _climb_sys.try_start_climb(global_position, rock_center, rock_radius, stamina, is_on_floor()):
#       pass  # climbing state owned by _climb_sys
# Every physics frame while _climb_sys.climbing:
#   var climb_state: String = _climb_sys.update_climb(delta, Input.is_action_pressed("move_forward"), rock_top_y, global_position.y)
#   stamina = _climb_sys.stamina
#   global_position.y += 1.6 * delta   # while state == "climbing" and moving forward
#   _climb_sys.apply_pose(_rig_animator)  # pose_climb + climbing locomotion flag
#   if climb_state == "fell": velocity.y = 0  # normal fall/gravity resumes; fall damage applies as usual
#   if climb_state == "topped_out": _climb_sys.stop_climb()
```
No new input action: reuse "jump" against a rock face (document
it in the HUD help) or add a dedicated "climb" action in
project.godot (coordinator decision — project.godot is out of
P5 scope). Rock data comes from map.gd: mountains at
`MOUNTAIN_SPOTS (-140,0,-130)` / `(130,0,-130)`, radius 38;
boulders via `_add_boulder` (radius >= 1.0 m = climbable).

## §2 Concealment / stealth / peek / SIT — `Concealment` (scripts/concealment.gd)

- `Concealment.detection_range(base, posture, in_cover, peeking=false, just_fired=false) -> float`
  Base is 55.0 (bot.gd `_nearest_player` `best_dist`). Multipliers:
  stand 1.00, crouch 0.70, prone 0.50, sit-open 0.80,
  crouch+bush 0.45, prone+bush 0.30, sit+bush 0.40, peeking
  divides by 0.85, just_fired -> 1.00.
- `Concealment.visibility_state(dist, posture, in_cover, peeking, just_fired) -> String`
  "hidden" | "partial" | "visible" (HUD / minimap).
- Instance: `set_cover(in_cover, kind)`, `set_posture(p)`,
  `sit_down() -> bool`, `stand_up()`, `start_peek(side) -> bool`,
  `on_peek_shot()`, `update(delta)`,
  `current_detection_range()`, `current_visibility(dist)`,
  `apply_pose(rig) -> Dictionary`, `get_state()`.

### bot.gd hook (owner: bot.gd — P5 may not edit it)
In `bot.gd _nearest_player()` (~line 580, `best_dist = 55.0`):
```gdscript
# P5 hook — replace the hardcoded range with the target's concealment:
#   var best_dist: float = 55.0
#   for node in get_tree().get_nodes_in_group("player"):
#       ...
#       var rng: float = 55.0
#       if node.has_method("concealment_range"):  # player.gd exposes its Concealment state
#           rng = float(node.call("concealment_range"))
#       if d < rng and d < best_dist: ...
```
player.gd side (one-liner for the player.gd owner):
```gdscript
# func concealment_range() -> float: return _conceal.current_detection_range()
# _conceal is a Concealment child; set_cover() is fed by a radius
# check against group "bush" / grass patches each physics frame.
```
Cover source: map.gd bushes (80, 24 large with colliders) and
grass tufts (240) — the hook does a distance check to the
nearest bush/grass node; no map.gd change needed for v1.

### Rig gap — pose_sit / pose_peek do NOT exist yet (AN3b)
`RigAnimator` ships `pose_climb/pose_swim/pose_drive/
pose_parachute/pose_throw` but no `pose_sit()` / `pose_peek()`.
`Concealment.apply_pose()` therefore drives sit/peek through
`set_locomotion(..., crouching=true, ...)` today (hips drop is
real) and calls the dedicated poses only when `has_method`
says they exist. Signatures for AN3b to add to rig_animator.gd:
```gdscript
func pose_sit() -> void:  # hips drop 0.28 m (crouch depth), knees bent 0.9 rad, arms rest on knees
func pose_peek(side: float, lean: float) -> void:  # spine lean `lean` rad to `side`, gun raised to aim
```
SIT capsule: 1.1 m, same as crouch (`player.gd` capsule heights:
stand 1.8 / crouch 1.1 / prone 0.7). The player.gd owner adds
`_sitting` to the capsule-height line (~line 870) and a sit
toggle (suggested: hold nothing — sit is a latched toggle on a
new "sit" key or long-press crouch; coordinator decision).

## §3 Caves — `CaveSystem` (scripts/cave_system.gd)

- `CaveSystem.cave_spots() -> Array` — 4 caves:
  `cave_nw` mouth (-140,2,-96), interior (-140,2,-108), r 6, tier 2;
  `cave_ne` mouth (130,2,-96), interior (130,2,-108), r 6, tier 2;
  `cave_sat_w` mouth (-105,1.5,-137), interior (-105,1.5,-146), r 4.5, tier 1;
  `cave_sat_e` mouth (102,1.5,-140), interior (102,1.5,-149), r 4.5, tier 1.
  Mouths face outward from their mountain (map.gd MOUNTAIN_SPOTS).
- `CaveSystem.nearest_mouth(pos) -> String` (within 2.5 m),
  `CaveSystem.cave_containing(pos) -> String`,
  `CaveSystem.loot_for_cave(id) -> Array` (tier 1: health 25 +
  rifle ammo 30; tier 2 adds weapon_shotgun, armour 50, grenade),
  `CaveSystem.loot_positions(id) -> Array[Vector3]`.
- `update_player(pos) -> String` ("entered:<id>" / "exited:<id>" / ""),
  `is_inside()`, `register_loot_into_atlas(atlas) -> Array`
  (registers kind `"cave_loot"` — a kind LootAtlas already
  defines — 14 records total; duck-typed atlas, no parse-time
  dependency on loot_atlas.gd).

### INT2 / map.gd hook
INT2 builds the cave meshes (hollow rock shell + dark interior
+ entrance) at the four spots above and spawns real pickups
(`pickup.gd setup(type, amount)`) at `loot_positions(id)`.
`register_loot_into_atlas()` is called once at world build so
the atlas and the spawned pickups agree. map.gd's own header
already notes heightfields cannot do caves — this is a mesh
insert, not a terrain carve.

## §4 Sand writing + paper notes — `SandNotes` (scripts/sand_notes.gd)

- `write_sand_text(text, pos, author_id=0) -> Dictionary`
  (sanitised to 120 chars max; empty text -> {}; max 20 live
  writings, oldest freed first; lifetime 180 s).
- `update(delta) -> Array` (expired ids), `spawn_sand_decal(parent, rec) -> Node3D`
  (flat Label3D lying on the sand, like P1's footprints).
- `create_note(text, author_id=0, author_name="") -> Dictionary`,
  `spawn_note(parent, pos, rec) -> Node3D` (group `"sand_note"`,
  text in metadata `note_text`), `SandNotes.read_note(node) -> String`,
  `nearest_note(pos) -> Node` (within 2.6 m, the pickup radius).

### player.gd hook (owner: player.gd)
In `_try_interact()` (~line 1190, after the pickup loop):
```gdscript
# P5 hook:
#   var note: Node = _sand_notes.nearest_note(global_position)
#   if note != null:
#       world.show_note_text(SandNotes.read_note(note))  # HUD prompt; world.gd owns the display
#       return
# Write action (new key or hold-E menu — coordinator decision):
#   _sand_notes.write_sand_text(player_typed_text, global_position + forward * 1.2, multiplayer.get_unique_id())
#   _sand_notes.spawn_sand_decal(world, rec)
```
LAN replication of the records is the integration step's job
(same RPC pattern as pickups); this file owns data + nodes only.

## §5 Mines — `Mines` (scripts/mines.gd)

- `plant_mine(pos, owner_id, team_id=0) -> Dictionary`
  (max 5 live mines per player; {} when capped).
- `update(delta)` (arms after 1.5 s).
- `Mines.visible_to(mine, viewer_id, viewer_team, viewer_pos) -> bool`
  (planter + same team always; enemies only within 4.0 m).
- `Mines.check_trigger(mine, targets) -> Dictionary`
  (targets: `{"pos","team_id","owner_id","alive"}`; enemy/bot/
  vehicle inside 2.5 m triggers; own team + planter never do).
- `detonate(host, mine_id) -> Dictionary` — calls
  `ExplosionForce.apply_blast(host, pos, 6.0, 16.0, 80.0, owner_id)`
  + `ExplosionForce.spawn_debris(...)`; second detonate of the
  same mine returns 0 hits (no double damage). Never also calls
  `world.explode_grenade`.
- `spawn_mine_node(parent, rec) -> Node3D` (group `"mine"`),
  `live_mine_count()`, `get_state()`.

### player.gd / world.gd hook
player.gd owner: add a `mine_count` inventory slot (same pattern
as `grenade_count`) and a plant action that calls
`plant_mine(global_position, multiplayer.get_unique_id(), team_id)`
+ `spawn_mine_node(world, rec)`; world.gd / HUD owner draws the
team marker for visible mines (via `Mines.visible_to`).

## §6 Vehicle hiding — `VehicleHide` (scripts/vehicle_hide.gd)

- `VehicleHide.can_conceal(vehicle) -> bool`
  (parked: `driver == null` AND `speed <= 0.5` AND not destroyed;
  accepts a real vehicle node or a Dictionary in tests).
- `conceal(vehicle: Node3D) -> Dictionary` (spawns 6 grass/bush
  tufts as children of the vehicle, group `"vehicle_cover"`,
  vehicle joins group `"concealed_vehicle"`).
- `reveal(vehicle) -> bool`, `update(vehicle)` (driver enters
  or speed rises -> auto-reveal), `is_concealed_vehicle(v)`,
  `VehicleHide.is_visible_on_minimap(is_concealed, viewer_is_enemy) -> bool`
  (concealed: own team only; unconcealed: everyone).

### minimap.gd + vehicle.gd hooks — HONEST NOTE
`minimap.gd` today draws **no vehicle dots at all** (player dots
only, `_draw()` player loop). There is nothing to hide from yet.
When vehicle dots are ever added, the minimap owner adds:
```gdscript
# P5 hook in minimap.gd, inside the vehicle-dot loop:
#   if not VehicleHide.is_visible_on_minimap(vehicle.is_in_group("concealed_vehicle"), viewer_is_enemy):
#       continue  # skip this dot
```
vehicle.gd side: "parked / engine off" is `driver == null` and
`speed ~ 0` (vehicle.gd `driver` var, `speed` var,
`_stop_loops()` stops the engine loop). The integration step
calls `VehicleHide.conceal(vehicle)` after the driver exits
(`exit_vehicle`), and `VehicleHide.update(vehicle)` per frame
(or on `enter`) so driving away breaks concealment.

## Movement-set status (verified 2026-12-02, evidence in tests/test_p5_systems.gd)

| Movement | Status | Evidence |
|---|---|---|
| Walk | WORKING | player.gd base_speed 6.0, A2 touch_move path; P1 test (a) movement drove >2 m |
| Run / sprint | WORKING | player.gd sprint 9.5 m/s, stamina drain 22/s; P1-tested path |
| Jump | WORKING | player.gd jump_velocity 5.5, buffer 0.15 s + coyote 0.12 s; source check in P5 test |
| Crouch | WORKING | player.gd "crouch" action, capsule 1.1 m; source check in P5 test |
| Prone / lie flat | WORKING | player.gd `_prone = not _prone` (2nd C press while crouched), capsule 0.7 m, crawl 1.8 m/s, camera 1.15 m; P1 built it, P5 test asserts the toggle exists in source |
| Sit | HOOK-READY | NEW in P5: Concealment.sit_down/stand_up + sit detection ranges (44.0 m open / 22.0 m in bush) tested; capsule height 1.1 m specified; player.gd toggle + rig pose_sit() NOT wired (AN3b pose missing — see §2) |
| Hide behind rocks / cover | HOOK-READY | NEW in P5: concealment state machine + ranges tested; bot.gd detection hook documented (§2) but not applied (bot.gd read-only) |
| Peek-and-shoot | HOOK-READY | NEW in P5: start_peek/on_peek_shot/update tested (peek 25.88 m, shot reveals 55.0 m, auto lean-back 1.6 s); rig pose_peek() NOT in RigAnimator yet (§2) |
| Stealth in bushes / grass | HOOK-READY | NEW in P5: cover state + visibility "hidden"/"partial"/"visible" tested; bot hook pending (§2) |
| Climb | HOOK-READY | NEW in P5: grips/stamina/fall/rig pose_climb tested (19/19); player.gd latch hook pending (§1) |
| Swim | WORKING | player.gd is_in_river() buoyancy + swim bob; source check in P5 test |
| Drive + ride as passenger | WORKING | vehicle.gd enter/exit, driver + 3 passengers, get_drive_input; Phase 1/2 verified |
| Slide | WORKING (P1) | player.gd sprint + crouch slide, 0.7 s, dust — not re-tested by P5 |

## What P5 did NOT do (out of scope / other owners)

- No edits to player.gd, bot.gd, vehicle.gd, world.gd, map.gd,
  minimap.gd, rig_animator.gd, loot_atlas.gd, explosion_force.gd.
- Bury/dig is NOT P5's (separate specialist owns it; P5 test
  does not cover it). No children anywhere (standing rule).
- No asset ripping / copying: all visuals are Godot primitives
  or this project's own systems; the "Meta license" claim is
  unverified and was not used as authorisation for anything.

## Verification log (2026-12-02, Godot 4.7.2 headless)

- `res://tests/test_p5_systems.tscn --quit-after 600`: **19/19 PASS, exit 0**.
  Scene-based on purpose: `-s` SceneTree mode does not load
  autoloads, so destruction.gd's `Sfx` reference fails to compile
  there and ExplosionForce aborts at its Destruction hook — a
  harness artefact, not a game bug (same class as audit-wiring.md's
  autoload note). In scene mode autoloads load and the full blast
  path runs (mine blast: near dummy hp 28.0, far dummy hp 60.0).
- `--import`: exit 0, no P5 script errors.
- `main.tscn --quit-after 90`: exit 0, **0 script errors**.
- `world.tscn --quit-after 600`: exit 0, but **4 script errors,
  NOT P5's**: `ballistics.gd:348/437` "Class PlaneDamage hides a
  global script class" (concurrent specialist's new
  `plane_damage.gd` colliding with ballistics.gd), cascading to
  `vehicle.gd` / `world.gd` "Failed to compile depended scripts"
  (world.gd failed to load in that run). Zero mentions of any P5
  file. Fix belongs to the plane-damage/ballistics owner, not P5.
- `--check-only` per P5 file: clean except the same autoload
  artefact for mines.gd/test (Sfx via Destruction) — resolves in
  the full project import.
