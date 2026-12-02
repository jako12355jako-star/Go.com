extends SceneTree
## Primitive-rig pose demo (AN1b, 2026-12-02). Run under Xvfb:
##   xvfb-run -a ~/godot/godot --rendering-driver opengl3 \
##     --path ~/workspace/battle-royale --resolution 1280x720 \
##     -s res://tests/animation_pose_demo.gd
## Outputs (1280x720): screenshots/anim_demo_rifle_aim.png,
## anim_demo_rifle_reload.png, anim_demo_shotgun_reload.png,
## anim_demo_rocket_aim.png, anim_demo_knife_slash.png.
##
## WHY A DEMO RIG: INT1 landed the real GLB soldier in
## player.gd:_build_body() (2026-12-02), which retires the
## primitive ArmL/ArmR/Gun pivots the AnimationController writes
## — the in-game character's arm/gun poses now need AN3b's
## RigAnimator driving the GLB's Bip01 bones (pending; the
## controller forwards every pose to it via guarded dispatch).
## This demo builds the SAME primitive rig layout player.gd used
## (Rig + ArmL/ArmR pivots + Gun + Head, same positions) and
## drives it with the real AnimationController + WeaponAnims, so
## the per-family poses are visible and comparable. It proves the
## pose DATA (distinct aim/reload/melee poses per family); it is
## NOT the in-game character — the in-game GLB shots are in
## tests/animation_screenshot.gd.

class FakePlayer extends Node3D:
	var _parts: Dictionary = {}
	var _rig: Node3D = null
	var _gun_mesh: MeshInstance3D = null
	var _muzzle: MeshInstance3D = null
	var _head_mesh: MeshInstance3D = null

var _frame: int = 0
var _fake: FakePlayer = null
var _anim: AnimationController = null
var _cam: Camera3D = null


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _sphere(radius: float, pos: Vector3, mat: Material, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_fake_rig() -> void:
	_fake = FakePlayer.new()
	_fake.name = "DemoRig"
	root.add_child(_fake)
	var rig := Node3D.new()
	rig.name = "Rig"
	_fake.add_child(rig)
	_fake._rig = rig
	var parts: Dictionary = {}
	# Torso + vest + head (same layout as player.gd primitive).
	var body := MeshInstance3D.new()
	body.name = "Body"
	var cap := CapsuleMesh.new()
	cap.radius = 0.36
	cap.height = 1.5
	body.mesh = cap
	body.material_override = _mat(Color(0.75, 0.3, 0.15))
	body.position = Vector3(0, 0.95, 0)
	rig.add_child(body)
	parts["Body"] = body
	_box(Vector3(0.72, 0.52, 0.44), Vector3(0, 1.08, 0), _mat(Color(0.22, 0.18, 0.14)), rig)
	var head := _sphere(0.26, Vector3(0, 1.85, 0), _mat(Color(0.65, 0.45, 0.3)), rig)
	head.name = "Head"
	parts["Head"] = head
	_fake._head_mesh = head
	# Arms on shoulder pivots, legs on hip pivots (player.gd layout).
	for side in [-1.0, 1.0]:
		var tag: String = "L" if side < 0.0 else "R"
		var arm := Node3D.new()
		arm.name = "Arm" + tag
		arm.position = Vector3(0.46 * side, 1.48, 0)
		rig.add_child(arm)
		parts["Arm" + tag] = arm
		_box(Vector3(0.16, 0.62, 0.18), Vector3(0, -0.31, 0), _mat(Color(0.75, 0.3, 0.15)), arm)
		_sphere(0.09, Vector3(0, -0.65, 0), _mat(Color(0.65, 0.45, 0.3)), arm)
		var leg := Node3D.new()
		leg.name = "Leg" + tag
		leg.position = Vector3(0.19 * side, 0.72, 0)
		rig.add_child(leg)
		parts["Leg" + tag] = leg
		_box(Vector3(0.26, 0.68, 0.28), Vector3(0, -0.34, 0), _mat(Color(0.35, 0.3, 0.2)), leg)
	# Gun box + muzzle flash (player.gd layout).
	var gun := MeshInstance3D.new()
	gun.name = "Gun"
	var gb := BoxMesh.new()
	gb.size = Vector3(0.09, 0.12, 0.7)
	gun.mesh = gb
	gun.material_override = _mat(Color(0.12, 0.12, 0.12))
	gun.position = Vector3(0.35, 1.25, 0.35)
	rig.add_child(gun)
	parts["Gun"] = gun
	_fake._gun_mesh = gun
	var muzzle := MeshInstance3D.new()
	muzzle.name = "MuzzleFlash"
	var fs := SphereMesh.new()
	fs.radius = 0.14
	fs.height = 0.28
	muzzle.mesh = fs
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.8, 0.2)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.7, 0.1)
	fm.emission_energy_multiplier = 4.0
	muzzle.material_override = fm
	muzzle.position = Vector3(0.35, 1.25, 0.75)
	muzzle.visible = false
	rig.add_child(muzzle)
	parts["MuzzleFlash"] = muzzle
	_fake._muzzle = muzzle
	_fake._parts = parts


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
	_box(Vector3(30, 0.2, 30), Vector3(0, -0.1, 0), _mat(Color(0.68, 0.55, 0.38)), root)
	_cam = Camera3D.new()
	_cam.position = Vector3(2.2, 1.9, 4.4)
	_cam.fov = 55.0
	_cam.current = true
	root.add_child(_cam)
	_cam.look_at(Vector3(-0.2, 1.1, 0), Vector3.UP)
	_build_fake_rig()
	# Three-quarter BACK view: the rig faces -Z, the camera sits
	# at +Z, so a small 0.6 rad turn shows the back-right angle —
	# the aim/reload poses read clearly from behind (arms and gun
	# forward of the body) without foreshortening the gun the way
	# a front view does. (A 2.6 rad front turn was tried: the gun
	# foreshortens and the composition collapses to one side.)
	_fake.rotation.y = 0.6
	_anim = AnimationController.new()
	_anim.setup(_fake)
	print("ANIM_DEMO setup ready")


