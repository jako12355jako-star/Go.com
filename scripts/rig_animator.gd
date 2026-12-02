extends Node
class_name RigAnimator
## Full-body procedural rig animator — Desert Storm (AN3b, 2026-12-02).
##
## Drives finger / spine / neck / arm / leg / hair bones procedurally
## (no imported animation clips — see docs/rig-spec.md §9). Two rig
## paths, both supported at once:
##   1. GLB path (INT1's Blender rigs, when they land): a Skeleton3D
##      with the exact bone names in docs/rig-spec.md (root, hips,
##      spine_1/2, chest, neck, head, jaw, eye_L/R, shoulder_*, ...,
##      finger_*_L/R_1..3, hair_1..5). Bones are looked up by name
##      and any missing bone is skipped, never an error.
##   2. Primitive path (INTERIM — the characters player.gd / bot.gd /
##      civilian.gd build today from Godot primitives): the "Rig"
##      Node3D with pivots ArmL/ArmR/LegL/LegR, meshes Head/EyeL/EyeR/
##      Hair/Helmet/Gun/Backpack. Finger bones do not exist on the
##      primitive rig, so finger curl is kept as state (queryable via
##      get_finger_curl()) and applied the moment a skeleton lands.
## setup() auto-detects which path is present; both may be present
## (skeleton wins for bones it has, primitives fill the rest).
##
## OWNERSHIP (rig-spec.md §6): RigAnimator is the ONLY writer of
## hips/spine/chest/arms/legs/fingers/hair. FaceAnim owns neck/head/
## jaw/eyes. WetDirt owns materials only. player.gd / bot.gd must
## never rotate these bones directly — they call the API below.
## (player.gd is NOT edited by AN3b; AN1b wires the call sites —
## see docs/rig-spec-addendum.md for the exact call sites.)
##
## HONEST NOTE: hair/cloth here are BONE CHAINS + shader/material
## states, NOT true soft-body cloth or per-strand hair simulation.
## True soft-body (APEX Cloth / TressFX per-strand) is PC/console
## tech and does not run on a mid-range phone in Godot. See
## docs/rig-spec-addendum.md § "Honest soft-body note".

# --- Finger curl targets (radians per segment, from rig-spec §2) ---
const GRIP_CURL_1 := 0.55
const GRIP_CURL_2 := 0.75
const GRIP_CURL_3 := 0.55
const TRIGGER_REST_CURL := 0.10
const TRIGGER_PULL_CURL := 0.55
const TRIGGER_PULL_TIME := 0.08
const RELOAD_OPEN_CURL := 0.05
const RELOAD_SEAT_CURL := 0.90

const FINGERS: Array[String] = ["thumb", "index", "middle", "ring", "pinky"]
const SIDES: Array[String] = ["L", "R"]

# Locomotion pose constants (radians / metres).
const STRIDE_AMP := 0.55
const SPRINT_LEAN := 0.18
const CROUCH_HIPS_DROP := 0.28
const PRONE_HIPS_DROP := 0.55
const AIM_ARM_RAISE := 1.05

var _character: Node3D = null
var _rig: Node3D = null
var _skeleton: Skeleton3D = null
var _bone_idx: Dictionary = {}   # bone name -> skeleton bone index
var _rest_rot: Dictionary = {}   # bone name -> Quaternion (rest pose)
var _rest_pos: Dictionary = {}   # bone name -> Vector3 (rest pose)
var _prim: Dictionary = {}       # rig-spec bone name -> primitive Node3D
var _current: Dictionary = {}    # bone name -> Vector3 euler (current)
var _target: Dictionary = {}     # bone name -> Vector3 euler (target)
var _finger_curl: Dictionary = {}  # "index_R" -> float 0..1
var _trigger_timer: float = 0.0
var _reload_weapon: String = ""
var _reload_duration: float = 1.0
var _reload_elapsed: float = 0.0
var _reloading: bool = false
var _gait_phase: float = 0.0
var _speed: float = 0.0
var _sprinting: bool = false
var _crouching: bool = false
var _prone: bool = false
var _airborne: bool = false
var _swimming: bool = false
var _climbing: bool = false
var _driving: bool = false
var _parachuting: bool = false
var _strafe: float = 0.0
var _aiming: bool = false
var _weapon: String = "rifle"
var _land_timer: float = 0.0
var _land_hard: bool = false
var _hurt_timer: float = 0.0
var _hurt_dir: Vector3 = Vector3.ZERO
var _knockdown: bool = false
var _dead: bool = false
var _throw_phase: float = -1.0   # -1 = not throwing
var _climb_phase: float = 0.0
var _swim_phase: float = 0.0
var _wind: Vector3 = Vector3.ZERO
var _hair_wet: float = 0.0       # 0..1, set by WetDirt via set_hair_state()
var _hair_dirt: float = 0.0      # 0..1
var _time: float = 0.0
var _hips_offset: float = 0.0
var _hips_target: float = 0.0
var _helmet_on: bool = true
var _helmet_node: Node3D = null
var _dropped_helmets: Array[Node] = []  # {node, vel, spin} tracked in _process
var _dropped_data: Array[Dictionary] = []


