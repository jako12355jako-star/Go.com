extends Node
class_name FaceAnim
## Face animation — Desert Storm (AN3b, 2026-12-02).
##
## Head turns, eye look-at, blinking, mouth for callouts/shouts,
## FACS expressions. Two drivers, in priority order:
##   1. BLENDSHAPES when the rig has them (Blender shape keys /
##      ARKit 52-shape set on a MeshInstance3D: jawOpen, eyeBlinkL/R,
##      browInnerUp, mouthSmileL/R, ...). Exact, cheap, no bones.
##   2. BONE FALLBACK otherwise: neck/head/jaw/eye_L/eye_R bones
##      (Skeleton3D, rig-spec §1) or the primitive Head/EyeL/EyeR
##      meshes on the interim primitive rig.
## OWNERSHIP (rig-spec.md §6): FaceAnim is the ONLY writer of
## neck/head/jaw/eye_* — RigAnimator never touches them.
##
## FACS mapping (research-reference/weapons-animation.md §6.1):
## AU6+AU12 = smile, AU1+AU4 = worry, AU5 = wide eyes, AU25/26 =
## mouth open (callouts), AU4+AU23 = jaw clench (hurt).
## In-match third-person characters use the cheap set (look-at +
## blink + 4 mouth shapes + 3 expressions); full FACS is for
## hero / menu close-ups only.

# ARKit blendshape names we drive when present (all optional).
const BS_JAW_OPEN := "jawOpen"
const BS_MOUTH_CLOSE := "mouthClose"
const BS_BLINK_L := "eyeBlinkLeft"
const BS_BLINK_R := "eyeBlinkRight"
const BS_BROW_INNER_UP := "browInnerUp"
const BS_BROW_DOWN_L := "browDownLeft"
const BS_BROW_DOWN_R := "browDownRight"
const BS_SMILE_L := "mouthSmileLeft"
const BS_SMILE_R := "mouthSmileRight"
const BS_MOUTH_OPEN := "mouthOpen"
const BS_CHEEK_RAISE_L := "cheekSquintLeft"
const BS_CHEEK_RAISE_R := "cheekSquintRight"
const BS_EYE_WIDE_L := "eyeWideLeft"
const BS_EYE_WIDE_R := "eyeWideRight"
const BS_JAW_FWD := "jawForward"

# Viseme set for callouts (small, mobile-cheap): A/E/I/O/U + closed M.
const VISEMES: Array[String] = ["A", "E", "I", "O", "U", "M"]

const BLINK_INTERVAL_MIN := 2.0
const BLINK_INTERVAL_MAX := 6.0
const BLINK_DURATION := 0.12
const LOOK_LEAD := 0.2  # eyes lead the head by ~0.2 s (research §6.1)

var _character: Node3D = null
var _skeleton: Skeleton3D = null
var _bone_idx: Dictionary = {}
var _rest_rot: Dictionary = {}
var _head_node: Node3D = null   # primitive Head mesh (interim path)
var _neck_node: Node3D = null
var _jaw_node: Node3D = null
var _eye_l_node: Node3D = null
var _eye_r_node: Node3D = null
var _blend_meshes: Array[MeshInstance3D] = []  # meshes with blend shapes
var _blend_idx: Dictionary = {}  # blendshape name -> {mesh, index}
var _look_target: Vector3 = Vector3.INF
var _look_dir: Vector3 = Vector3.ZERO
var _has_look: bool = false
var _head_yaw: float = 0.0
var _head_pitch: float = 0.0
var _eye_yaw: float = 0.0
var _eye_pitch: float = 0.0
var _blink_timer: float = 3.0
var _blink_phase: float = 0.0   # 0..1 through a blink
var _blinking: bool = false
var _jaw_open: float = 0.0
var _jaw_target: float = 0.0
var _shout_timer: float = 0.0
var _shout_text: String = ""
var _shout_duration: float = 1.0
var _viseme_phase: float = 0.0
var _expression: String = ""
var _expression_weight: float = 0.0
var _expression_target: float = 0.0
var _hurt_timer: float = 0.0
var _time: float = 0.0
var _aim_dir: Vector3 = Vector3.ZERO
var _has_aim: bool = false


