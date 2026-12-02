extends SceneTree
## F3 render proof (2026-12-02): builds a minimal lit desert
## scene, fires one real rifle hit through
## Blood.spawn_blood_on() plus one heavy rocket hit on the
## ground, and saves REAL rendered frames — no concept art, no
## mock-up. Run (needs a display; xvfb on this VM):
##   xvfb-run -a ~/godot/godot --path ~/workspace/battle-royale \
##     -s res://tests/blood_screenshot.gd
## Headless will NOT work (dummy renderer -> black frame).
## Outputs: screenshots/blood_f3_burst.png (spray mid-burst)
## and screenshots/blood_f3_settled.png (decals + body stain).

class DummyVictim extends Node3D:
	var kind: String = "adult"
	func can_be_harmed() -> bool:
		return true

var _frame: int = 0
var _victim: DummyVictim


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	return mi


func _initialize() -> void:
	# Warm late-afternoon desert sky (matches the target images).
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
	var cam := Camera3D.new()
	cam.position = Vector3(3.6, 2.1, 5.2)
	cam.fov = 55.0
	cam.current = true
	root.add_child(cam)
	# look_at AFTER add_child (calling it before errors and the
	# camera keeps its default -Z facing, misframing the shot).
	cam.look_at(Vector3(-0.3, 1.0, 0), Vector3.UP)
	# Sand ground (visual + collider for the decal raycast).
	var ground_mi := _box(Vector3(30, 0.2, 30), Vector3(0, -0.1, 0), _mat(Color(0.85, 0.74, 0.58)))
	root.add_child(ground_mi)
	var ground := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(30, 0.2, 30)
	col.shape = shape
	col.position = Vector3(0, -0.1, 0)
	ground.add_child(col)
	root.add_child(ground)
	# Dummy victim: simple standing figure (torso/legs/head).
	_victim = DummyVictim.new()
	_victim.name = "Victim"
	_victim.add_child(_box(Vector3(0.7, 1.0, 0.4), Vector3(0, 1.05, 0), _mat(Color(0.25, 0.35, 0.2))))
	_victim.add_child(_box(Vector3(0.28, 0.8, 0.3), Vector3(-0.18, 0.4, 0), _mat(Color(0.2, 0.2, 0.25))))
	_victim.add_child(_box(Vector3(0.28, 0.8, 0.3), Vector3(0.18, 0.4, 0), _mat(Color(0.2, 0.2, 0.25))))
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.24
	sm.height = 0.48
	head.mesh = sm
	head.material_override = _mat(Color(0.85, 0.65, 0.45))
	head.position = Vector3(0, 1.78, 0)
	_victim.add_child(head)
	root.add_child(_victim)
	Blood.set_test_blood_level("High")
	print("BLOOD_SHOT setup: camera + sun + sand + victim ready")


func _snap(path: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png(path)
	print("BLOOD_SHOT saved %s (%dx%d)" % [path, img.get_width(), img.get_height()])


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		5:
			# Rifle hit on the victim (spray + decal + stain).
			# Spray direction AWAY from the camera (camera sits
			# at +x/+z): particles must fly away from the lens,
			# not through it — the first capture had the camera
			# in the spray path and the burst filled the frame.
			Blood.spawn_blood_on(_victim, Vector3(0.25, 1.25, 0.25), Vector3(-0.3, 0, -1).normalized(), 25.0, "adult")
			# Heavy rocket hit on the ground nearby (pool + satellite decal).
			Blood.spawn_blood(Vector3(-1.3, 1.0, -0.6), Vector3(0, 0, -1), 80.0, "adult")
			var n_stains: int = 0
			for c in _victim.get_children():
				if c.is_in_group("blood_stain"):
					n_stains += 1
			print("BLOOD_SHOT hits fired: sprays=%d decals=%d stains=%d" % [Blood.spray_count(), Blood.decal_count(), n_stains])
		7:
			_snap("res://screenshots/blood_f3_burst.png")
		16:
			_snap("res://screenshots/blood_f3_settled.png")
		17:
			Blood.set_test_blood_level("")
			print("BLOOD_SHOT RESULT: PASS (frames saved)")
			quit(0)
	return false