func _process(delta: float) -> void:
	update(delta, _wind)


## Bind to a character. Returns true if ANY drivable rig was found
## (skeleton and/or primitive Rig). Safe to call on bots, players
## and civilians; civilians simply never get weapon poses.
func setup(character: Node3D) -> bool:
	_character = character
	_rig = null
	_skeleton = null
	_bone_idx.clear()
	_rest_rot.clear()
	_rest_pos.clear()
	_prim.clear()
	if character == null:
		return false
	_skeleton = _find_skeleton(character)
	if _skeleton != null:
		for i in range(_skeleton.get_bone_count()):
			var bname: String = _skeleton.get_bone_name(i)
			_bone_idx[bname] = i
			_rest_rot[bname] = _skeleton.get_bone_pose_rotation(i)
			_rest_pos[bname] = _skeleton.get_bone_pose_position(i)
	_rig = _find_node(character, "Rig") as Node3D
	if _rig == null:
		_rig = _find_node(character, "PlaceholderRig") as Node3D
	if _rig == null:
		_rig = character
	# Primitive mapping (player.gd _build_body names -> rig-spec bones).
	_map_prim("hips", "Rig")
	_map_prim("spine_1", "Body")
	_map_prim("spine_2", "Vest")
	_map_prim("chest", "Vest")
	_map_prim("shoulder_L", "ArmL")
	_map_prim("shoulder_R", "ArmR")
	_map_prim("upper_arm_L", "ArmL")
	_map_prim("upper_arm_R", "ArmR")
	_map_prim("forearm_L", "ArmL")
	_map_prim("forearm_R", "ArmR")
	_map_prim("hand_L", "HandL")
	_map_prim("hand_R", "HandR")
	_map_prim("thigh_L", "LegL")
	_map_prim("thigh_R", "LegR")
	_map_prim("shin_L", "LegL")
	_map_prim("shin_R", "LegR")
	_map_prim("foot_L", "BootL")
	_map_prim("foot_R", "BootR")
	_map_prim("head", "Head")
	_map_prim("hair_1", "Hair")
	_map_prim("hair_2", "Hair")
	# Headgear node (helmet / cap / headband) for knock-off.
	_helmet_node = _find_node(_rig, "Helmet") as Node3D
	if _helmet_node == null:
		_helmet_node = _find_node(_rig, "Cap") as Node3D
	_helmet_on = _helmet_node != null and _helmet_node.visible
	for f in FINGERS:
		for s in SIDES:
			_finger_curl[f + "_" + s] = 0.85 if f != "index" else TRIGGER_REST_CURL
	# Default grip pose.
	set_grip(_weapon)
	return _skeleton != null or _rig != null


func has_skeleton() -> bool:
	return _skeleton != null


func has_primitive_rig() -> bool:
	return _rig != null


## Bone names present on the skeleton (empty on primitive-only rigs).
func bone_names() -> Array:
	return _bone_idx.keys()


