extends RefCounted
class_name AnimationController
## Central animation brain (AN1b) — per-weapon animation system.
##
## State machine (idle / fire-pulse / reload / switch / melee /
## throw) that turns weapon state into a pose every frame and
## applies it to the character's primitive Rig (ArmL/ArmR, Gun,
## MuzzleFlash, Head, Rig lean). Pose data comes from WeaponAnims
## (per-family, procedural — see that file's honesty note: no
## imported clips, no mocap). When INT1 lands a clip source, it
## is registered with set_clip_pose_provider() and the controller
## queries it first, falling back to procedural poses per
## (family, action) — see docs/animation-integration.md §6.
##
## AN3b dispatch: every call to RigAnimator / WetDirt / FaceAnim
## goes through _dispatch(), which requires the module node to be
## bound AND to have the method. Those modules do NOT exist yet
## (audit-wiring.md), so today every AN3b call is a silent no-op
## and the procedural pose system is the whole animation. Bind
## them with bind_rig_animator() / bind_wet_dirt() /
## bind_face_anim() when AN3b lands — no code change here.
##
## Owned by player.gd (one controller per player). player.gd
## keeps locomotion (legs, crouch dip, landing, parachute body)
## and passes it as context; this controller owns only the
## weapon layer (arms, gun, head pitch, rig lean).

enum Action { NONE, RELOAD, SWITCH, MELEE, THROW }

const FIRE_PULSE_DECAY: float = 8.0 # fire pulse eases out in ~0.12 s
const THROW_PIN_TIME: float = 0.25
const THROW_WIND_TIME: float = 0.35
const THROW_SNAP_TIME: float = 0.15
const THROW_FOLLOW_TIME: float = 0.30

var _player: Node = null
var _parts: Dictionary = {}
var _rig: Node3D = null
var _gun: MeshInstance3D = null
var _muzzle: MeshInstance3D = null
var _head: MeshInstance3D = null

var _family: String = "rifle"
var _action: int = Action.NONE
var _action_t: float = 0.0
var _action_dur: float = 0.0
var _reload_progress: float = 0.0
var _reload_step: int = -1
var _reload_step_name: String = ""
var _switch_from: String = "rifle"
var _switch_to: String = "rifle"
var _melee_kind: String = ""
var _throw_stage: int = 0
var _throw_released: bool = false
var _aiming: bool = false

# Fire pulse: 1.0 on the shot, decays to 0. Drives the trigger
# curl, gun kick, arm kick and body rock for the shot.
var _fire_pulse: float = 0.0
var _fire_impulse: Dictionary = {}

# Smoothed pose channels (lerped toward targets, never snapped).
var _cur_arm_l: Vector3 = Vector3.ZERO
var _cur_arm_r: Vector3 = Vector3.ZERO
var _cur_gun_pos: Vector3 = Vector3(0.35, 1.25, 0.35)
var _cur_gun_rot: Vector3 = Vector3.ZERO
var _cur_lean: float = 0.0
var _cur_head_pitch: float = 0.0
var _cur_trigger_curl: float = 0.1
var _cur_grip_l: float = 0.8
var _cur_grip_r: float = 0.75
var _cur_spread: float = 0.0
var _cur_thumb: float = 0.3

# AN3b module bindings (null until AN3b lands — see header).
var _rig_animator: Node = null
var _wet_dirt: Node = null
var _face_anim: Node = null
# INT1 clip provider (null until a clip source lands).
var _clip_provider: Node = null


func setup(player: Node) -> void:
	_player = player
	_parts = player.get("_parts") if player.get("_parts") is Dictionary else {}
	_rig = player.get("_rig") as Node3D
	_gun = player.get("_gun_mesh") as MeshInstance3D
	_muzzle = player.get("_muzzle") as MeshInstance3D
	_head = player.get("_head_mesh") as MeshInstance3D
	if _gun != null:
		_cur_gun_pos = _gun.position
	var arm_l: Node3D = _parts.get("ArmL") as Node3D
	var arm_r: Node3D = _parts.get("ArmR") as Node3D
	if arm_l != null:
		_cur_arm_l = arm_l.rotation
	if arm_r != null:
		_cur_arm_r = arm_r.rotation


