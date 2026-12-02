extends Node
class_name ClimbSystem
## Climb rocks / mountains — Physics Specialist P5 (Wave 3, 2026-12-02).
##
## Original system, built on P1's physics core. No copied assets.
## A climb is: grip points on a rock face -> player latches on ->
## climbs at CLIMB_SPEED while stamina drains -> reaches the top
## (or lets go) -> falls if stamina empties mid-climb.
##
## RIG (exists today): RigAnimator.pose_climb(phase) + set_locomotion(
## speed, sprinting, crouching, prone, airborne, swimming, strafe,
## climbing=true, driving, parachuting). P5 calls both from
## apply_pose(); the climb animation is real on the primitive rig
## (arms reach up in turn, fingers curl 0.95 around the grip).
##
## IN-GAME WIRING (NOT done here — player.gd is READ-ONLY for P5):
## see docs/p5-interface.md §1 for the exact player.gd call site
## (near the "crouch" input, in _physics_process) and the hook
## signatures. Until that hook lands this system is BUILT +
## STANDALONE-TESTED, API-READY only.

const CLIMB_SPEED := 1.6          # m/s straight up the rock face
const STAMINA_DRAIN := 12.0       # stamina / second while climbing
const STAMINA_MIN_TO_START := 15.0
const GRIP_REACH := 2.2           # max distance to a grip to latch on
const GRIP_SPACING := 1.4         # vertical metres between grips
const MAX_GRIPS_PER_ROCK := 12
const FALL_STAMINA := 0.0

var climbing: bool = false
var stamina: float = 100.0        # mirrors player.stamina while climbing
var climb_phase: float = 0.0
var current_rock_center: Vector3 = Vector3.ZERO
var current_rock_radius: float = 0.0
var current_grip_index: int = 0
var grips: Array = []             # Array[Vector3], lowest -> highest
var climbed_height: float = 0.0
var fell: bool = false


## Deterministic grip points up one face of a rock: a vertical
## ladder of holds on the side facing `face_dir`, spaced
## GRIP_SPACING apart, starting 1.2 m above the ground. Pure
## function — no scene needed, so the test can assert on it.
static func grip_points_for_rock(center: Vector3, radius: float, face_dir: Vector3, count: int = MAX_GRIPS_PER_ROCK) -> Array:
	var out: Array = []
	var n: int = clampi(count, 1, MAX_GRIPS_PER_ROCK)
	var dir: Vector3 = face_dir
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3(0, 0, 1)
	dir = dir.normalized()
	for i in range(n):
		var h: float = 1.2 + float(i) * GRIP_SPACING
		out.append(center + dir * (radius * 0.92) + Vector3(0, h, 0))
	return out


## Can this player start climbing this rock right now?
## Needs stamina, needs to be on the ground, needs a grip in reach.
static func can_start(stamina_now: float, on_floor: bool, dist_to_grip: float) -> bool:
	return stamina_now >= STAMINA_MIN_TO_START and on_floor and dist_to_grip <= GRIP_REACH


## Try to latch on. Returns true when the climb started.
## `player_pos` is the climber's position, `face_dir` points from
## the rock centre toward the player (the climbed face).
func try_start_climb(player_pos: Vector3, rock_center: Vector3, rock_radius: float, stamina_now: float, on_floor: bool) -> bool:
	var face_dir: Vector3 = player_pos - rock_center
	var nearest: float = _nearest_grip_distance(player_pos, rock_center, rock_radius, face_dir)
	if not can_start(stamina_now, on_floor, nearest):
		return false
	climbing = true
	fell = false
	stamina = stamina_now
	current_rock_center = rock_center
	current_rock_radius = rock_radius
	grips = grip_points_for_rock(rock_center, rock_radius, face_dir)
	current_grip_index = 0
	climbed_height = 0.0
	climb_phase = 0.0
	return true


func _nearest_grip_distance(player_pos: Vector3, rock_center: Vector3, rock_radius: float, face_dir: Vector3) -> float:
	var pts: Array = grip_points_for_rock(rock_center, rock_radius, face_dir, 3)
	var best: float = 1e9
	for p in pts:
		best = minf(best, player_pos.distance_to(p))
	return best


## Advance the climb one frame. `moving_up` is true while the
## player holds forward. Returns "climbing", "topped_out",
## "fell" or "idle". Drains stamina; empty stamina -> fall.
## `climb_top_y` is the height of the rock top (world y).
func update_climb(delta: float, moving_up: bool, climb_top_y: float, player_y: float) -> String:
	if not climbing:
		return "idle"
	if moving_up:
		stamina = maxf(0.0, stamina - STAMINA_DRAIN * delta)
		climb_phase += delta * 1.2
		climbed_height += CLIMB_SPEED * delta
		current_grip_index = clampi(int(climbed_height / GRIP_SPACING), 0, maxi(grips.size() - 1, 0))
	if stamina <= FALL_STAMINA:
		climbing = false
		fell = true
		return "fell"
	if player_y + climbed_height >= climb_top_y:
		climbing = false
		return "topped_out"
	return "climbing"


## Let go voluntarily (jump off / step back). No fall damage from
## the let-go itself — the player's normal fall code handles it.
func stop_climb() -> void:
	climbing = false
	climb_phase = 0.0


## Current grip the hands are on (for the HUD / debug readout).
func current_grip() -> Vector3:
	if grips.is_empty():
		return current_rock_center
	return grips[clampi(current_grip_index, 0, grips.size() - 1)]


## Drive the rig. Guards has_method so a rig without pose_climb
## (or no rig at all) never errors; locomotion climbing flag is
## always set when a rig is present. Returns true if pose_climb ran.
func apply_pose(rig: Node) -> bool:
	if rig == null:
		return false
	if rig.has_method("set_locomotion"):
		rig.call("set_locomotion", 0.0, false, false, false, false, false, 0.0, climbing, false, false)
	if not climbing:
		return false
	if rig.has_method("pose_climb"):
		rig.call("pose_climb", climb_phase)
		return true
	return false


## Readable state for tests / HUD.
func get_state() -> Dictionary:
	return {
		"climbing": climbing,
		"stamina": stamina,
		"climb_phase": climb_phase,
		"grip_index": current_grip_index,
		"grip_count": grips.size(),
		"climbed_height": climbed_height,
		"fell": fell,
	}