## Rig-spec bones that are MISSING from the skeleton (INT1 checklist
## input — empty means the Blender rig is complete per rig-spec §5).
func missing_bones() -> Array:
	var want: Array[String] = ["root", "hips", "spine_1", "spine_2", "chest",
		"neck", "head", "jaw", "eye_L", "eye_R",
		"shoulder_L", "upper_arm_L", "forearm_L", "hand_L",
		"shoulder_R", "upper_arm_R", "forearm_R", "hand_R",
		"thigh_L", "shin_L", "foot_L", "toes_L",
		"thigh_R", "shin_R", "foot_R", "toes_R",
		"hair_1", "hair_2", "hair_3", "hair_4", "hair_5"]
	for f in FINGERS:
		for s in SIDES:
			var segs: int = 2 if f == "thumb" else 3
			for i in range(1, segs + 1):
				want.append("finger_%s_%s_%d" % [f, s, i])
	var missing: Array = []
	for b in want:
		if not _bone_idx.has(b):
			missing.append(b)
	return missing


# ------------------------------------------------------------------
# Per-frame driver. The owner (player.gd _process, via AN1b) calls
# update(delta, wind); RigAnimator also ticks itself in _process
# when added as a child node, so a standalone rig still animates.
# ------------------------------------------------------------------
func update(delta: float, wind: Vector3 = Vector3.ZERO) -> void:
	if _character == null:
		return
	_time += delta
	_wind = wind
	if _trigger_timer > 0.0:
		_trigger_timer -= delta
		var pull: float = clampf(_trigger_timer / TRIGGER_PULL_TIME, 0.0, 1.0)
		_finger_curl["index_R"] = lerpf(TRIGGER_REST_CURL, TRIGGER_PULL_CURL, pull)
		_apply_finger("index_R")
	if _reloading:
		_reload_elapsed += delta
		if _reload_elapsed >= _reload_duration:
			_reloading = false
			_reload_elapsed = _reload_duration
			set_grip(_weapon)
		else:
			_apply_reload_phase(_reload_elapsed / _reload_duration)
	if _land_timer > 0.0:
		_land_timer -= delta
	if _hurt_timer > 0.0:
		_hurt_timer -= delta
	# Gait phase advances with speed (one full cycle ~ 1.6 m of travel).
	_gait_phase += delta * (2.0 + _speed * 1.4)
	_compute_locomotion_targets()
	_compute_arm_targets()
	_compute_hair_targets(delta)
	_compute_cloth_targets()
	# Blend current -> target, then write bones / primitive pivots.
	var rate: float = clampf(delta * 10.0, 0.0, 1.0)
	for bname in _target.keys():
		var cur: Vector3 = _current.get(bname, Vector3.ZERO)
		var tgt: Vector3 = _target[bname]
		var nxt: Vector3 = cur.lerp(tgt, rate)
		_current[bname] = nxt
		_write_bone(bname, nxt)
	_hips_offset = lerpf(_hips_offset, _hips_target, rate)
	_write_hips(_hips_offset)
	_update_dropped_helmets(delta)


## Locomotion state, fed every frame by the owner (player/bot).
func set_locomotion(speed: float, sprinting: bool, crouching: bool, prone: bool,
		airborne: bool, swimming: bool, strafe: float = 0.0,
		climbing: bool = false, driving: bool = false, parachuting: bool = false) -> void:
	_speed = maxf(0.0, speed)
	_sprinting = sprinting
	_crouching = crouching
	_prone = prone
	_airborne = airborne
	_swimming = swimming
	_strafe = clampf(strafe, -1.0, 1.0)
	_climbing = climbing
	_driving = driving
	_parachuting = parachuting


func set_aim(aiming: bool, weapon: String = "") -> void:
	_aiming = aiming
	if weapon != "":
		_weapon = weapon
		set_grip(weapon)


## Fire event — trigger-finger pull pulse (rig-spec §2: 0.1 -> 0.55
## -> 0.1 in ~0.08 s) + a small shoulder/chest kick. Call from
## player.gd _shoot() / bot.gd _bot_shoot() (AN1b call sites).
func on_fire() -> void:
	_trigger_timer = TRIGGER_PULL_TIME
	_finger_curl["index_R"] = TRIGGER_PULL_CURL
	_apply_finger("index_R")
	# Chest kick target is applied for one update cycle via hurt-style
	# impulse: reuse _hurt_timer with zero direction = pure kick.
	_hurt_timer = 0.06
	_hurt_dir = Vector3.ZERO