func _process(delta: float) -> void:
	update(delta)


## Bind to a character. Returns true if any face driver was found.
func setup(character: Node3D) -> bool:
	_character = character
	_skeleton = null
	_bone_idx.clear()
	_rest_rot.clear()
	_blend_meshes.clear()
	_blend_idx.clear()
	if character == null:
		return false
	_skeleton = _find_skeleton(character)
	if _skeleton != null:
		for i in range(_skeleton.get_bone_count()):
			var bname: String = _skeleton.get_bone_name(i)
			if bname in ["neck", "head", "jaw", "eye_L", "eye_R"]:
				_bone_idx[bname] = i
				_rest_rot[bname] = _skeleton.get_bone_pose_rotation(i)
	# Blendshape meshes: any MeshInstance3D whose mesh has shapes.
	_collect_blend_meshes(character)
	# Primitive fallback nodes (player.gd / civilian.gd names).
	_head_node = _find_node(character, "Head") as Node3D
	_eye_l_node = _find_node(character, "EyeL") as Node3D
	_eye_r_node = _find_node(character, "EyeR") as Node3D
	return _skeleton != null or _head_node != null or not _blend_meshes.is_empty()


func has_blendshapes() -> bool:
	return not _blend_idx.is_empty()


func blendshape_names() -> Array:
	return _blend_idx.keys()


func has_face_bones() -> bool:
	return _bone_idx.has("jaw") or _bone_idx.has("head")


## Look at a world point (enemy / teammate / sound). Eyes lead the
## head by ~0.2 s; the head follows with a smaller, slower turn.
func look_at_point(world_pos: Vector3) -> void:
	_look_target = world_pos
	_has_look = true


## Look along a direction (aim direction from player/bot aim).
func look_at_direction(dir: Vector3) -> void:
	if dir.length() < 0.01:
		return
	_look_dir = dir.normalized()
	_has_look = true
	_look_target = Vector3.INF


func set_aim_target(dir: Vector3) -> void:
	_aim_dir = dir.normalized()
	_has_aim = _aim_dir.length() > 0.01


func clear_look_target() -> void:
	_has_look = false
	_look_target = Vector3.INF


## Shout / callout: mouth opens (jaw + mouth shapes) for the
## duration, cycling the small viseme set so the mouth moves
## instead of hanging open. Callout text is the scripted line
## ("Enemy spotted!", "Reloading!", ...) — FaceAnim only moves
## the mouth; the sound is Sfx / bot.gd's callout path.
func shout(text: String, duration: float = 1.0) -> void:
	_shout_text = text
	_shout_duration = maxf(0.2, duration)
	_shout_timer = _shout_duration
	_viseme_phase = 0.0
	_jaw_target = 0.7


## FACS expression by name: "smile" (AU6+AU12), "worry" (AU1+AU4),
## "wide_eyes" (AU5), "hurt" (jaw clench AU4+AU23), "neutral".
## Weight 0..1, holds until clear_expression() or a new expression.
func set_expression(expr_name: String, weight: float = 1.0) -> void:
	_expression = expr_name
	_expression_target = clampf(weight, 0.0, 1.0)
	if expr_name == "hurt":
		_hurt_timer = 0.4


func clear_expression() -> void:
	_expression = ""
	_expression_target = 0.0


func blink_now() -> void:
	_blinking = true
	_blink_phase = 0.0


func on_hurt() -> void:
	_hurt_timer = 0.4
	set_expression("hurt", 0.8)


