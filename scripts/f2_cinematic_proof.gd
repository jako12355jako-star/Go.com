extends Node
## F2 cinematic proof harness — Stage 1 proof gate for U1 top 10
## #3 Phantom Camera (Cinemachine equivalent) and #4 Juicee.
##
## Builds a small desert stand-off in code (no game files touched):
## a soldier (menu_soldier.glb, capsule fallback) facing a target
## dummy, driven by a Camera3D + PhantomCameraHost + three
## PhantomCamera3D shots, with Juicee effects on the killcam and
## explosion beats. Saves four 1280x720 screenshots under
## screenshots/ and quits. Run under xvfb + opengl3:
##   xvfb-run -a -s "-screen 0 1280x720x24" ~/godot/godot \
##     --rendering-driver opengl3 --path . --resolution 1280x720 \
##     res://scenes/f2_cinematic_proof.tscn
##
## Shots: 1 follow (third-person, image 02) / 2 aim (FOV kick,
## image 04) / 3 killcam (bars + low 3/4 push-in, image 12) /
## 4 explosion + damage number (images 02/13).

const ENV_PATH := "res://assets/theme/desert_dusk_environment.tres"
const SOLDIER_PATH := "res://assets/models/characters/menu_soldier.glb"

var _cam: Camera3D
var _host: PhantomCameraHost
var _pcam_follow: PhantomCamera3D
var _pcam_kill: PhantomCamera3D
var _soldier: Node3D
var _dummy: Node3D
var _juicee: Node
var _dmg_anchor: Node2D


func _ready() -> void:
	print("PROOF autoload Juicee: ", get_node_or_null("/root/Juicee") != null)
	print("PROOF autoload PhantomCameraManager: ", get_node_or_null("/root/PhantomCameraManager") != null)
	_juicee = get_node_or_null("/root/Juicee")
	if _juicee == null:
		# Fallback: instantiate Juicee directly (same API, same
		# effects) so the proof does not depend on editor autoload
		# registration.
		_juicee = load("res://addons/juicee/core/juicee.gd").new()
		add_child(_juicee)
		print("PROOF Juicee instantiated directly (no autoload)")
	_build_world()
	_build_cameras()
	# Damage-number anchor (Juicee.damage_number needs a Node2D).
	var cl := CanvasLayer.new()
	cl.layer = 20
	add_child(cl)
	_dmg_anchor = Node2D.new()
	_dmg_anchor.position = Vector2(880, 300)
	cl.add_child(_dmg_anchor)
	await get_tree().create_timer(0.6, true, false, true).timeout
	_run_sequence()


func _build_world() -> void:
	var env_res: Environment = load(ENV_PATH) as Environment
	var we := WorldEnvironment.new()
	we.environment = env_res
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, -35, 0)
	sun.light_color = Color(1.0, 0.82, 0.6)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color(0.76, 0.64, 0.42)
	sand.roughness = 1.0
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	ground.mesh = plane
	ground.material_override = sand
	add_child(ground)
	# Dune mounds (flattened spheres) for a desert horizon.
	for pos in [Vector3(-18, -0.4, -30), Vector3(22, -0.6, -38), Vector3(0, -0.8, -48)]:
		var dune := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 14.0
		sph.height = 28.0
		dune.mesh = sph
		dune.scale = Vector3(1.6, 0.16, 1.0)
		dune.position = pos
		dune.material_override = sand
		add_child(dune)
	# Cover crates.
	var crate_mat := StandardMaterial3D.new()
	crate_mat.albedo_color = Color(0.55, 0.42, 0.28)
	crate_mat.roughness = 0.9
	for pos in [Vector3(4.5, 0.5, -6), Vector3(-5.5, 0.5, -10)]:
		var crate := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1, 1, 1)
		crate.mesh = box
		crate.position = pos
		crate.material_override = crate_mat
		add_child(crate)
	# Soldier (INT1's menu_soldier.glb; capsule fallback).
	_soldier = Node3D.new()
	var glb: PackedScene = load(SOLDIER_PATH) as PackedScene
	if glb != null:
		var inst: Node = glb.instantiate()
		_soldier.add_child(inst)
		print("PROOF soldier: menu_soldier.glb loaded")
	else:
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.35
		cap.height = 1.8
		body.mesh = cap
		body.position = Vector3(0, 0.9, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.45, 0.42, 0.3)
		body.material_override = mat
		_soldier.add_child(body)
		print("PROOF soldier: glb missing, capsule fallback")
	_soldier.rotation.y = PI
	add_child(_soldier)
	# Target dummy (the "enemy") 8 m ahead.
	_dummy = Node3D.new()
	var dcap := MeshInstance3D.new()
	var dmesh := CapsuleMesh.new()
	dmesh.radius = 0.35
	dmesh.height = 1.8
	dcap.mesh = dmesh
	dcap.position = Vector3(0, 0.9, 0)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.7, 0.2, 0.15)
	dcap.material_override = dmat
	_dummy.add_child(dcap)
	_dummy.position = Vector3(0, 0, -8)
	add_child(_dummy)