## Reload start. Duration comes from WeaponsData (rifle 1.8 s,
## pistol 1.2 s, shotgun 2.4 s, smg 1.5 s, rocket 2.5 s — see
## research-reference/weapons-animation.md §5). Finger work is
## keyed to progress in _apply_reload_phase().
func start_reload(weapon: String, duration: float) -> void:
	_weapon = weapon
	_reload_weapon = weapon
	_reload_duration = maxf(0.2, duration)
	_reload_elapsed = 0.0
	_reloading = true


func is_reloading() -> bool:
	return _reloading


func reload_progress() -> float:
	if _reload_duration <= 0.0:
		return 1.0
	return clampf(_reload_elapsed / _reload_duration, 0.0, 1.0)


func on_jump() -> void:
	_airborne = true


func on_land(hard: bool = false) -> void:
	_airborne = false
	_land_timer = 0.28
	_land_hard = hard


func on_hurt(from_dir: Vector3) -> void:
	_hurt_timer = 0.25
	_hurt_dir = from_dir


func on_death() -> void:
	_dead = true
	_target["spine_1"] = Vector3(1.35, 0, 0)
	_target["hips"] = Vector3.ZERO
	_hips_target = -0.55


func on_knockdown(active: bool) -> void:
	_knockdown = active


## Grenade throw, phase 0..1 (wind-up -> release -> follow-through).
## Fingers clamp the spoon until release, then spread open.
func pose_throw(phase: float) -> void:
	_throw_phase = clampf(phase, 0.0, 1.0)
	if phase < 0.5:
		# Wind-up: right arm back, fingers clamped on the spoon.
		_target["upper_arm_R"] = Vector3(1.2, 0, -0.3)
		_target["forearm_R"] = Vector3(-0.6, 0, 0)
		set_finger_curl("index_R", 0.9)
		set_finger_curl("middle_R", 0.9)
		set_finger_curl("ring_R", 0.9)
	else:
		# Release + follow-through: arm forward, fingers spread open.
		_target["upper_arm_R"] = Vector3(-1.4, 0, 0)
		_target["forearm_R"] = Vector3(-0.2, 0, 0)
		for f in FINGERS:
			set_finger_curl(f + "_R", 0.05)
	if phase >= 1.0:
		_throw_phase = -1.0
		set_grip(_weapon)


## Climb: hands reach up in turn, fingers curl around the grip.
func pose_climb(phase: float) -> void:
	_climb_phase = clampf(phase, 0.0, 1.0)
	var reach: float = sin(phase * TAU)
	_target["upper_arm_L"] = Vector3(-2.4 - reach * 0.3, 0, 0.25)
	_target["upper_arm_R"] = Vector3(-2.4 + reach * 0.3, 0, -0.25)
	for f in FINGERS:
		set_finger_curl(f + "_L", 0.95)
		set_finger_curl(f + "_R", 0.95)


func pose_drive() -> void:
	_driving = true
	_target["upper_arm_L"] = Vector3(-0.9, 0, 0.5)
	_target["upper_arm_R"] = Vector3(-0.9, 0, -0.5)
	_target["forearm_L"] = Vector3(-0.5, 0, 0)
	_target["forearm_R"] = Vector3(-0.5, 0, 0)
	for f in FINGERS:
		set_finger_curl(f + "_L", 0.8)
		set_finger_curl(f + "_R", 0.8)


func pose_swim(phase: float) -> void:
	_swim_phase = phase
	_target["upper_arm_L"] = Vector3(-0.8 + sin(phase * TAU) * 0.5, 0, 0.3)
	_target["upper_arm_R"] = Vector3(-0.8 - sin(phase * TAU) * 0.5, 0, -0.3)


func pose_parachute() -> void:
	_parachuting = true
	_target["upper_arm_L"] = Vector3(-0.4, 0, 0.9)
	_target["upper_arm_R"] = Vector3(-0.4, 0, -0.9)
	_target["thigh_L"] = Vector3(-0.35, 0, 0)
	_target["thigh_R"] = Vector3(-0.25, 0, 0)


