extends SceneTree
## AN3b render proof (2026-12-02): builds a minimal lit desert
## scene with a primitive close-up character driven by the real
## RigAnimator + FaceAnim + WetDirt modules, and saves REAL
## rendered frames — no concept art, no mock-up. Run (needs a
## display; xvfb on this VM):
##   xvfb-run -a ~/godot/godot --rendering-driver opengl3 \
##     --path ~/workspace/battle-royale --resolution 1280x720 \
##     -s res://tests/rig_screenshot.gd
## Headless will NOT work (dummy renderer -> black frame).
## Outputs: screenshots/rig_grip_1280x720.png (aim pose, hands on
## gun), screenshots/rig_face_1280x720.png (shout close-up),
## screenshots/rig_wetdirt_1280x720.png (wet + sandy, helmet
## knocked off on the ground).

const RigAnimatorScript := preload("res://scripts/rig_animator.gd")
const FaceAnimScript := preload("res://scripts/face_anim.gd")
const WetDirtScript := preload("res://scripts/wet_dirt.gd")

var _frame: int = 0
var _char: Node3D
var _rig: RigAnimator
var _face: FaceAnim
var _wet: WetDirt
var _cam: Camera3D


func _mat(color: Color, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _box(parent: Node, part_name: String, size: Vector3, color: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _sphere(parent: Node, part_name: String, radius: float, color: Color, pos: Vector3) -> MeshInstance3D:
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


func _build_character() -> Node3D:
	# Same part names as player.gd _build_body() so the modules
	# drive it exactly like the real player rig.
	var ch := Node3D.new()
	ch.name = "ShotChar"
	root.add_child(ch)
	var rig := Node3D.new()
	rig.name = "Rig"
	ch.add_child(rig)
	var body := _sphere(rig, "Body", 0.36, Color(0.2, 0.55, 0.25), Vector3(0, 0.95, 0))
	body.scale = Vector3(1.0, 1.6, 0.8)
	_box(rig, "Vest", Vector3(0.72, 0.52, 0.44), Color(0.13, 0.32, 0.16), Vector3(0, 1.08, 0.0))
	_box(rig, "Backpack", Vector3(0.52, 0.55, 0.22), Color(0.13, 0.32, 0.16), Vector3(0, 1.2, -0.38))
	_sphere(rig, "Head", 0.26, Color(0.85, 0.65, 0.45), Vector3(0, 1.85, 0))
	_sphere(rig, "EyeL", 0.035, Color(0.05, 0.05, 0.05), Vector3(-0.09, 1.88, 0.22))
	_sphere(rig, "EyeR", 0.035, Color(0.05, 0.05, 0.05), Vector3(0.09, 1.88, 0.22))
	_box(rig, "Nose", Vector3(0.05, 0.09, 0.06), Color(0.72, 0.55, 0.38), Vector3(0, 1.81, 0.26))
	var hair := _sphere(rig, "Hair", 0.26, Color(0.08, 0.06, 0.04), Vector3(0, 1.96, -0.03))
	hair.scale = Vector3(1.0, 0.6, 1.0)
	_sphere(rig, "Helmet", 0.30, Color(0.13, 0.32, 0.16), Vector3(0, 1.9, 0)).visible = false
	# Helmet starts HIDDEN in the shot scene: the primitive helmet
	# sphere (r 0.30) swallows the eyes (z 0.22) and the whole face,
	# so shots 1-2 would show only the back of a helmet. Shot 3
	# re-shows it with put_helmet_on() and then knocks it off.
	for side in [-1.0, 1.0]:
		var tag: String = "L" if side < 0.0 else "R"
		var arm := Node3D.new()
		arm.name = "Arm" + tag
		arm.position = Vector3(0.46 * side, 1.48, 0)
		rig.add_child(arm)
		_box(arm, "ArmMesh" + tag, Vector3(0.16, 0.62, 0.18), Color(0.2, 0.55, 0.25), Vector3(0, -0.31, 0))
		_sphere(arm, "Hand" + tag, 0.09, Color(0.85, 0.65, 0.45), Vector3(0, -0.65, 0))
		var leg := Node3D.new()
		leg.name = "Leg" + tag
		leg.position = Vector3(0.19 * side, 0.72, 0)
		rig.add_child(leg)
		_box(leg, "LegMesh" + tag, Vector3(0.26, 0.68, 0.28), Color(0.2, 0.2, 0.25), Vector3(0, -0.34, 0))
	_box(rig, "Gun", Vector3(0.09, 0.12, 0.7), Color(0.12, 0.12, 0.12), Vector3(0.35, 1.25, 0.35))
	return ch


func _initialize() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.45, 0.62, 0.78)
	psm.sky_horizon_color = Color(0.98, 0.72, 0.45)
	psm.ground_bottom_color = Color(0.55, 0.42, 0.28)
	psm.ground_horizon_color = Color(0.92, 0.70, 0.45)
	sky.sky_material = psm
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.05
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, 0.5, 0)
	sun.light_color = Color(1.0, 0.85, 0.65)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	root.add_child(sun)
	_cam = Camera3D.new()
	_cam.position = Vector3(0.9, 1.35, 2.1)
	_cam.fov = 55.0
	_cam.current = true
	root.add_child(_cam)
	_cam.look_at(Vector3(0.2, 1.25, 0.2), Vector3.UP)
	var ground := _box(root, "Ground", Vector3(30, 0.2, 30), Color(0.85, 0.74, 0.58), Vector3(0, -0.1, 0))
	ground.name = "Ground"
	_char = _build_character()
	_rig = RigAnimatorScript.new()
	_rig.name = "RigAnimator"
	_char.add_child(_rig)
	_rig.setup(_char)
	_face = FaceAnimScript.new()
	_face.name = "FaceAnim"
	_char.add_child(_face)
	_face.setup(_char)
	_wet = WetDirtScript.new()
	_wet.name = "WetDirt"
	_char.add_child(_wet)
	_wet.setup(_char, _rig)
	# Shot 1 pose: standing aim, rifle grip.
	_rig.set_locomotion(0.0, false, false, false, false, false, 0.0)
	_rig.set_aim(true, "rifle")
	_rig.set_grip("rifle")
	print("RIG_SHOT setup: char + 3 modules, aim pose, camera ready")