## Per-frame driver (also self-ticks in _process when a child node).
func update(delta: float) -> void:
	if _character == null:
		return
	_time += delta
	# --- blink timer (every 2-6 s; fast double-blink when surprised) ---
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blinking = true
		_blink_phase = 0.0
		_blink_timer = randf_range(BLINK_INTERVAL_MIN, BLINK_INTERVAL_MAX)
		if _expression == "wide_eyes":
			_blink_timer *= 0.5
	var blink_amount: float = 0.0
	if _blinking:
		_blink_phase += delta / BLINK_DURATION
		if _blink_phase >= 1.0:
			_blinking = false
			_blink_phase = 0.0
		else:
			blink_amount = sin(_blink_phase * PI)
	# --- shout / visemes ---
	if _shout_timer > 0.0:
		_shout_timer -= delta
		_viseme_phase += delta * 6.0
		var vis: float = 0.5 + 0.5 * sin(_viseme_phase)
		_jaw_target = 0.45 + vis * 0.35
		if _shout_timer <= 0.0:
			_jaw_target = 0.0
			_shout_text = ""
	if _hurt_timer > 0.0:
		_hurt_timer -= delta
		_jaw_target = maxf(_jaw_target, 0.0)
	# --- expression weight blend ---
	_expression_weight = lerpf(_expression_weight, _expression_target, clampf(delta * 6.0, 0.0, 1.0))
	# --- look-at: eyes lead, head follows ---
	var want_yaw: float = 0.0
	var want_pitch: float = 0.0
	if _has_look and _character != null:
		var dir: Vector3 = Vector3.ZERO
		if _look_target != Vector3.INF:
			dir = (_look_target - _character.global_position)
			dir.y = 0.0
			if dir.length() > 0.1:
				dir = dir.normalized()
				var fwd: Vector3 = -_character.global_transform.basis.z
				want_yaw = clampf(fwd.signed_angle_to(dir, Vector3.UP), -1.1, 1.1)
				want_pitch = clampf((_look_target.y - (_character.global_position.y + 1.6)) / maxf(dir.length(), 1.0), -0.5, 0.5)
		elif _look_dir.length() > 0.01:
			var fwd2: Vector3 = -_character.global_transform.basis.z
			want_yaw = clampf(fwd2.signed_angle_to(_look_dir, Vector3.UP), -1.1, 1.1)
	elif _has_aim:
		var fwd3: Vector3 = -_character.global_transform.basis.z
		want_yaw = clampf(fwd3.signed_angle_to(_aim_dir, Vector3.UP), -1.1, 1.1)
	# Eyes snap faster (lead ~0.2 s); head follows slower / smaller.
	_eye_yaw = lerpf(_eye_yaw, want_yaw, clampf(delta * 14.0, 0.0, 1.0))
	_eye_pitch = lerpf(_eye_pitch, want_pitch, clampf(delta * 14.0, 0.0, 1.0))
	_head_yaw = lerpf(_head_yaw, want_yaw * 0.55, clampf(delta * 5.0, 0.0, 1.0))
	_head_pitch = lerpf(_head_pitch, want_pitch * 0.6, clampf(delta * 5.0, 0.0, 1.0))
	# --- jaw blend ---
	_jaw_open = lerpf(_jaw_open, _jaw_target, clampf(delta * 10.0, 0.0, 1.0))
	_write_face(blink_amount)


## Readable face state for tests / debugging.
func get_state() -> Dictionary:
	return {
		"has_blendshapes": has_blendshapes(),
		"has_face_bones": has_face_bones(),
		"head_yaw": _head_yaw,
		"head_pitch": _head_pitch,
		"eye_yaw": _eye_yaw,
		"eye_pitch": _eye_pitch,
		"jaw_open": _jaw_open,
		"shouting": _shout_timer > 0.0,
		"shout_text": _shout_text,
		"expression": _expression,
		"expression_weight": _expression_weight,
		"blinking": _blinking,
	}


func current_viseme() -> String:
	if _shout_timer <= 0.0:
		return "M"
	return VISEMES[int(_viseme_phase) % VISEMES.size()]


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


