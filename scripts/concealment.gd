extends Node
class_name Concealment
## Hide + stealth + peek-and-shoot + SIT — P5 (Wave 3, 2026-12-02).
##
## Original system. Posture + cover decide how far away a bot can
## spot the player, whether the player reads as hidden on the HUD /
## minimap, and whether they can lean out of cover to shoot.
##
## DETECTION MODEL (measured numbers, see tests/test_p5_systems.gd):
## bot base sight range is 55 m (bot.gd _nearest_player:
## `best_dist = 55.0`). Concealment multiplies it:
##   standing in the open      x1.00  -> 55.0 m
##   crouching in the open     x0.70  -> 38.5 m
##   prone in the open         x0.50  -> 27.5 m
##   crouching in bush/grass   x0.45  -> 24.75 m
##   prone in bush/grass       x0.30  -> 16.5 m
##   sitting in bush/grass     x0.40  -> 22.0 m (still, low profile)
##   sitting in the open       x0.80  -> 44.0 m
##   peeking (leaned out)      x0.85 of the covered value while
##   leaning, i.e. a prone-in-bush peek is 16.5 / 0.85 -> ~19.4 m
##   while the lean lasts; firing while peeking flashes the
##   player to x1.00 for PEEK_SHOT_REVEAL seconds.
## Visibility states: "visible" / "partial" / "hidden" — "hidden"
## means inside the reduced range the bot cannot acquire at all.
##
## RIG — HONEST GAP: RigAnimator (AN3b) ships pose_climb(),
## pose_swim(), pose_drive(), pose_parachute() and pose_throw(),
## but NO pose_sit() and NO pose_peek(). P5 therefore drives the
## sit/peek poses through set_locomotion() (crouch flag + hips
## drop, which exists) and calls pose_sit()/pose_peek() only when
## the rig actually has them (has_method guard), so the state
## machine works today and the dedicated poses light up the
## moment AN3b adds them. See docs/p5-interface.md §2 for the
## exact pose_sit / pose_peek signatures to add.
##
## BOT HOOK (NOT done here — bot.gd is READ-ONLY for P5):
## bot.gd _nearest_player() must call
## Concealment.detection_range(55.0, posture, in_cover, peeking,
## just_fired) instead of the hardcoded 55.0, and read
## Concealment.visibility_state(...) for its HUD. Exact lines in
## docs/p5-interface.md §2. Until then bots still use 55 m and
## this system is API-READY for detection.

const BASE_SIGHT_RANGE := 55.0   # bot.gd _nearest_player best_dist
const CROUCH_MULT := 0.70
const PRONE_MULT := 0.50
const SIT_OPEN_MULT := 0.80
const SIT_COVER_MULT := 0.40
const COVER_CROUCH_MULT := 0.45
const COVER_PRONE_MULT := 0.30
const PEEK_MULT := 0.85          # leaning out costs stealth
const PEEK_SHOT_REVEAL := 2.0    # seconds fully visible after firing while peeking
const SIT_CAPSULE_HEIGHT := 1.1  # same as crouch capsule (player.gd)
const PEEK_LEAN_ANGLE := 0.35    # radians of rig lean while peeking
const PEEK_DURATION := 1.6       # seconds a peek lasts before auto lean-back

# Posture names used by detection_range / visibility_state.
const POSTURE_STAND := "stand"
const POSTURE_CROUCH := "crouch"
const POSTURE_PRONE := "prone"
const POSTURE_SIT := "sit"

var posture: String = POSTURE_STAND
var in_cover: bool = false       # inside bush / tall grass / behind rock
var cover_kind: String = ""      # "bush" | "grass" | "rock" | ""
var peeking: bool = false
var peek_side: float = 1.0       # +1 lean right, -1 lean left
var peek_timer: float = 0.0
var reveal_timer: float = 0.0    # >0 while flashed visible after a peek shot
var sitting: bool = false


## Effective bot detection range (metres) for a posture/cover
## combination. Pure function — the numbers in the header.
static func detection_range(base_range: float, p_posture: String, p_in_cover: bool, p_peeking: bool = false, just_fired: bool = false) -> float:
	if just_fired:
		return base_range
	var mult: float = 1.0
	match p_posture:
		POSTURE_CROUCH:
			mult = COVER_CROUCH_MULT if p_in_cover else CROUCH_MULT
		POSTURE_PRONE:
			mult = COVER_PRONE_MULT if p_in_cover else PRONE_MULT
		POSTURE_SIT:
			mult = SIT_COVER_MULT if p_in_cover else SIT_OPEN_MULT
		_:
			mult = 0.85 if p_in_cover else 1.0
	if p_peeking:
		mult = minf(mult / PEEK_MULT, 1.0)
	return base_range * mult


