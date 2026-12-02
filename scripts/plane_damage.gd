extends RefCounted
class_name PlaneDamageSystem
## Damageable starting plane — Desert Storm (Physics Specialist P4,
## Wave 2: Air, 2026-12-02).
##
## NOTE 2026-12-02 (rename): this class was first created as global
## `PlaneDamage`, which collided with INT3b's inner class
## `Ballistics.PlaneDamage` (scripts/ballistics.gd:348, referenced
## by scripts/int3b_showcase.gd:277) and broke the world build
## ("Class 'PlaneDamage' hides a global script class"). Renamed to
## `PlaneDamageSystem`; ballistics.gd / int3b_showcase.gd untouched.
## Lesson recorded: grep the project for a name FIRST (inner
## classes included: grep "class <Name>") before declaring a new
## global class_name.
##
## Pure state machine + crash maths (no scene, no tree): one
## instance owned by world.gd, attached to the plane it builds in
## `_build_plane()` (world.gd:221). The plane takes damage (HP 300),
## smokes and burns in escalating stages, and can crash — WITHOUT
## breaking the drop flow:
##
##   DROP-FLOW GUARD (the whole point of this file):
##   * Damage always applies; the CRASH is what is guarded.
##   * While the drop window is open (world.gd:469-474, the plane
##     flies for 14.0 s) and players are still aboard, a destroyed
##     plane does NOT drop out of the sky under them: on_destroyed()
##     returns auto_eject = true and the owner MUST force-deploy
##     every aboard player's parachute first
##     (world.gd:519 `_force_all_parachutes()`), THEN begin the
##     crash. A player auto-ejected this way lands by parachute,
##     exactly as if they had jumped.
##   * After the drop window (timer > 14.0 s) nobody is aboard
##     any more, so the crash proceeds immediately (auto_eject
##     false — there is nobody to eject; if a straggler IS still
##     aboard, auto_eject is still true, defence in depth).
##   * The plane NEVER becomes unflyable while players need it:
##     damage stages only change smoke/fire visuals and the crash
##     is the only terminal state, and it is gated as above.
##
## STAGES (HP 300):
##   INTACT  hp 201..300 — no smoke, no fire, full speed
##   SMOKING hp 101..200 — grey smoke trail (12 particles/s)
##   BURNING hp 1..100   — heavy smoke (30/s) + visible fire
##   CRASHED hp 0        — crash dive (see begin_crash/crash_step)
##
## BALANCE: HP 300 = 4 rocket hits (80) / 12 rifle hits (25) /
## 20 SMG hits (16). A single player on the ground cannot
## realistically kill the plane mid-drop (it is at 120 m, moving
## 35 m/s, and only in rifle range when near-overhead) — the
## plane is a target of opportunity, not a free kill.
##
## CRASH: begin_crash() starts a powered dive from the plane's
## current position; crash_step(delta) advances it (pitching
## down, accelerating under gravity) and returns landed=true at
## ground contact. The owner then plays the explosion through
## ExplosionForce.apply_blast + ExplosionFx.spawn_explosion and
## registers the wreck as a plane_crash loot site (see
## crash_loot_table() + docs/air-bury-interface.md §3).
##
## WIRING (honest): STANDALONE-TESTED (tests/test_air_bury.gd),
## NOT called by the game yet — world.gd (owner) wires it; see
## docs/air-bury-interface.md §3 for the exact call sites
## (world.gd:221 _build_plane, :469-474 _process flight,
## :519 _force_all_parachutes). Until then the plane is
## indestructible in a match.

## Plane hull hit points.
const MAX_HP := 300.0
## HP at/below which the plane starts smoking.
const SMOKE_STAGE_HP := 200.0
## HP at/below which the plane starts burning.
const FIRE_STAGE_HP := 100.0
## Drop window length (s) — MUST match world.gd:472 (14.0).
const DROP_WINDOW := 14.0
## Crash-dive gravity (m/s^2) and initial forward speed (m/s,
## matches world.gd:471, 35.0 m/s cruise).
const CRASH_GRAVITY := 14.0
const CRASH_FORWARD_SPEED := 35.0
## Crash explosion (owner applies it on landing).
const CRASH_BLAST_RADIUS := 12.0
const CRASH_BLAST_FORCE := 22.0
const CRASH_BLAST_DAMAGE := 100.0
## Smoke particles per second per stage (owner spawns them).
const SMOKE_RATE_SMOKING := 12.0
const SMOKE_RATE_BURNING := 30.0

const STAGE_INTACT := 0
const STAGE_SMOKING := 1
const STAGE_BURNING := 2
const STAGE_CRASHED := 3

var hp: float = MAX_HP
var crashed: bool = false

var _crash_active: bool = false
var _crash_pos: Vector3 = Vector3.ZERO
var _crash_vel: Vector3 = Vector3.ZERO
var _crash_time: float = 0.0