## Grip pose per weapon family (research-reference §5). Pistol =
## one hand extended; rifle/SMG/shotgun = two hands; rocket =
## shouldered; knife = hammer grip; unarmed = relaxed fists.
func set_grip(weapon: String) -> void:
	_weapon = weapon
	match weapon:
		"pistol":
			for f in FINGERS:
				_finger_curl[f + "_R"] = 0.85 if f != "index" else TRIGGER_REST_CURL
				_finger_curl[f + "_L"] = 0.15
		"rocket":
			for f in FINGERS:
				_finger_curl[f + "_R"] = 0.85 if f != "index" else TRIGGER_REST_CURL
				_finger_curl[f + "_L"] = 0.9
		"knife", "melee":
			for f in FINGERS:
				_finger_curl[f + "_R"] = 0.9
				_finger_curl[f + "_L"] = 0.2
		"unarmed", "none", "":
			for f in FINGERS:
				_finger_curl[f + "_L"] = 0.25
				_finger_curl[f + "_R"] = 0.25
		_:
			# rifle / shotgun / smg / sniper / lmg: two-hand grip.
			for f in FINGERS:
				_finger_curl[f + "_L"] = 0.85
				_finger_curl[f + "_R"] = 0.85 if f != "index" else TRIGGER_REST_CURL
	for key in _finger_curl.keys():
		_apply_finger(key)


## Set one finger's curl 0..1 (0 = straight, 1 = full fist).
func set_finger_curl(finger_key: String, curl: float) -> void:
	if not _finger_curl.has(finger_key):
		return
	_finger_curl[finger_key] = clampf(curl, 0.0, 1.0)
	_apply_finger(finger_key)


func get_finger_curl(finger_key: String) -> float:
	return float(_finger_curl.get(finger_key, 0.0))


## Wet/dirt state for hair, fed by WetDirt (wet hair hangs heavier:
## less sway amplitude, more downward droop).
func set_hair_state(wetness: float, dirt: float) -> void:
	_hair_wet = clampf(wetness, 0.0, 1.0)
	_hair_dirt = clampf(dirt, 0.0, 1.0)


## Helmet knock-off (RDR2-style, research §7): a hard hit knocks
## the helmet/cap off. The headgear node hides and a loose helmet
## prop spawns at the head, falls with gravity, bounces once and
## rests on the ground in group "helmet_pickup" so the inventory /
## minimap side (player.gd territory — NOT edited here) can turn it
## into a real pickup. Returns the dropped node, or null if no
## headgear was worn. put_helmet_on() restores it (pickup collected).
func knock_helmet_off(impulse: Vector3 = Vector3(0, 2.5, 0)) -> Node:
	if _helmet_node == null or not _helmet_on:
		return null
	_helmet_on = false
	_helmet_node.visible = false
	var drop := MeshInstance3D.new()
	drop.name = "DroppedHelmet"
	var sph := SphereMesh.new()
	sph.radius = 0.30
	sph.height = 0.51
	drop.mesh = sph
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.22, 0.18)
	drop.material_override = mat
	drop.add_to_group("helmet_pickup")
	var host: Node = _character.get_parent() if _character != null else null
	if host == null:
		host = _character
	var head_pos: Vector3 = _character.global_position + Vector3(0, 1.9, 0) if _character != null else Vector3.ZERO
	host.add_child(drop)
	drop.global_position = head_pos
	_dropped_helmets.append(drop)
	_dropped_data.append({"node": drop, "vel": impulse + Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0)),
		"spin": randf_range(-4.0, 4.0), "bounced": false})
	return drop


func put_helmet_on() -> void:
	_helmet_on = true
	if _helmet_node != null:
		_helmet_node.visible = true


func has_helmet() -> bool:
	return _helmet_on


## Readable pose summary for tests / debugging.
func get_pose_summary() -> Dictionary:
	return {
		"has_skeleton": has_skeleton(),
		"has_primitive_rig": has_primitive_rig(),
		"missing_bones": missing_bones().size(),
		"speed": _speed,
		"sprinting": _sprinting,
		"crouching": _crouching,
		"prone": _prone,
		"aiming": _aiming,
		"reloading": _reloading,
		"reload_progress": reload_progress(),
		"trigger_index_R": get_finger_curl("index_R"),
		"grip_middle_L": get_finger_curl("middle_L"),
		"hips_offset": _hips_offset,
		"helmet_on": _helmet_on,
		"thigh_L_x": float((_current.get("thigh_L", Vector3.ZERO)).x),
		"thigh_R_x": float((_current.get("thigh_R", Vector3.ZERO)).x),
	}