## Visibility state for HUD / minimap: "hidden" (bot cannot
## acquire inside the reduced range at this distance),
## "partial" (harder to spot) or "visible".
static func visibility_state(dist_to_enemy: float, p_posture: String, p_in_cover: bool, p_peeking: bool = false, just_fired: bool = false) -> String:
	var rng: float = detection_range(BASE_SIGHT_RANGE, p_posture, p_in_cover, p_peeking, just_fired)
	if dist_to_enemy > rng:
		return "hidden"
	if p_in_cover and (p_posture == POSTURE_PRONE or p_posture == POSTURE_CROUCH or p_posture == POSTURE_SIT):
		return "hidden"
	if p_posture == POSTURE_PRONE or p_posture == POSTURE_CROUCH:
		return "partial"
	return "visible"


## Enter / leave cover. Called by the integration hook when the
## player steps into a bush / grass patch / behind a rock
## (map.gd bushes are in group "bush" via PropInstancing; the
## hook does a radius check — see docs/p5-interface.md §2).
func set_cover(p_in_cover: bool, kind: String = "") -> void:
	in_cover = p_in_cover
	cover_kind = kind if p_in_cover else ""


func set_posture(p_posture: String) -> void:
	posture = p_posture
	sitting = p_posture == POSTURE_SIT


## SIT — the movement-set gap P5 owns. Sit down (still, low
## profile, can look / aim but cannot move until standing).
## Returns false when sitting is impossible (swimming, in a
## vehicle, parachuting — the caller checks those).
func sit_down() -> bool:
	if sitting:
		return true
	sitting = true
	posture = POSTURE_SIT
	return true


func stand_up() -> void:
	sitting = false
	if posture == POSTURE_SIT:
		posture = POSTURE_STAND


## Peek-and-shoot: lean out of cover to one side for up to
## PEEK_DURATION seconds, fire, lean back. Returns false when
## there is no cover to peek from.
func start_peek(side: float) -> bool:
	if not in_cover:
		return false
	peeking = true
	peek_side = 1.0 if side >= 0.0 else -1.0
	peek_timer = PEEK_DURATION
	return true


## Firing while peeking: the muzzle flash / sound gives the
## position away for PEEK_SHOT_REVEAL seconds.
func on_peek_shot() -> void:
	if peeking:
		reveal_timer = PEEK_SHOT_REVEAL


func update(delta: float) -> void:
	if peek_timer > 0.0:
		peek_timer -= delta
		if peek_timer <= 0.0:
			peeking = false
	if reveal_timer > 0.0:
		reveal_timer -= delta


## Current effective range for this instance's state.
func current_detection_range() -> float:
	return detection_range(BASE_SIGHT_RANGE, posture, in_cover, peeking, reveal_timer > 0.0)


func current_visibility(dist_to_enemy: float) -> String:
	return visibility_state(dist_to_enemy, posture, in_cover, peeking, reveal_timer > 0.0)


## Drive the rig. Crouch flag carries sit + crouch + prone today
## (hips drop exists in RigAnimator); pose_sit / pose_peek are
## called only when the rig has them (AN3b to add — see header).
## Returns a Dictionary of what was applied, for tests / HUD.
func apply_pose(rig: Node) -> Dictionary:
	var applied: Dictionary = {"crouch_flag": false, "pose_sit": false, "pose_peek": false}
	if rig == null:
		return applied
	var crouching: bool = posture == POSTURE_CROUCH or posture == POSTURE_PRONE or sitting
	applied["crouch_flag"] = crouching
	if rig.has_method("set_locomotion"):
		rig.call("set_locomotion", 0.0, false, crouching, posture == POSTURE_PRONE, false, false, 0.0, false, false, false)
	if sitting and rig.has_method("pose_sit"):
		rig.call("pose_sit")
		applied["pose_sit"] = true
	if peeking and rig.has_method("pose_peek"):
		rig.call("pose_peek", peek_side, PEEK_LEAN_ANGLE)
		applied["pose_peek"] = true
	return applied


func get_state() -> Dictionary:
	return {
		"posture": posture,
		"sitting": sitting,
		"in_cover": in_cover,
		"cover_kind": cover_kind,
		"peeking": peeking,
		"peek_side": peek_side,
		"reveal_timer": reveal_timer,
		"detection_range": current_detection_range(),
	}