## Damage the plane. Same 3-arg shape as the other take_damage
## paths (amount, attacker_id, hit_pos). Returns a result
## Dictionary: {hp, stage, stage_name, destroyed}.
## NOTE: this only records the destruction — it does NOT start
## the crash. The owner must call on_destroyed() + begin_crash()
## (see below) so the drop-flow guard is honoured.
func take_damage(amount: float, attacker_id: int = 0, hit_pos: Vector3 = Vector3.ZERO) -> Dictionary:
	if crashed:
		return {"hp": 0.0, "stage": STAGE_CRASHED, "stage_name": stage_name(), "destroyed": true}
	hp = maxf(0.0, hp - amount)
	if hp <= 0.0:
		crashed = true
	return {
		"hp": hp,
		"stage": stage(),
		"stage_name": stage_name(),
		"destroyed": crashed,
	}


func stage() -> int:
	if crashed or hp <= 0.0:
		return STAGE_CRASHED
	if hp <= FIRE_STAGE_HP:
		return STAGE_BURNING
	if hp <= SMOKE_STAGE_HP:
		return STAGE_SMOKING
	return STAGE_INTACT


func stage_name() -> String:
	match stage():
		STAGE_SMOKING:
			return "smoking"
		STAGE_BURNING:
			return "burning"
		STAGE_CRASHED:
			return "crashed"
		_:
			return "intact"


## Smoke particles per second the owner should spawn at the
## plane's tail (0 / 12 / 30). 0 once crashed (fireball instead).
func smoke_rate() -> float:
	match stage():
		STAGE_SMOKING:
			return SMOKE_RATE_SMOKING
		STAGE_BURNING:
			return SMOKE_RATE_BURNING
		_:
			return 0.0


## True when the burning stage should show visible flames.
func fire_visible() -> bool:
	return stage() == STAGE_BURNING


func is_destroyed() -> bool:
	return crashed


## THE DROP-FLOW GUARD. Call when hp reaches 0. `players_aboard`
## is how many players still have in_plane == true;
## `drop_window_open` is `_plane_timer <= 14.0` (world.gd:472).
## Returns {crash: bool, auto_eject: bool, reason: String}.
## crash is ALWAYS true once destroyed — the guard is not about
## whether the plane crashes, it is about WHEN and what happens
## to the players first:
##   * players aboard  -> auto_eject true: the owner MUST call
##     _force_all_parachutes() (world.gd:519) BEFORE begin_crash()
##     so nobody rides the wreck down. Safe either way: inside
##     the window they were about to jump anyway; outside it a
##     straggler still gets a parachute, not a death.
##   * nobody aboard  -> auto_eject false: begin_crash() at once.
func on_destroyed(players_aboard: int, drop_window_open: bool) -> Dictionary:
	if not crashed:
		return {"crash": false, "auto_eject": false, "reason": "plane_not_destroyed"}
	if players_aboard > 0:
		if drop_window_open:
			return {"crash": true, "auto_eject": true, "reason": "destroyed_during_drop_window_players_ejected"}
		return {"crash": true, "auto_eject": true, "reason": "destroyed_after_drop_window_stragglers_ejected"}
	return {"crash": true, "auto_eject": false, "reason": "destroyed_nobody_aboard"}


## Start the crash dive from `start_pos`, flying along `dir`
## (world.gd's _plane_dir). Call only after on_destroyed() and,
## when it says auto_eject, after _force_all_parachutes().
func begin_crash(start_pos: Vector3, dir: Vector3) -> void:
	_crash_active = true
	_crash_time = 0.0
	_crash_pos = start_pos
	var fwd: Vector3 = dir
	fwd.y = 0.0
	if fwd.length() < 0.01:
		fwd = Vector3(0, 0, 1)
	_crash_vel = fwd.normalized() * CRASH_FORWARD_SPEED


## Advance the crash dive one frame. Returns {pos, pitch,
## speed, time, landed}. pitch grows 0 -> ~0.9 rad (nose down);
## the plane accelerates downward at CRASH_GRAVITY while keeping
## its forward speed. landed=true at ground contact (y <= 1.0);
## the owner then applies the crash explosion + loot site.
func crash_step(delta: float) -> Dictionary:
	if not _crash_active:
		return {"pos": _crash_pos, "pitch": 0.0, "speed": 0.0, "time": _crash_time, "landed": false}
	_crash_time += delta
	_crash_vel.y -= CRASH_GRAVITY * delta
	_crash_pos += _crash_vel * delta
	var pitch: float = minf(0.9, _crash_time * 0.5)
	var landed: bool = _crash_pos.y <= 1.0
	if landed:
		_crash_pos.y = 1.0
		_crash_active = false
	return {
		"pos": _crash_pos,
		"pitch": pitch,
		"speed": _crash_vel.length(),
		"time": _crash_time,
		"landed": landed,
	}


func is_crashing() -> bool:
	return _crash_active


func crash_position() -> Vector3:
	return _crash_pos


## Loot the wreck pays out when the owner registers the crash
## site (LootAtlas KIND_PLANE_CRASH). Same [type, amount] shape
## as the balloon loot table; the owner spawns real pickups.
func crash_loot_table() -> Array:
	return [
		["weapon_rifle", 30],
		["weapon_smg", 30],
		["health", 50],
		["armour", 50],
		["grenade", 2],
		["rifle_ammo", 60],
	]


## Reset for a new match.
func reset() -> void:
	hp = MAX_HP
	crashed = false
	_crash_active = false
	_crash_time = 0.0
	_crash_pos = Vector3.ZERO
	_crash_vel = Vector3.ZERO