# ------------------------------------------------------------------
# Internals
# ------------------------------------------------------------------
func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D
	for child in root.get_children():
		var found: Skeleton3D = _find_skeleton(child)
		if found != null:
			return found
	return null


func _find_node(root: Node, node_name: String) -> Node:
	if root == null:
		return null
	if root.name == node_name:
		return root
	for child in root.get_children():
		var found: Node = _find_node(child, node_name)
		if found != null:
			return found
	return null


func _map_prim(bone_name: String, prim_name: String) -> void:
	if _bone_idx.has(bone_name):
		return  # skeleton bone wins over the primitive pivot
	var node: Node = _find_node(_rig, prim_name) if _rig != null else null
	if node is Node3D:
		_prim[bone_name] = node as Node3D


func _write_bone(bone_name: String, euler: Vector3) -> void:
	if _bone_idx.has(bone_name) and _skeleton != null:
		var idx: int = int(_bone_idx[bone_name])
		var rest: Quaternion = _rest_rot.get(bone_name, Quaternion.IDENTITY)
		_skeleton.set_bone_pose_rotation(idx, rest * Quaternion.from_euler(euler))
	elif _prim.has(bone_name):
		var node: Node3D = _prim[bone_name]
		if is_instance_valid(node):
			# Primitive pivots share one Node3D per limb (ArmL drives
			# shoulder+upper_arm+forearm): last writer wins per node,
			# so upper_arm takes priority over shoulder/forearm.
			if bone_name.begins_with("upper_arm") or bone_name.begins_with("thigh") or bone_name.begins_with("foot") or bone_name == "head" or bone_name.begins_with("hair"):
				node.rotation = euler
			elif bone_name.begins_with("shoulder"):
				node.rotation.z = euler.z
			elif bone_name == "spine_1" or bone_name == "chest":
				node.rotation.x = euler.x * 0.5


func _write_hips(offset_y: float) -> void:
	if _bone_idx.has("hips") and _skeleton != null:
		var idx: int = int(_bone_idx["hips"])
		var rest: Vector3 = _rest_pos.get("hips", Vector3.ZERO)
		_skeleton.set_bone_pose_position(idx, rest + Vector3(0, offset_y, 0))
	elif _rig != null and _rig != _character:
		_rig.position.y = offset_y


func _apply_finger(finger_key: String) -> void:
	# finger_key like "index_R": segments finger_index_R_1..3.
	var parts: PackedStringArray = finger_key.split("_")
	if parts.size() != 2:
		return
	var finger: String = parts[0]
	var side: String = parts[1]
	var curl: float = float(_finger_curl.get(finger_key, 0.0))
	var segs: int = 2 if finger == "thumb" else 3
	var curls: Array[float] = [curl * GRIP_CURL_1, curl * GRIP_CURL_2]
	if segs == 3:
		curls.append(curl * GRIP_CURL_3)
	for i in range(segs):
		var bname: String = "finger_%s_%s_%d" % [finger, side, i + 1]
		# Fingers curl about local X (negative = closing the fist).
		_target[bname] = Vector3(-curls[i], 0, 0)
		# Apply immediately for the skeleton path so a test can read
		# the bone right after on_fire() without waiting a frame.
		if _bone_idx.has(bname) and _skeleton != null:
			_current[bname] = _target[bname]
			_write_bone(bname, _target[bname])


func _apply_reload_phase(p: float) -> void:
	# Research §5 reload steps, keyed to progress:
	# 0.0-0.2 mag release (thumb hits release, left hand opens),
	# 0.2-0.5 mag out (left fingers open), 0.5-0.8 new mag in
	# (left fingers guide + seat, palm slap), 0.8-1.0 charge
	# handle / bolt (right fingers pinch, then back to grip).
	var left_open: float = 0.85
	var right_grip: float = 0.85
	if p < 0.2:
		left_open = lerpf(0.85, 0.15, p / 0.2)
	elif p < 0.5:
		left_open = 0.1
	elif p < 0.8:
		left_open = lerpf(0.1, 0.95, (p - 0.5) / 0.3)
	else:
		left_open = 0.9
		right_grip = lerpf(0.85, 0.6, (p - 0.8) / 0.2)
	for f in FINGERS:
		_finger_curl[f + "_L"] = left_open
		_finger_curl[f + "_R"] = right_grip if f != "index" else TRIGGER_REST_CURL
		_apply_finger(f + "_L")
		_apply_finger(f + "_R")
	# Left arm reaches to the vest for the fresh mag mid-reload.
	_target["upper_arm_L"] = Vector3(-0.6 - sin(p * PI) * 0.5, 0, 0.3)
	_target["forearm_L"] = Vector3(-1.1 * sin(p * PI), 0, 0)