func bind_rig_animator(node: Node) -> void:
	_rig_animator = node


func bind_wet_dirt(node: Node) -> void:
	_wet_dirt = node


func bind_face_anim(node: Node) -> void:
	_face_anim = node


func set_clip_pose_provider(node: Node) -> void:
	_clip_provider = node


## Guarded AN3b dispatch: bound node + existing method only.
## Returns true when the call actually ran, false when skipped
## (module not landed / method missing) — never an error.
func _dispatch(node: Node, method: String, args: Array) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if not node.has_method(method):
		return false
	node.callv(method, args)
	return true


func set_weapon(family: String) -> void:
	_family = family if WeaponAnims.is_family(family) else "rifle"


func get_family() -> String:
	return _family


func on_fire(family: String) -> void:
	set_weapon(family)
	_fire_pulse = 1.0
	_fire_impulse = WeaponAnims.fire_impulse(_family)
	_dispatch(_rig_animator, "on_fire", [_family])
	# Face: a shot is a shout-adjacent flinch cue for later.
	_dispatch(_face_anim, "set_expression", ["focused", 0.4])


func on_reload_start(family: String, duration: float) -> void:
	set_weapon(family)
	if WeaponAnims.reload_steps(_family).is_empty():
		return # knife / grenade have no reload
	_action = Action.RELOAD
	_action_t = 0.0
	_action_dur = maxf(duration, 0.1)
	_reload_progress = 0.0
	_reload_step = -1
	_reload_step_name = ""
	_dispatch(_face_anim, "set_expression", ["focused", 0.3])


func on_reload_finish() -> void:
	if _action == Action.RELOAD:
		_action = Action.NONE
		_reload_step = -1
		_reload_step_name = ""


func on_reload_cancel() -> void:
	if _action == Action.RELOAD:
		_action = Action.NONE
		_reload_step = -1
		_reload_step_name = ""


func on_switch(from_family: String, to_family: String) -> void:
	# A switch cancels an in-progress reload (player.gd already
	# clears _reloading; mirror it here so the pose follows).
	on_reload_cancel()
	_switch_from = from_family if WeaponAnims.is_family(from_family) else "rifle"
	_switch_to = to_family if WeaponAnims.is_family(to_family) else "rifle"
	_family = _switch_to
	_action = Action.SWITCH
	_action_t = 0.0
	_action_dur = WeaponAnims.switch_duration(_switch_from, _switch_to)
	_dispatch(_rig_animator, "on_switch", [_switch_from, _switch_to])


func on_melee(family: String, kind: String) -> bool:
	var f: String = family if WeaponAnims.is_family(family) else "rifle"
	var kinds: Array[String] = WeaponAnims.melee_kinds(f)
	var use_kind: String = kind
	if use_kind == "" or not kinds.has(use_kind):
		use_kind = kinds[0]
	_melee_kind = use_kind
	_family = f
	_action = Action.MELEE
	_action_t = 0.0
	_action_dur = WeaponAnims.melee_duration(f, use_kind)
	_dispatch(_rig_animator, "on_melee", [f, use_kind])
	return true


func on_throw_start() -> void:
	# Pin pull + wind back. The actual release is on_throw_release().
	if _action == Action.THROW:
		return
	_action = Action.THROW
	_action_t = 0.0
	_action_dur = THROW_PIN_TIME + THROW_WIND_TIME + THROW_SNAP_TIME + THROW_FOLLOW_TIME
	_throw_stage = 0
	_throw_released = false
	_dispatch(_rig_animator, "on_throw", [0, 0.0])


func on_throw_release() -> void:
	if _action != Action.THROW:
		return
	# Jump the timeline to the snap stage (the grenade has left
	# the hand); the follow-through still plays out.
	_throw_stage = 2
	_action_t = THROW_PIN_TIME + THROW_WIND_TIME
	_throw_released = true
	_dispatch(_rig_animator, "on_throw", [2, 0.0])


func set_aiming(aiming: bool) -> void:
	_aiming = aiming


func is_busy() -> bool:
	return _action != Action.NONE