func _collect_blend_meshes(root: Node) -> void:
	if root is MeshInstance3D:
		var mi: MeshInstance3D = root as MeshInstance3D
		var mesh: Mesh = mi.mesh
		# get_blend_shape_count exists on ArrayMesh (imported GLB
		# meshes), NOT on base Mesh (BoxMesh/SphereMesh primitives)
		# — guard it, or every primitive character throws here.
		if mesh != null and mesh.has_method("get_blend_shape_count") and mesh.get_blend_shape_count() > 0:
			_blend_meshes.append(mi)
			for i in range(mesh.get_blend_shape_count()):
				var bs_name: String = mesh.get_blend_shape_name(i)
				_blend_idx[bs_name] = {"mesh": mi, "index": i}
	for child in root.get_children():
		_collect_blend_meshes(child)


func _set_blendshape(bs_name: String, weight: float) -> void:
	if not _blend_idx.has(bs_name):
		return
	var entry: Dictionary = _blend_idx[bs_name]
	var mi: MeshInstance3D = entry["mesh"]
	if is_instance_valid(mi):
		mi.set_blend_shape_value(int(entry["index"]), clampf(weight, 0.0, 1.0))


func _write_face(blink_amount: float) -> void:
	# --- blendshapes (when present) ---
	_set_blendshape(BS_JAW_OPEN, _jaw_open)
	_set_blendshape(BS_MOUTH_OPEN, _jaw_open * 0.8)
	_set_blendshape(BS_MOUTH_CLOSE, 1.0 - _jaw_open if _shout_timer <= 0.0 else 0.0)
	_set_blendshape(BS_BLINK_L, blink_amount)
	_set_blendshape(BS_BLINK_R, blink_amount)
	match _expression:
		"smile":
			_set_blendshape(BS_SMILE_L, _expression_weight)
			_set_blendshape(BS_SMILE_R, _expression_weight)
			_set_blendshape(BS_CHEEK_RAISE_L, _expression_weight * 0.7)
			_set_blendshape(BS_CHEEK_RAISE_R, _expression_weight * 0.7)
		"worry":
			_set_blendshape(BS_BROW_INNER_UP, _expression_weight)
		"wide_eyes":
			_set_blendshape(BS_EYE_WIDE_L, _expression_weight)
			_set_blendshape(BS_EYE_WIDE_R, _expression_weight)
		"hurt":
			_set_blendshape(BS_BROW_DOWN_L, _expression_weight)
			_set_blendshape(BS_BROW_DOWN_R, _expression_weight)
			_set_blendshape(BS_JAW_FWD, _expression_weight * 0.4)
	# --- bones (skeleton path) ---
	if _skeleton != null:
		_write_bone("head", Vector3(_head_pitch, _head_yaw, 0))
		_write_bone("neck", Vector3(_head_pitch * 0.4, _head_yaw * 0.4, 0))
		_write_bone("jaw", Vector3(_jaw_open * 0.5, 0, 0))
		_write_bone("eye_L", Vector3(_eye_pitch, _eye_yaw, 0))
		_write_bone("eye_R", Vector3(_eye_pitch, _eye_yaw, 0))
	# --- primitive fallback: rotate the Head mesh, nudge the eyes ---
	if _head_node != null and _skeleton == null:
		_head_node.rotation = Vector3(_head_pitch, _head_yaw, 0)
	# Eye meshes: scale Y to 0.1 while blinking (cheap eyelid).
	for eye in [_eye_l_node, _eye_r_node]:
		if eye is MeshInstance3D:
			var s: Vector3 = (eye as MeshInstance3D).scale
			(eye as MeshInstance3D).scale = Vector3(s.x, maxf(0.1, 1.0 - blink_amount * 0.9), s.z)
			# Look direction: shift both eye meshes a few cm toward the
			# look target (same direction for both eyes).
			var base_x: float = 0.09 if eye == _eye_r_node else -0.09
			(eye as MeshInstance3D).position.x = base_x + clampf(_eye_yaw * 0.03, -0.03, 0.03)


func _write_bone(bone_name: String, euler: Vector3) -> void:
	if _skeleton == null or not _bone_idx.has(bone_name):
		return
	var idx: int = int(_bone_idx[bone_name])
	var rest: Quaternion = _rest_rot.get(bone_name, Quaternion.IDENTITY)
	_skeleton.set_bone_pose_rotation(idx, rest * Quaternion.from_euler(euler))
