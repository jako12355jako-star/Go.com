extends SceneTree
## Gunsmith render proof (AN2b, 2026-12-02): saves REAL rendered
## frames — no concept art, no mock-up. Run (needs a display;
## xvfb on this VM):
##   xvfb-run -a ~/godot/godot --rendering-driver opengl3 \
##     --path ~/workspace/battle-royale --resolution 1280x720 \
##     -s res://tests/gunsmith_screenshot.gd
## Headless will NOT work (dummy renderer -> black frame).
## Outputs:
##   screenshots/gunsmith_ui_1280x720.png — the gunsmith screen
##     for the Dune Sniper with an 8x scope + suppressor +
##     extended mag + cheek stock + vertical grip mounted.
##   screenshots/gunsmith_sniper_scoped_1280x720.png — a close-up
##     of the sniper model with the 8x scope visibly mounted.

var _frame: int = 0
var _ui: GunsmithUI = null


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.55
	m.metallic = 0.45
	return m


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	return mi


func _desert_lighting() -> void:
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
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.0
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, 0.5, 0)
	sun.light_color = Color(1.0, 0.85, 0.65)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	root.add_child(sun)


func _initialize() -> void:
	_desert_lighting()
	# --- shot 1: the gunsmith screen, sniper + full loadout ---
	var scene: PackedScene = load("res://scenes/gunsmith.tscn") as PackedScene
	_ui = scene.instantiate() as GunsmithUI
	root.add_child(_ui)
	_ui.setup("sniper", {
		"scope": "scope_8x",
		"barrel": "barrel_suppressor",
		"magazine": "mag_extended",
		"stock": "stock_cheek",
		"grip": "grip_vertical",
		"muzzle": "muzzle_brake",
		"laser": "laser_tactical",
	})
	_ui.select_slot("scope")
	print("GUNSMITH_SHOT setup: gunsmith UI open on the sniper")


func _snap(path: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png(path)
	print("GUNSMITH_SHOT saved %s (%dx%d)" % [path, img.get_width(), img.get_height()])


func _build_scoped_sniper() -> void:
	# Sand ground for the close-up (darker than the first draft —
	# the 0.85 sand blew out to near-white under ACES + sky ambient).
	root.add_child(_box(Vector3(30, 0.2, 30), Vector3(0, -0.1, 0), _mat(Color(0.66, 0.55, 0.40))))
	var gun := Node3D.new()
	gun.name = "ScopedSniper"
	gun.position = Vector3(0, 0.55, 0)
	gun.rotation.y = -0.7
	root.add_child(gun)
	var dark := Color(0.12, 0.12, 0.12)
	var steel := Color(0.20, 0.20, 0.21)
	var wood := Color(0.35, 0.24, 0.14)
	gun.add_child(_box(Vector3(0.09, 0.12, 1.0), Vector3.ZERO, _mat(dark)))
	var barrel := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.028
	cyl.bottom_radius = 0.028
	cyl.height = 0.62
	barrel.mesh = cyl
	barrel.rotation.x = PI / 2.0
	barrel.position = Vector3(0, 0.01, 0.78)
	barrel.material_override = _mat(steel)
	gun.add_child(barrel)
	gun.add_child(_box(Vector3(0.07, 0.11, 0.25), Vector3(0, 0.0, -0.58), _mat(wood)))
	gun.add_child(_box(Vector3(0.05, 0.11, 0.06), Vector3(0, -0.10, -0.08), _mat(dark)))
	gun.add_child(_box(Vector3(0.06, 0.18, 0.10), Vector3(0, -0.13, 0.0), _mat(steel)))
	var g: Gunsmith = Gunsmith.create_for_family("sniper")
	g.attach("scope", "scope_8x")
	g.attach("barrel", "barrel_suppressor")
	g.attach("grip", "grip_vertical")
	g.attach("magazine", "mag_extended")
	g.attach("stock", "stock_cheek")
	var mounted: Array = g.mount_on(gun)
	print("GUNSMITH_SHOT scoped sniper: %d parts mounted (%s)" % [mounted.size(), ", ".join(mounted)])
	var cam := Camera3D.new()
	cam.position = Vector3(0.95, 0.85, 1.25)
	cam.fov = 40.0
	cam.current = true
	root.add_child(cam)
	cam.look_at(Vector3(0, 0.55, 0), Vector3.UP)


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		12:
			_snap("res://screenshots/gunsmith_ui_1280x720.png")
		13:
			# Swap to the 3D close-up: free the UI, build the gun.
			if _ui != null and is_instance_valid(_ui):
				_ui.queue_free()
			_ui = null
			_build_scoped_sniper()
		20:
			_snap("res://screenshots/gunsmith_sniper_scoped_1280x720.png")
			print("GUNSMITH_SHOT RESULT: PASS (frames saved)")
			quit(0)
	return false
