extends SceneTree
## Headless proof for AN3b: scripts/rig_animator.gd,
## scripts/face_anim.gd, scripts/wet_dirt.gd. Run:
##   ~/godot/godot --headless --path ~/workspace/battle-royale \
##     -s res://tests/rig_test.gd
## Exit 0 = PASS, 1 = FAIL. Prints RIG_TEST lines for the report.
## One case per frame (mirrors tests/blood_test.gd). The rig
## modules are driven directly (not added to the tree) so their
## _process does not double-drive the manual update() calls.
## NOTE: rig-spec.md §8 names this file tests/test_anim_an3.gd;
## it lives here as tests/rig_test.gd (the test_anim_an3 name
## was already taken by the spec's own reference — same suite).

const RigAnimatorScript := preload("res://scripts/rig_animator.gd")
const FaceAnimScript := preload("res://scripts/face_anim.gd")
const WetDirtScript := preload("res://scripts/wet_dirt.gd")

var _frame: int = 0
var _results: Dictionary = {}
var _skel_char: Node3D
var _skel: Skeleton3D
var _prim_char: Node3D
var _rig: RigAnimator
var _face: FaceAnim
var _wet: WetDirt


func _bone_angle(bone_name: String) -> float:
	var idx: int = _skel.find_bone(bone_name)
	if idx < 0:
		return -999.0
	var q: Quaternion = _skel.get_bone_pose_rotation(idx)
	return 2.0 * acos(clampf(q.w, -1.0, 1.0))


func _check(name: String, ok: bool, detail: String) -> void:
	_results[name] = ok
	print("RIG_TEST %s: %s -- %s" % [name, "PASS" if ok else "FAIL", detail])


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	return m


func _add_bone(skel: Skeleton3D, bone_name: String, parent_name: String) -> void:
	var idx: int = skel.add_bone(bone_name)
	if parent_name != "":
		skel.set_bone_parent(idx, skel.find_bone(parent_name))


func _build_skeleton_character() -> Node3D:
	var ch := Node3D.new()
	ch.name = "SkelChar"
	root.add_child(ch)
	var skel := Skeleton3D.new()
	skel.name = "Skeleton3D"
	ch.add_child(skel)
	_add_bone(skel, "root", "")
	_add_bone(skel, "hips", "root")
	_add_bone(skel, "spine_1", "hips")
	_add_bone(skel, "spine_2", "spine_1")
	_add_bone(skel, "chest", "spine_2")
	_add_bone(skel, "neck", "chest")
	_add_bone(skel, "head", "neck")
	_add_bone(skel, "jaw", "head")
	_add_bone(skel, "eye_L", "head")
	_add_bone(skel, "eye_R", "head")
	for i in range(1, 6):
		_add_bone(skel, "hair_%d" % i, "head" if i == 1 else "hair_%d" % (i - 1))
	for s in ["L", "R"]:
		_add_bone(skel, "shoulder_" + s, "chest")
		_add_bone(skel, "upper_arm_" + s, "shoulder_" + s)
		_add_bone(skel, "forearm_" + s, "upper_arm_" + s)
		_add_bone(skel, "hand_" + s, "forearm_" + s)
		for f in ["thumb", "index", "middle", "ring", "pinky"]:
			var segs: int = 2 if f == "thumb" else 3
			for j in range(1, segs + 1):
				var parent: String = "hand_" + s if j == 1 else "finger_%s_%s_%d" % [f, s, j - 1]
				_add_bone(skel, "finger_%s_%s_%d" % [f, s, j], parent)
		_add_bone(skel, "thigh_" + s, "hips")
		_add_bone(skel, "shin_" + s, "thigh_" + s)
		_add_bone(skel, "foot_" + s, "shin_" + s)
		_add_bone(skel, "toes_" + s, "foot_" + s)
	_skel = skel
	return ch


