extends SceneTree
## Animation pose screenshots (AN1b, 2026-12-02). Run under Xvfb
## (headless renders black — same as tests/blood_screenshot.gd):
##   xvfb-run -a ~/godot/godot --rendering-driver opengl3 \
##     --path ~/workspace/battle-royale --resolution 1280x720 \
##     -s res://tests/animation_screenshot.gd
## Outputs (1280x720): screenshots/anim_rifle_aim.png,
## anim_rifle_fire.png, anim_rifle_reload.png,
## anim_shotgun_reload.png, anim_rocket_aim.png,
## anim_knife_slash.png, anim_grenade_throw.png,
## anim_sniper_aim.png.
##
## The poses are driven through the REAL player + controller
## (real _shoot / start_reload / switch_weapon / melee_attack /
## throw_grenade paths). Note the player's own _process also
## drives the controller every frame with real input state (no
## input in this scene, so aim decays toward stance after the
## manual pose is set) — the snaps are taken 1–2 frames after
## the pose is set, while the pose is still visibly held.
## The character is the PRIMITIVE rig (box/capsule parts) — the
## screenshots prove the pose system, not a GLB rig (none exists
## yet; see docs/animation-integration.md §0).

var _frame: int = 0
var _player: Node = null
var _anim: AnimationController = null
var _cam: Camera3D = null
var _weapons_script: GDScript = null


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
	_weapons_script = load("res://scripts/weapons.gd") as GDScript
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
	# Sand ground (visual + collider so the player stands).
	# Darker than the blood-shot ground: the ACES + sky ambient
	# wash (0.85, 0.74, 0.58) out to near-white.
	root.add_child(_box(Vector3(30, 0.2, 30), Vector3(0, -0.1, 0), _mat(Color(0.68, 0.55, 0.38))))
	var ground := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(30, 0.2, 30)
	col.shape = shape
	col.position = Vector3(0, -0.1, 0)
	ground.add_child(col)
	root.add_child(ground)
	# A couple of crates for depth (not the focus).
	root.add_child(_box(Vector3(1, 1, 1), Vector3(-3, 0.5, -2), _mat(Color(0.6, 0.45, 0.25))))
	root.add_child(_box(Vector3(1, 1, 1), Vector3(3.2, 0.5, -3), _mat(Color(0.55, 0.4, 0.22))))
	_cam = Camera3D.new()
	_cam.position = Vector3(2.4, 2.0, 4.6)
	_cam.fov = 55.0
	root.add_child(_cam)
	_cam.look_at(Vector3(-0.2, 1.1, 0), Vector3.UP)
	var player_scene: PackedScene = load("res://scenes/player.tscn")
	_player = player_scene.instantiate()
	_player.name = "ShotPlayer"
	_player.position = Vector3(0, 0, 0)
	# Face the camera: the character's forward is -Z and the
	# camera sits at +Z, so rotate ~PI to show the FRONT (gun
	# side). The first version used 0.35 and shot the backpack.
	_player.rotation.y = PI + 0.35
	root.add_child(_player)
	var ow: Array[String] = ["rifle", "pistol", "shotgun", "smg", "rocket", "sniper", "lmg"]
	_player.owned_weapons = ow
	for f in ["rifle", "pistol", "shotgun", "smg", "rocket", "sniper", "lmg"]:
		_player.mag_ammo[f] = int(_weapons_script.get_weapon(f)["mag"])
		_player.reserve_ammo[f] = 60
	_player.grenade_count = 2
	# The player's own camera is set current in its _ready; take
	# the view back for the fixed framing shot.
	_cam.current = true
	print("ANIM_SHOT setup ready")


func _snap(path: String) -> void:
	_cam.current = true
	var img: Image = root.get_texture().get_image()
	var err: Error = img.save_png(path)
	print("ANIM_SHOT %s %s (%dx%d)" % ["saved" if err == OK else "FAILED", path, img.get_width(), img.get_height()])


func _pose_aim(steps: int) -> void:
	# Manual controller updates toward the aim pose (the player's
	# own _process will decay it afterward — snap quickly).
	for i in range(steps):
		_anim.update(1.0 / 60.0, {
			"speed_blend": 0.0, "aim_blend": 1.0, "crouch_blend": 0.0,
			"air_blend": 0.0, "strafe_blend": 0.0, "bob_phase": 0.0,
			"arm_swing": 0.0, "aiming": true, "reloading": false,
			"reload_progress": 0.0, "parachuting": false,
			"in_vehicle": false, "knockdown": false,
			"sway_x": 0.0, "sway_y": 0.0, "gun_kick": 0.0,
		})