func _compute_locomotion_targets() -> void:
	var speed_n: float = clampf(_speed / 9.5, 0.0, 1.0)
	var stride: float = sin(_gait_phase) * STRIDE_AMP * speed_n
	var crouch_bend: float = 0.55 if _crouching else 0.0
	var prone_bend: float = 1.1 if _prone else 0.0
	if _dead:
		_hips_target = -0.55
		_target["thigh_L"] = Vector3(0.2, 0, 0)
		_target["thigh_R"] = Vector3(-0.2, 0, 0)
		return
	if _knockdown:
		_target["spine_1"] = Vector3(1.1, 0, 0)
		_hips_target = -0.5
		return
	# Hips: crouch / prone drop + landing dip + swim bob.
	_hips_target = -CROUCH_HIPS_DROP * (1.0 if _crouching else 0.0) - PRONE_HIPS_DROP * (1.0 if _prone else 0.0)
	if _land_timer > 0.0:
		_hips_target -= 0.12 * (_land_timer / 0.28) * (1.5 if _land_hard else 1.0)
	if _swimming:
		_hips_target = -0.35 + sin(_swim_phase * TAU) * 0.05
	# Spine: sprint lean, crouch lean, strafe lean, hurt flinch.
	var lean_x: float = SPRINT_LEAN * speed_n + 0.14 * (1.0 if _crouching else 0.0) + prone_bend * 0.4
	if _hurt_timer > 0.0:
		lean_x += 0.25
	_target["spine_1"] = Vector3(lean_x, 0, -_strafe * 0.06)
	_target["spine_2"] = Vector3(lean_x * 0.5, 0, -_strafe * 0.04)
	_target["chest"] = Vector3(lean_x * 0.3, 0, 0)
	# Legs: gait cycle; crouch bends knees; prone extends legs back;
	# airborne tucks; climb steps; swim kicks.
	if _prone:
		_target["thigh_L"] = Vector3(0.15, 0, 0)
		_target["thigh_R"] = Vector3(-0.1, 0, 0)
		_target["shin_L"] = Vector3(0.2, 0, 0)
		_target["shin_R"] = Vector3(0.25, 0, 0)
		_target["foot_L"] = Vector3(-0.4, 0, 0)
		_target["foot_R"] = Vector3(-0.4, 0, 0)
	elif _swimming:
		var kick: float = sin(_swim_phase * TAU) * 0.4
		_target["thigh_L"] = Vector3(kick, 0, 0)
		_target["thigh_R"] = Vector3(-kick, 0, 0)
		_target["shin_L"] = Vector3(0.4, 0, 0)
		_target["shin_R"] = Vector3(0.4, 0, 0)
	elif _airborne:
		_target["thigh_L"] = Vector3(-0.35, 0, 0)
		_target["thigh_R"] = Vector3(0.25, 0, 0)
		_target["shin_L"] = Vector3(0.7, 0, 0)
		_target["shin_R"] = Vector3(0.5, 0, 0)
	elif _climbing:
		var step: float = sin(_climb_phase * TAU) * 0.5
		_target["thigh_L"] = Vector3(-0.9 + step, 0, 0)
		_target["thigh_R"] = Vector3(-0.9 - step, 0, 0)
		_target["shin_L"] = Vector3(0.9, 0, 0)
		_target["shin_R"] = Vector3(0.9, 0, 0)
	else:
		_target["thigh_L"] = Vector3(stride - crouch_bend, 0, 0)
		_target["thigh_R"] = Vector3(-stride - crouch_bend, 0, 0)
		_target["shin_L"] = Vector3(maxf(0.0, -stride) * 0.8 + crouch_bend * 0.9, 0, 0)
		_target["shin_R"] = Vector3(maxf(0.0, stride) * 0.8 + crouch_bend * 0.9, 0, 0)
		_target["foot_L"] = Vector3(-stride * 0.4, 0, 0)
		_target["foot_R"] = Vector3(stride * 0.4, 0, 0)
		_target["toes_L"] = Vector3(maxf(0.0, sin(_gait_phase - 1.2)) * 0.5 * speed_n, 0, 0)
		_target["toes_R"] = Vector3(maxf(0.0, sin(_gait_phase + PI - 1.2)) * 0.5 * speed_n, 0, 0)