func _snap(path: String) -> void:
	var img: Image = root.get_texture().get_image()
	var err: Error = img.save_png(path)
	print("ANIM_DEMO %s %s (%dx%d)" % ["saved" if err == OK else "FAILED", path, img.get_width(), img.get_height()])


func _ctx(extra: Dictionary = {}) -> Dictionary:
	var ctx: Dictionary = {
		"speed_blend": 0.0, "aim_blend": 0.0, "crouch_blend": 0.0,
		"air_blend": 0.0, "strafe_blend": 0.0, "bob_phase": 0.0,
		"arm_swing": 0.0, "aiming": false, "reloading": false,
		"reload_progress": 0.0, "parachuting": false,
		"in_vehicle": false, "knockdown": false,
		"sway_x": 0.0, "sway_y": 0.0, "gun_kick": 0.0,
	}
	for k in extra.keys():
		ctx[k] = extra[k]
	return ctx


func _step(n: int, ctx: Dictionary) -> void:
	for i in range(n):
		_anim.update(1.0 / 60.0, ctx)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 5:
		_anim.set_weapon("rifle")
		_anim.set_aiming(true)
		_step(30, _ctx({"aiming": true, "aim_blend": 1.0}))
	if _frame == 6:
		_snap("res://screenshots/anim_demo_rifle_aim.png")
	if _frame == 8:
		_anim.set_weapon("rifle")
		_anim.on_reload_start("rifle", 1.8)
		_step(25, _ctx({"reloading": true, "reload_progress": 0.45}))
	if _frame == 9:
		_snap("res://screenshots/anim_demo_rifle_reload.png")
	if _frame == 11:
		_anim.on_reload_finish()
		_anim.set_weapon("shotgun")
		_anim.on_reload_start("shotgun", 2.4)
		_step(25, _ctx({"reloading": true, "reload_progress": 0.45}))
	if _frame == 12:
		_snap("res://screenshots/anim_demo_shotgun_reload.png")
	if _frame == 14:
		_anim.on_reload_finish()
		_anim.set_weapon("rocket")
		_anim.set_aiming(true)
		_step(30, _ctx({"aiming": true, "aim_blend": 1.0}))
	if _frame == 15:
		_snap("res://screenshots/anim_demo_rocket_aim.png")
	if _frame == 17:
		_anim.set_aiming(false)
		_anim.on_melee("knife", "slash")
		_step(8, _ctx({}))
	if _frame == 18:
		_snap("res://screenshots/anim_demo_knife_slash.png")
	if _frame == 19:
		print("ANIM_DEMO RESULT: DONE (5 frames)")
		quit(0)
	return false