func _pose_reload(progress: float, steps: int) -> void:
	for i in range(steps):
		_anim.update(1.0 / 60.0, {
			"speed_blend": 0.0, "aim_blend": 0.0, "crouch_blend": 0.0,
			"air_blend": 0.0, "strafe_blend": 0.0, "bob_phase": 0.0,
			"arm_swing": 0.0, "aiming": false, "reloading": true,
			"reload_progress": progress, "parachuting": false,
			"in_vehicle": false, "knockdown": false,
			"sway_x": 0.0, "sway_y": 0.0, "gun_kick": 0.0,
		})


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 5:
		_anim = _player.get("_anim_controller")
		_player.switch_weapon("rifle")
		_anim.set_aiming(true)
		_pose_aim(25)
	if _frame == 6:
		_snap("res://screenshots/anim_rifle_aim.png")
	if _frame == 8:
		_player.mag_ammo["rifle"] = int(_weapons_script.get_weapon("rifle")["mag"])
		_player._shoot() # real path: muzzle flash + recoil pulse
		_pose_aim(2)
	if _frame == 9:
		_snap("res://screenshots/anim_rifle_fire.png")
	if _frame == 11:
		_player.switch_weapon("rifle")
		_player.mag_ammo["rifle"] = 0
		_player.start_reload() # real path: 6-step rifle reload
		_pose_reload(0.45, 20) # mid-reload: fresh mag going in
	if _frame == 12:
		_snap("res://screenshots/anim_rifle_reload.png")
	if _frame == 14:
		_player._finish_reload()
		_player.switch_weapon("shotgun")
		_player.mag_ammo["shotgun"] = 0
		_player.start_reload()
		_pose_reload(0.45, 20) # mid-reload: feeding shells (thumb)
	if _frame == 15:
		_snap("res://screenshots/anim_shotgun_reload.png")
	if _frame == 17:
		_player._finish_reload()
		_player.switch_weapon("rocket")
		_anim.set_aiming(true)
		_pose_aim(25)
	if _frame == 18:
		_snap("res://screenshots/anim_rocket_aim.png")
	if _frame == 20:
		_player.current_weapon = "knife"
		_player.melee_attack("slash")
		# Step the melee timeline to mid-strike (t ~ 0.45).
		for i in range(8):
			_anim.update(1.0 / 60.0, {
				"speed_blend": 0.0, "aim_blend": 0.0, "crouch_blend": 0.0,
				"air_blend": 0.0, "strafe_blend": 0.0, "bob_phase": 0.0,
				"arm_swing": 0.0, "aiming": false, "reloading": false,
				"reload_progress": 0.0, "parachuting": false,
				"in_vehicle": false, "knockdown": false,
				"sway_x": 0.0, "sway_y": 0.0, "gun_kick": 0.0,
			})
	if _frame == 21:
		_snap("res://screenshots/anim_knife_slash.png")
	if _frame == 23:
		_player.current_weapon = "rifle"
		_player.grenade_count = 2
		_player.throw_grenade() # real path: pin pull + wind back
		# Step to the wind-back stage (fingers clamp the spoon).
		for i in range(20):
			_anim.update(1.0 / 60.0, {
				"speed_blend": 0.0, "aim_blend": 0.0, "crouch_blend": 0.0,
				"air_blend": 0.0, "strafe_blend": 0.0, "bob_phase": 0.0,
				"arm_swing": 0.0, "aiming": false, "reloading": false,
				"reload_progress": 0.0, "parachuting": false,
				"in_vehicle": false, "knockdown": false,
				"sway_x": 0.0, "sway_y": 0.0, "gun_kick": 0.0,
			})
	if _frame == 24:
		_snap("res://screenshots/anim_grenade_throw.png")
	if _frame == 26:
		_player.switch_weapon("sniper")
		_anim.set_aiming(true)
		_pose_aim(25)
	if _frame == 27:
		_snap("res://screenshots/anim_sniper_aim.png")
	if _frame == 28:
		print("ANIM_SHOT RESULT: DONE (8 frames)")
		quit(0)
	return false