func reload_step() -> int:
	return _reload_step


func reload_step_name() -> String:
	return _reload_step_name


func get_state() -> Dictionary:
	return {
		"action": _action,
		"action_t": _action_t,
		"action_dur": _action_dur,
		"family": _family,
		"reload_step": _reload_step,
		"reload_step_name": _reload_step_name,
		"reload_progress": _reload_progress,
		"trigger_curl": _cur_trigger_curl,
		"grip_curl_l": _cur_grip_l,
		"grip_curl_r": _cur_grip_r,
		"melee_kind": _melee_kind,
		"throw_stage": _throw_stage,
		"throw_released": _throw_released,
		"fire_pulse": _fire_pulse,
	}


## Surface state forwarding (AN3b WetDirt — guarded no-op until
## bound). player.gd / world.gd can call this when the character
## enters water / sand; the values are WetDirt's business.
func set_surface_state(wetness: float, dirt: float) -> void:
	_dispatch(_wet_dirt, "set_wetness", [clampf(wetness, 0.0, 1.0)])
	_dispatch(_wet_dirt, "set_dirt", [clampf(dirt, 0.0, 1.0)])


## Aim-target forwarding (AN3b FaceAnim — guarded no-op until
## bound). Eyes lead the head toward the target.
func set_aim_target(pos: Vector3) -> void:
	_dispatch(_face_anim, "set_aim_target", [pos])
	_dispatch(_rig_animator, "set_aim", [_aiming, pos])


## Clip-provider query (INT1 hook). Returns {} when no provider
## is registered, the method is missing, or the clip does not
## cover this (family, action). A partial provider mixes freely
## with procedural poses.
func _clip_pose(family: String, action: String, t: float) -> Dictionary:
	if _clip_provider == null or not is_instance_valid(_clip_provider):
		return {}
	if not _clip_provider.has_method("get_weapon_pose"):
		return {}
	var pose: Variant = _clip_provider.call("get_weapon_pose", family, action, t)
	if pose is Dictionary:
		return pose
	return {}