func _compute_arm_targets() -> void:
	if _dead or _knockdown or _throw_phase >= 0.0 or _climbing or _driving or _parachuting or _swimming:
		return  # pose_* functions own the arms in those states
	var speed_n: float = clampf(_speed / 9.5, 0.0, 1.0)
	var arm_swing: float = sin(_gait_phase) * 0.45 * speed_n * (0.0 if _aiming else 1.0)
	var aim_raise: float = AIM_ARM_RAISE if _aiming else 0.0
	var air_tuck: float = 0.25 if _airborne else 0.0
	_target["upper_arm_L"] = Vector3(-arm_swing - aim_raise - air_tuck, 0, 0.08)
	_target["upper_arm_R"] = Vector3(arm_swing - aim_raise - air_tuck, 0, -0.08)
	_target["forearm_L"] = Vector3(-0.3 * speed_n - 0.4 * (1.0 if _aiming else 0.0), 0, 0)
	_target["forearm_R"] = Vector3(-0.3 * speed_n - 0.4 * (1.0 if _aiming else 0.0), 0, 0)
	_target["shoulder_L"] = Vector3(0, 0, 0.1 * (1.0 if _aiming else 0.0))
	_target["shoulder_R"] = Vector3(0, 0, -0.1 * (1.0 if _aiming else 0.0))


func _compute_hair_targets(_delta: float) -> void:
	# Bone-chain sway (NOT per-strand simulation): a travelling wave
	# down the chain, amplitude from speed + wind, damped by wet/dirt.
	# Wet hair hangs heavier: less sway, more downward droop.
	var amp: float = (0.06 + _speed * 0.02 + _wind.length() * 0.02) * (1.0 - _hair_wet * 0.7) * (1.0 - _hair_dirt * 0.3)
	var droop: float = _hair_wet * 0.35 + _hair_dirt * 0.1
	for i in range(1, 6):
		var bname: String = "hair_%d" % i
		var wave: float = sin(_time * 3.0 + float(i) * 0.9) * amp
		var wind_lean: float = clampf(_wind.z * 0.02, -0.3, 0.3)
		_target[bname] = Vector3(droop + wave * 0.5, 0, wave + wind_lean)


func _compute_cloth_targets() -> void:
	# Cloth approximation: bone/joint sway + wind on loose parts
	# (backpack, vest). No soft-body solver — see the honest note
	# at the top of this file. GLB rigs have no cloth bones in
	# rig-spec §5, so this only moves the primitive loose parts.
	var sway: float = sin(_time * 2.2) * 0.03 * (1.0 + _speed * 0.15)
	var bp: Node3D = _find_node(_rig, "Backpack") as Node3D
	if bp != null:
		bp.rotation.x = sway + _speed * 0.01
	var vest: Node3D = _find_node(_rig, "Vest") as Node3D
	if vest != null:
		vest.rotation.x = sway * 0.5


func _update_dropped_helmets(delta: float) -> void:
	for i in range(_dropped_data.size() - 1, -1, -1):
		var d: Dictionary = _dropped_data[i]
		var node: Node3D = d["node"]
		if not is_instance_valid(node):
			_dropped_data.remove_at(i)
			continue
		var vel: Vector3 = d["vel"]
		vel.y -= 14.0 * delta
		node.position += vel * delta
		node.rotation.y += float(d["spin"]) * delta
		if node.position.y <= 0.15:
			node.position.y = 0.15
			if not bool(d["bounced"]):
				d["bounced"] = true
				vel.y = absf(vel.y) * 0.3
				vel.x *= 0.5
				vel.z *= 0.5
				_dropped_data[i] = d
			else:
				vel = Vector3.ZERO
				_dropped_data[i] = d
		else:
			d["vel"] = vel
			_dropped_data[i] = d