func _box_part(parent: Node, part_name: String, size: Vector3, color: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _sphere_part(parent: Node, part_name: String, radius: float, color: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_primitive_character() -> Node3D:
	# Mirrors player.gd _build_body() names (Rig, ArmL/R, LegL/R,
	# Head, EyeL/R, Hair, Helmet, Gun, Backpack, Vest, Body).
	var ch := Node3D.new()
	ch.name = "PrimChar"
	root.add_child(ch)
	var rig := Node3D.new()
	rig.name = "Rig"
	ch.add_child(rig)
	_sphere_part(rig, "Body", 0.36, Color(0.2, 0.55, 0.25), Vector3(0, 0.95, 0))
	_box_part(rig, "Vest", Vector3(0.72, 0.52, 0.44), Color(0.13, 0.32, 0.16), Vector3(0, 1.08, 0))
	_box_part(rig, "Backpack", Vector3(0.52, 0.55, 0.22), Color(0.13, 0.32, 0.16), Vector3(0, 1.2, -0.38))
	_sphere_part(rig, "Head", 0.26, Color(0.85, 0.65, 0.45), Vector3(0, 1.85, 0))
	_sphere_part(rig, "EyeL", 0.035, Color(0.05, 0.05, 0.05), Vector3(-0.09, 1.88, 0.22))
	_sphere_part(rig, "EyeR", 0.035, Color(0.05, 0.05, 0.05), Vector3(0.09, 1.88, 0.22))
	_sphere_part(rig, "Hair", 0.26, Color(0.08, 0.06, 0.04), Vector3(0, 1.96, -0.03))
	_sphere_part(rig, "Helmet", 0.30, Color(0.13, 0.32, 0.16), Vector3(0, 1.9, 0))
	for side in [-1.0, 1.0]:
		var tag: String = "L" if side < 0.0 else "R"
		var arm := Node3D.new()
		arm.name = "Arm" + tag
		arm.position = Vector3(0.46 * side, 1.48, 0)
		rig.add_child(arm)
		_box_part(arm, "ArmMesh" + tag, Vector3(0.16, 0.62, 0.18), Color(0.2, 0.55, 0.25), Vector3(0, -0.31, 0))
		var leg := Node3D.new()
		leg.name = "Leg" + tag
		leg.position = Vector3(0.19 * side, 0.72, 0)
		rig.add_child(leg)
		_box_part(leg, "LegMesh" + tag, Vector3(0.26, 0.68, 0.28), Color(0.2, 0.2, 0.25), Vector3(0, -0.34, 0))
	_box_part(rig, "Gun", Vector3(0.09, 0.12, 0.7), Color(0.12, 0.12, 0.12), Vector3(0.35, 1.25, 0.35))
	return ch


func _initialize() -> void:
	_skel_char = _build_skeleton_character()
	_prim_char = _build_primitive_character()
	_rig = RigAnimatorScript.new()
	_face = FaceAnimScript.new()
	_wet = WetDirtScript.new()
	print("RIG_TEST setup: skeleton char bones=%d, primitive char built" % _skel.get_bone_count())


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		5:
			var ok: bool = _rig.setup(_skel_char)
			_check("skeleton_setup", ok and _rig.has_skeleton() and _rig.missing_bones().is_empty(),
				"setup=%s has_skeleton=%s missing=%s" % [ok, _rig.has_skeleton(), _rig.missing_bones()])
		6:
			_rig.set_grip("rifle")
			_check("grip_rifle", is_equal_approx(_rig.get_finger_curl("index_R"), 0.10) and is_equal_approx(_rig.get_finger_curl("middle_L"), 0.85),
				"index_R=%.2f middle_L=%.2f" % [_rig.get_finger_curl("index_R"), _rig.get_finger_curl("middle_L")])
		7:
			_rig.on_fire()
			var ang: float = _bone_angle("finger_index_R_2")
			_check("trigger_pull", is_equal_approx(_rig.get_finger_curl("index_R"), 0.55) and ang > 0.3,
				"index_R=%.2f bone_angle=%.2f rad" % [_rig.get_finger_curl("index_R"), ang])
		8:
			_rig.start_reload("rifle", 1.8)
			_rig.update(0.9)  # progress 0.5: mag out, left fingers open
			_check("reload_mid", _rig.is_reloading() and is_equal_approx(_rig.reload_progress(), 0.5) and _rig.get_finger_curl("middle_L") < 0.2,
				"progress=%.2f middle_L=%.2f" % [_rig.reload_progress(), _rig.get_finger_curl("middle_L")])
		9:
			_rig.update(0.9)  # progress 1.0: done, grip restored
			_check("reload_done", (not _rig.is_reloading()) and is_equal_approx(_rig.reload_progress(), 1.0) and _rig.get_finger_curl("middle_L") > 0.8,
				"reloading=%s progress=%.2f middle_L=%.2f" % [_rig.is_reloading(), _rig.reload_progress(), _rig.get_finger_curl("middle_L")])
		10:
			_rig.set_locomotion(9.5, true, false, false, false, false, 0.0)
			var max_thigh: float = 0.0
			for i in range(20):
				_rig.update(0.05)
				max_thigh = maxf(max_thigh, absf(_bone_angle("thigh_L")))
			_check("sprint_stride", max_thigh > 0.2,
				"max thigh_L bone angle=%.2f rad over 20 updates" % max_thigh)
		11:
			_rig.set_locomotion(0.0, false, true, false, false, false, 0.0)
			for i in range(20):
				_rig.update(0.05)
			var sum: Dictionary = _rig.get_pose_summary()
			_check("crouch_drop", float(sum["hips_offset"]) < -0.2,
				"hips_offset=%.3f (crouch target -0.28)" % float(sum["hips_offset"]))
		12:
			var okf: bool = _face.setup(_skel_char)
			_face.look_at_point(Vector3(-5, 1.6, 0))
			for i in range(30):
				_face.update(0.1)
			var st: Dictionary = _face.get_state()
			_check("face_look_left", okf and absf(float(st["head_yaw"])) > 0.1 and absf(float(st["eye_yaw"])) > 0.1,
				"head_yaw=%.2f eye_yaw=%.2f (eyes lead head)" % [float(st["head_yaw"]), float(st["eye_yaw"])])
		13:
			_face.shout("Enemy spotted!", 1.0)
			for i in range(10):
				_face.update(0.1)
			var st2: Dictionary = _face.get_state()
			_face.set_expression("smile", 1.0)
			for i in range(10):
				_face.update(0.1)
			var st3: Dictionary = _face.get_state()
			_check("face_shout_smile", float(st2["jaw_open"]) > 0.3 and bool(st2["shouting"]) and float(st3["expression_weight"]) > 0.5,
				"jaw_open=%.2f shouting=%s smile_weight=%.2f" % [float(st2["jaw_open"]), bool(st2["shouting"]), float(st3["expression_weight"])])
		14:
			var okw: bool = _wet.setup(_prim_char, _rig)
			var base: Color = _wet.get_part_color("Body")
			_wet.set_wetness(1.0)
			_wet.update(0.0, false, false, 0.0)
			var wet_c: Color = _wet.get_part_color("Body")
			_wet.set_dirt(1.0)
			_wet.update(0.0, false, false, 0.0)
			var dirty_c: Color = _wet.get_part_color("Body")
			_check("wet_dirt_materials", okw and wet_c.r < base.r * 0.7 and dirty_c.r > 0.4,
				"tracked=%d base_r=%.2f wet_r=%.2f dirty_r=%.2f" % [_wet.get_state()["materials_tracked"], base.r, wet_c.r, dirty_c.r])
		15:
			_wet.set_wetness(1.0)
			_wet.set_dirt(1.0)
			_wet.update(45.0, false, true, 0.0)  # 45 s sun/heat -> dry
			var dried: bool = _wet.wetness < 0.05
			_wet.wash_off()
			_check("dry_and_wash", dried and _wet.dirt == 0.0,
				"wetness after 45 s heat=%.3f dirt after wash=%.2f" % [_wet.wetness, _wet.dirt])
		16:
			var rig2: RigAnimator = RigAnimatorScript.new()
			var okp: bool = rig2.setup(_prim_char)
			rig2.set_locomotion(6.0, false, false, false, false, false, 0.0)
			var leg_l: Node3D = _prim_char.get_node("Rig/LegL") as Node3D
			var max_leg: float = 0.0
			for i in range(20):
				rig2.update(0.05)
				max_leg = maxf(max_leg, absf(leg_l.rotation.x))
			_check("primitive_path", okp and rig2.has_primitive_rig() and not rig2.has_skeleton() and max_leg > 0.15,
				"setup=%s max LegL rot=%.2f rad" % [okp, max_leg])
		17:
			var rig3: RigAnimator = RigAnimatorScript.new()
			rig3.setup(_prim_char)
			var dropped: Node = rig3.knock_helmet_off(Vector3(0, 2.5, 0))
			var helmet: Node3D = _prim_char.get_node("Rig/Helmet") as Node3D
			var knocked: bool = dropped != null and not rig3.has_helmet() and not helmet.visible and dropped.is_in_group("helmet_pickup")
			rig3.put_helmet_on()
			_check("helmet_knockoff", knocked and rig3.has_helmet() and helmet.visible,
				"dropped=%s in_group=%s restored=%s" % [dropped != null, dropped.is_in_group("helmet_pickup") if dropped != null else false, rig3.has_helmet()])
		18:
			var failed: Array = []
			for k in _results.keys():
				if _results[k] is bool and not bool(_results[k]):
					failed.append(k)
			if failed.is_empty():
				print("RIG_TEST RESULT: PASS (all %d checks passed)" % _results.size())
				quit(0)
			else:
				print("RIG_TEST RESULT: FAIL failed=%s" % [failed])
				quit(1)
	return false