func _build_cameras() -> void:
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.near = 0.1
	_cam.far = 500.0
	_cam.current = true
	_cam.position = Vector3(0, 2.2, 6.5)
	add_child(_cam)
	# PhantomCameraHost MUST be a child of the Camera3D.
	_host = PhantomCameraHost.new()
	_cam.add_child(_host)
	# Shot 1/2 — third-person follow (SIMPLE + offset, look at soldier).
	_pcam_follow = PhantomCamera3D.new()
	_pcam_follow.name = "PcamFollow"
	_pcam_follow.priority = 10
	_pcam_follow.follow_mode = PhantomCamera3D.FollowMode.SIMPLE
	_pcam_follow.follow_target = _soldier
	_pcam_follow.follow_offset = Vector3(0, 2.0, 5.5)
	_pcam_follow.look_at_mode = PhantomCamera3D.LookAtMode.SIMPLE
	_pcam_follow.look_at_target = _soldier
	add_child(_pcam_follow)
	# Shot 3 — killcam: fixed low three-quarter push-in on the dummy.
	_pcam_kill = PhantomCamera3D.new()
	_pcam_kill.name = "PcamKill"
	_pcam_kill.priority = 0
	_pcam_kill.follow_mode = PhantomCamera3D.FollowMode.NONE
	_pcam_kill.position = Vector3(3.5, 2.2, -3.5)
	_pcam_kill.look_at_mode = PhantomCamera3D.LookAtMode.SIMPLE
	_pcam_kill.look_at_target = _dummy
	add_child(_pcam_kill)


func _save_shot(stem: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var vp := get_viewport()
	var img: Image = vp.get_texture().get_image()
	# Tag from the IMAGE size, not the viewport rect: with stretch
	# mode canvas_items, get_visible_rect() still reports the 1280x720
	# design size at 1920x1080 and would mislabel (and overwrite) the
	# 720p files.
	var tag := "%dx%d" % [img.get_width(), img.get_height()]
	var path := "res://screenshots/proof_%s_%s.png" % [stem, tag]
	img.save_png(path)
	print("PROOF_SAVED ", path, " ", img.get_size())


func _run_sequence() -> void:
	# Shot 1 — follow (third-person, image 02 framing).
	await _save_shot("follow")
	# Shot 2 — aim: FOV kick 70 -> 55 + tighter follow offset.
	_cam.fov = 55.0
	_pcam_follow.follow_offset = Vector3(0, 1.8, 3.8)
	await get_tree().create_timer(0.8, true, false, true).timeout
	await _save_shot("aim")
	# Shot 3 — killcam: raise priority (host tweens to it), bars in.
	_cam.fov = 70.0
	_pcam_follow.follow_offset = Vector3(0, 2.0, 5.5)
	_pcam_kill.priority = 20
	await get_tree().create_timer(1.6, true, false, true).timeout
	_juicee.cinematic_bars(self, 0.1, 0.3, 2.0, 0.3)
	await get_tree().create_timer(0.5, true, false, true).timeout
	await _save_shot("killcam")
	# Shot 4 — explosion on the dummy + damage number (images 02/13).
	_pcam_kill.priority = 0
	await get_tree().create_timer(1.6, true, false, true).timeout
	ExplosionFx.spawn_explosion(self, _dummy.position, 3.0, true)
	_juicee.preset_explosion(self)
	_juicee.damage_number(_dmg_anchor, 58, false)
	await get_tree().create_timer(0.5, true, false, true).timeout
	await _save_shot("explosion")
	print("PROOF_DONE")
	get_tree().quit()