## Main per-frame update. Called from player.gd's
## _update_character_animation() (after the locomotion pass) with
## the context dictionary documented in
## docs/animation-integration.md §3. Applies the weapon-layer
## pose: arms, gun, muzzle follow, head pitch, rig lean.
func update(delta: float, ctx: Dictionary) -> void:
	if _player == null or _rig == null:
		return
	# Riding / knocked down: the weapon layer passes through —
	# player.gd's locomotion owns the pose in those states.
	if bool(ctx.get("in_vehicle", false)) or bool(ctx.get("knockdown", false)):
		return
	_aiming = bool(ctx.get("aiming", _aiming))
	var aiming: bool = _aiming
	var speed_blend: float = float(ctx.get("speed_blend", 0.0))
	var aim_blend: float = float(ctx.get("aim_blend", 0.0))
	var arm_swing: float = float(ctx.get("arm_swing", 0.0))
	var bob_phase: float = float(ctx.get("bob_phase", 0.0))
	var parachuting: bool = bool(ctx.get("parachuting", false))
	# --- advance the action state machine ---
	_action_t += delta
	_fire_pulse = maxf(0.0, _fire_pulse - delta * FIRE_PULSE_DECAY)
	var pose: Dictionary = {}
	match _action:
		Action.RELOAD:
			var dur: float = maxf(_action_dur, 0.1)
			var prog: float = clampf(_action_t / dur, 0.0, 1.0)
			# Authoritative progress comes from player.gd when it
			# passes reload_progress in ctx (same timer as the ammo).
			if ctx.has("reload_progress"):
				prog = clampf(float(ctx["reload_progress"]), 0.0, 1.0)
			_reload_progress = prog
			pose = _clip_pose(_family, "reload", prog)
			if pose.is_empty():
				pose = WeaponAnims.reload_pose(_family, prog)
			var step: int = int(pose.get("_step", -1))
			if step != _reload_step:
				_reload_step = step
				_reload_step_name = String(pose.get("_step_name", ""))
				_dispatch(_rig_animator, "on_reload",
					[_family, _reload_step, _reload_step_name, prog])
			if _action_t >= _action_dur:
				_action = Action.NONE
		Action.SWITCH:
			var phase: float = clampf(_action_t / maxf(_action_dur, 0.1), 0.0, 1.0)
			pose = _clip_pose(_family, "switch", phase)
			if pose.is_empty():
				pose = WeaponAnims.switch_pose(_switch_from, _switch_to, phase)
			if _action_t >= _action_dur:
				_action = Action.NONE
		Action.MELEE:
			var mt: float = clampf(_action_t / maxf(_action_dur, 0.1), 0.0, 1.0)
			pose = _clip_pose(_family, "melee_" + _melee_kind, mt)
			if pose.is_empty():
				pose = WeaponAnims.melee_pose(_family, _melee_kind, mt)
			if _action_t >= _action_dur:
				_action = Action.NONE
		Action.THROW:
			var stage: int = _throw_stage_for_time(_action_t)
			_throw_stage = stage
			var stage_t: float = _throw_stage_local_t(_action_t, stage)
			pose = _clip_pose("grenade", "throw", _action_t / maxf(_action_dur, 0.1))
			if pose.is_empty():
				pose = WeaponAnims.throw_pose(stage, stage_t)
			_dispatch(_rig_animator, "on_throw", [stage, stage_t])
			if _action_t >= _action_dur:
				_action = Action.NONE
				_throw_stage = 3
		_:
			pose = _clip_pose(_family, "stance" if not aiming else "aim", aim_blend)
			if pose.is_empty():
				pose = WeaponAnims.stance_pose(_family, aiming)
	# --- locomotion blend: arms swing while moving, frozen while aiming ---
	if _action == Action.NONE and not aiming:
		var swing: float = arm_swing
		if pose.has("arm_l") and pose["arm_l"] is Vector3:
			pose["arm_l"] = (pose["arm_l"] as Vector3) + Vector3(-swing, 0, 0)
		if pose.has("arm_r") and pose["arm_r"] is Vector3:
			pose["arm_r"] = (pose["arm_r"] as Vector3) + Vector3(swing, 0, 0)
	# --- fire pulse: trigger curl + kick on top of the pose ---
	var pulse: float = _fire_pulse
	if pulse > 0.0:
		var imp: Dictionary = _fire_impulse
		pose["trigger_curl"] = 0.55
		if pose.has("gun_kick"):
			pose["gun_kick"] = float(pose["gun_kick"]) + float(imp.get("gun_kick", 0.0)) * pulse
		else:
			pose["gun_kick"] = float(imp.get("gun_kick", 0.0)) * pulse
		if pose.has("arm_r") and pose["arm_r"] is Vector3:
			pose["arm_r"] = (pose["arm_r"] as Vector3) + Vector3(-float(imp.get("arm_kick", 0.0)) * pulse, 0, 0)
		if pose.has("rig_lean"):
			pose["rig_lean"] = float(pose["rig_lean"]) + float(imp.get("rig_rock", 0.0)) * pulse
		else:
			pose["rig_lean"] = float(imp.get("rig_rock", 0.0)) * pulse
	# --- parachute: arms out (overrides the weapon pose) ---
	if parachuting:
		pose["arm_l"] = Vector3(-0.30, 0.0, 0.60)
		pose["arm_r"] = Vector3(-0.30, 0.0, -0.60)
	# --- smooth toward the target pose, then write it ---
	var rate: float = clampf(delta * 12.0, 0.0, 1.0)
	if pose.has("arm_l") and pose["arm_l"] is Vector3:
		_cur_arm_l = _cur_arm_l.lerp(pose["arm_l"], rate)
	if pose.has("arm_r") and pose["arm_r"] is Vector3:
		_cur_arm_r = _cur_arm_r.lerp(pose["arm_r"], rate)
	if pose.has("gun_pos") and pose["gun_pos"] is Vector3:
		_cur_gun_pos = _cur_gun_pos.lerp(pose["gun_pos"], rate)
	if pose.has("gun_rot") and pose["gun_rot"] is Vector3:
		_cur_gun_rot = _cur_gun_rot.lerp(pose["gun_rot"], rate)
	_cur_lean = lerpf(_cur_lean, float(pose.get("rig_lean", 0.0)), rate)
	_cur_head_pitch = lerpf(_cur_head_pitch, float(pose.get("head_pitch", 0.0)), rate)
	_cur_trigger_curl = lerpf(_cur_trigger_curl, float(pose.get("trigger_curl", 0.1)), rate)
	_cur_grip_l = lerpf(_cur_grip_l, float(pose.get("grip_curl_l", 0.8)), rate)
	_cur_grip_r = lerpf(_cur_grip_r, float(pose.get("grip_curl_r", 0.75)), rate)
	_cur_spread = lerpf(_cur_spread, float(pose.get("finger_spread", 0.0)), rate)
	_cur_thumb = lerpf(_cur_thumb, float(pose.get("thumb_curl", 0.3)), rate)
	# Gun position: pose + walk bob + mouse sway + kickback.
	var gun_pos: Vector3 = _cur_gun_pos
	gun_pos.x += sin(bob_phase) * 0.02 * speed_blend + float(ctx.get("sway_x", 0.0))
	gun_pos.y += absf(cos(bob_phase)) * 0.02 * speed_blend + float(ctx.get("sway_y", 0.0))
	gun_pos.z += float(ctx.get("gun_kick", 0.0)) + float(pose.get("gun_kick", 0.0))
	var arm_l: Node3D = _parts.get("ArmL") as Node3D
	var arm_r: Node3D = _parts.get("ArmR") as Node3D
	if arm_l != null:
		arm_l.rotation = _cur_arm_l
	if arm_r != null:
		arm_r.rotation = _cur_arm_r
	if _gun != null:
		_gun.position = gun_pos
		_gun.rotation = _cur_gun_rot
	if _muzzle != null:
		_muzzle.position = gun_pos + Vector3(0, 0, 0.4)
	if _head != null:
		_head.rotation.x = _cur_head_pitch
	# Rig lean adds on top of the locomotion lean player.gd
	# already wrote this frame (crouch / air / strafe) — read the
	# current value, do not overwrite it.
	_rig.rotation.x = _rig.rotation.x + _cur_lean
	# Forward the full pose to RigAnimator when bound (GLB rigs).
	_dispatch(_rig_animator, "set_weapon_pose", [_pose_snapshot()])
	_dispatch(_rig_animator, "set_aim", [aiming, Vector3.ZERO])