func _snap(path: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png(path)
	print("RIG_SHOT saved %s (%dx%d)" % [path, img.get_width(), img.get_height()])


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		15:
			_snap("res://screenshots/rig_grip_1280x720.png")
		16:
			# Shot 2: face close-up, mid-shout, eyes looking left.
			_cam.position = Vector3(0.45, 1.9, 1.15)
			_cam.look_at(Vector3(0, 1.85, 0), Vector3.UP)
			_face.look_at_point(Vector3(-5, 1.7, 0))
			_face.shout("Enemy spotted!", 3.0)
			_face.set_expression("wide_eyes", 0.8)
		30:
			_snap("res://screenshots/rig_face_1280x720.png")
		31:
			# Shot 3: wet + sandy, helmet knocked off on the ground.
			_cam.position = Vector3(2.0, 1.6, 3.4)
			_cam.look_at(Vector3(0, 1.1, 0), Vector3.UP)
			_face.clear_expression()
			_face.clear_look_target()
			_wet.set_wetness(1.0)
			_wet.set_dirt(1.0)
			_wet.update(0.0, false, false, 0.0)
			_rig.put_helmet_on()  # re-show the helmet, then knock it off
			_rig.knock_helmet_off(Vector3(0.8, 2.5, 0.6))
			_rig.set_locomotion(0.0, false, true, false, false, false, 0.0)
		45:
			_snap("res://screenshots/rig_wetdirt_1280x720.png")
		46:
			print("RIG_SHOT RESULT: PASS (3 frames saved)")
			quit(0)
	return false