func _throw_stage_for_time(t: float) -> int:
	if _throw_released:
		if t < THROW_PIN_TIME + THROW_WIND_TIME + THROW_SNAP_TIME:
			return 2
		return 3
	if t < THROW_PIN_TIME:
		return 0
	if t < THROW_PIN_TIME + THROW_WIND_TIME:
		return 1
	if t < THROW_PIN_TIME + THROW_WIND_TIME + THROW_SNAP_TIME:
		return 2
	return 3


func _throw_stage_local_t(t: float, stage: int) -> float:
	match stage:
		0:
			return clampf(t / THROW_PIN_TIME, 0.0, 1.0)
		1:
			return clampf((t - THROW_PIN_TIME) / THROW_WIND_TIME, 0.0, 1.0)
		2:
			return clampf((t - THROW_PIN_TIME - THROW_WIND_TIME) / THROW_SNAP_TIME, 0.0, 1.0)
		_:
			return clampf((t - THROW_PIN_TIME - THROW_WIND_TIME - THROW_SNAP_TIME) / THROW_FOLLOW_TIME, 0.0, 1.0)


func _pose_snapshot() -> Dictionary:
	return {
		"arm_l": _cur_arm_l, "arm_r": _cur_arm_r,
		"gun_pos": _cur_gun_pos, "gun_rot": _cur_gun_rot,
		"rig_lean": _cur_lean, "head_pitch": _cur_head_pitch,
		"trigger_curl": _cur_trigger_curl,
		"grip_curl_l": _cur_grip_l, "grip_curl_r": _cur_grip_r,
		"finger_spread": _cur_spread, "thumb_curl": _cur_thumb,
	}
