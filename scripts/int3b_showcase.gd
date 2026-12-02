extends Node3D
## INT3b proof harness (NOT part of the game): stages the new
## vehicles / tank / helicopter / weapons / flags + the GEVP
## driving shot + the VoronoiShatter destruction shot + the
## plane-damage / plane-crash shots, and saves 1280x720
## screenshots. Run under Xvfb:
##   xvfb-run -a ~/godot/godot --rendering-driver opengl3 \
##     --path ~/workspace/battle-royale --resolution 1280x720 \
##     res://scenes/int3b_showcase.tscn
## Output: screenshots/int3b_tank.png, int3b_cars.png,
## int3b_heli.png, int3b_weapons.png, int3b_flags.png,
## int3b_driving.png, int3b_destruction.png,
## int3b_plane_damage.png, int3b_plane_crash.png,
## int3b_plane_wreck.png
## Lighting fix (2026-12-02): the first pass blew the sand out
## to near-white (sky ambient + ACES + sun 1.1). Now: colour
## ambient 0.6, sun 0.9, darker sand (0.62, 0.52, 0.34).

const VehicleScript := preload("res://scripts/vehicle.gd")
const TankScript := preload("res://scripts/tank.gd")
const PickupScript := preload("res://scripts/pickup.gd")

var _cam: Camera3D = null
var _heli_rotors: Array[Node3D] = []
var _tank: Node = null
var _drive_car: Node = null
var _destruct_car: Node = null
var _plane: Node3D = null
var _plane_damage: Node = null


class FakeDriver:
	extends Node3D
	var steer_val: float = 0.6
	func get_drive_input() -> Vector2:
		return Vector2(steer_val, 1.0)
	func set_in_vehicle(_v: Node, _seat: int) -> void:
		pass


class MockRider:
	extends Node3D
	var in_plane: bool = true
	var plane_node: Node3D = null
	var parachuted: bool = false
	func deploy_parachute() -> void:
		if not in_plane:
			return
		in_plane = false
		parachuted = true
		print("INT3B_MOCK_RIDER_PARACHUTED ", name)


func _ready() -> void:
	_build_light()
	_build_ground()
	_spawn_vehicles()
	_spawn_heli()
	_spawn_weapons()
	_spawn_flags()
	_spawn_drive_car()
	_spawn_destruction_car()
	_spawn_plane()
	await get_tree().process_frame
	await get_tree().process_frame
	await _shoot_all()
	print("INT3B_SHOTS_DONE")
	get_tree().quit()


func _build_light() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.45, 0.65, 0.85)
	sky_mat.sky_horizon_color = Color(0.95, 0.8, 0.6)
	sky_mat.ground_bottom_color = Color(0.6, 0.5, 0.35)
	sky_mat.ground_horizon_color = Color(0.9, 0.78, 0.6)
	sky.sky_material = sky_mat
	e.sky = sky
	# Colour ambient (not sky) at low energy: the sky-ambient
	# pass is what blew the sand out to white.
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.5, 0.42)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.9
	add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 55.0
	add_child(_cam)


func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(220, 220)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.52, 0.34)
	mat.roughness = 1.0
	ground.material_override = mat
	add_child(ground)
	# Static ground body so the GEVP suspension rays hit
	# something (group Dirt = the surface table default).
	var body := StaticBody3D.new()
	body.name = "ShowcaseGround"
	body.add_to_group("Dirt")
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(220, 1, 220)
	col.shape = box
	col.position = Vector3(0, -0.5, 0)
	body.add_child(col)
	add_child(body)
	# A few dunes / crates for scale.
	for i in range(5):
		var dune := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 6.0
		sph.height = 3.0
		dune.mesh = sph
		dune.scale = Vector3(1.6, 0.25, 1.0)
		dune.position = Vector3(-30 + i * 16, 0, -28)
		dune.material_override = mat
		add_child(dune)


func _spawn_car(p_body: String, pos: Vector3, rot_y: float) -> Node:
	var v: CharacterBody3D = VehicleScript.new()
	v.set("body", p_body)
	add_child(v)
	v.global_position = pos
	v.rotation.y = rot_y
	return v


func _spawn_vehicles() -> void:
	# Row of cars, tighter spacing so one frame holds them.
	_spawn_car("suv", Vector3(-6, 0.5, 6), 0.5)
	_spawn_car("sedan", Vector3(-2, 0.5, 6), 0.5)
	_spawn_car("pickup", Vector3(2, 0.5, 6), 0.5)
	_spawn_car("missile_truck", Vector3(6, 0.5, 6), 0.5)
	# Tank, alone and centred for its own shot.
	_tank = TankScript.new()
	add_child(_tank)
	_tank.global_position = Vector3(0, 0.5, -12)
	_tank.rotation.y = 0.6
	# Aim the turret + barrel for the tank shot (yaw 0.7,
	# elevation +0.35 rad ~ +20 deg) and fire one cannon
	# round (trail + explosion = the missile proof).
	if _tank.has_method("aim_turret"):
		_tank.call("aim_turret", 0.7)
	if _tank.has_method("aim_barrel"):
		_tank.call("aim_barrel", 0.35)


func _spawn_heli() -> void:
	var res: Resource = load("res://assets/models/vehicles/helicopter.glb")
	if res == null or not (res is PackedScene):
		return
	var heli: Node3D = (res as PackedScene).instantiate() as Node3D
	heli.name = "Helicopter"
	add_child(heli)
	heli.global_position = Vector3(0, 9, -12)
	heli.rotation.y = 0.7
	for child in heli.get_children():
		_collect_rotors(child)


func _collect_rotors(node: Node) -> void:
	if node is Node3D and "rotor" in String(node.name).to_lower():
		_heli_rotors.append(node as Node3D)
	for child in node.get_children():
		_collect_rotors(child)


func _spawn_weapons() -> void:
	var ids: Array[String] = ["rifle", "sniper", "rocket", "lmg", "shotgun", "smg", "pistol"]
	var x: float = -9.0
	for wid in ids:
		# Crate stand.
		var crate := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(2.2, 0.7, 1.4)
		crate.mesh = box
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.55, 0.42, 0.25)
		cmat.roughness = 1.0
		crate.material_override = cmat
		crate.position = Vector3(x, 0.35, -2)
		add_child(crate)
		var res: Resource = load(WeaponsData.model_glb(wid))
		if res is PackedScene:
			var gun: Node3D = (res as PackedScene).instantiate() as Node3D
			add_child(gun)
			gun.global_position = Vector3(x, 0.72, -2)
			gun.rotation.y = 0.35
		x += 3.0
	# Grenade on its own small stand.
	var gres: Resource = load(WeaponsData.model_glb("grenade"))
	if gres is PackedScene:
		var g: Node3D = (gres as PackedScene).instantiate() as Node3D
		add_child(g)
		g.global_position = Vector3(12.5, 0.85, -2)
		g.scale = Vector3.ONE * 3.0


func _spawn_flags() -> void:
	for entry in DesertFlags.default_placements():
		var flag: DesertFlags = DesertFlags.create_flag(entry[0], entry[1], String(entry[2]))
		# Showcase cluster: move the flags near the cars/heli.
		add_child(flag)
	# One gust so the cloth is mid-wave for the flags shot.
	DesertFlags.apply_gust(Vector3(0, 4, 0), 200.0, 1.2)


func _spawn_drive_car() -> void:
	# GEVP driving proof: a fake driver (steer 0.6, full
	# throttle) drives an SUV in a turn; the shot catches it
	# mid-turn with body roll + dust + wheel steer.
	_drive_car = _spawn_car("suv", Vector3(-20, 0.5, 24), 0.0)
	var driver := FakeDriver.new()
	driver.name = "FakeDriver"
	add_child(driver)
	_drive_car.call("enter", driver)


func _spawn_destruction_car() -> void:
	# #8 destruction proof: a sedan with a weapon pickup 2 m
	# away. The explosion must fracture the sedan, throw
	# Kenney debris parts, and destroy the pickup (INT2 hook).
	_destruct_car = _spawn_car("sedan", Vector3(20, 0.5, 22), 0.4)
	var pickup: Node = PickupScript.new()
	add_child(pickup)
	pickup.call("setup", "weapon_rifle", 30)
	pickup.global_position = Vector3(22, 0.5, 22)


func _spawn_plane() -> void:
	# §C.1 plane proof: a replica of world.gd _build_plane
	# (same boxes), low (y=25) so the crash completes fast,
	# with PlaneDamage attached and two mock riders aboard.
	_plane = Node3D.new()
	_plane.name = "Plane"
	_plane.position = Vector3(0, 25, -40)
	add_child(_plane)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.8, 0.85)
	var fus := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(3, 3, 22)
	fus.mesh = fb
	fus.material_override = mat
	_plane.add_child(fus)
	var wing := MeshInstance3D.new()
	var wb := BoxMesh.new()
	wb.size = Vector3(26, 0.4, 4)
	wing.mesh = wb
	wing.material_override = mat
	_plane.add_child(wing)
	var tail := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(8, 0.3, 2.5)
	tail.mesh = tb
	tail.material_override = mat
	tail.position = Vector3(0, 0.8, -10)
	_plane.add_child(tail)
	_plane.look_at_from_position(_plane.position, _plane.position + Vector3(0.7, 0, 0.7).normalized(), Vector3.UP)
	_plane_damage = Ballistics.PlaneDamage.attach_to_plane(_plane)
	for i in range(2):
		var rider := MockRider.new()
		rider.name = "MockRider%d" % i
		rider.plane_node = _plane
		# Group "player": _eject_occupants() iterates this
		# group, exactly like world.gd _force_all_parachutes().
		rider.add_to_group("player")
		add_child(rider)


func _process(delta: float) -> void:
	# Slow rotor spin so the blades read in a still frame.
	for r in _heli_rotors:
		if is_instance_valid(r):
			r.rotate_y(delta * 6.0)


func _look_at_cam(from: Vector3, target: Vector3) -> void:
	_cam.global_position = from
	_cam.look_at(target, Vector3.UP)


func _save_shot(kind: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path: String = "res://screenshots/int3b_" + kind + ".png"
	var err: Error = img.save_png(path)
	if err == OK:
		print("INT3B_SHOT_SAVED ", path, " ", img.get_size())
	else:
		printerr("INT3B_SHOT_FAILED ", path, " err=", err)


func _shoot_all() -> void:
	# Tank: side-front 3/4 so the turret + elevated barrel
	# read; fire the cannon just before the shot.
	if _tank.has_method("fire_cannon"):
		_tank.call("fire_cannon")
	await get_tree().create_timer(0.35).timeout
	_look_at_cam(Vector3(6.5, 2.2, -5.5), Vector3(0, 1.5, -12))
	await _save_shot("tank")
	# Cars row (closer camera, darker sand).
	_look_at_cam(Vector3(0, 4.0, 20), Vector3(0, 1.0, 6))
	await _save_shot("cars")
	# Helicopter: SIDE view, FARTHER (the 15 m shot clipped
	# the 25 m heli; 28 m holds the whole airframe).
	_look_at_cam(Vector3(28, 11, -12), Vector3(0, 9, -12))
	await _save_shot("heli")
	# Weapons close-up (closer, lower camera).
	_look_at_cam(Vector3(-5, 1.8, 1.5), Vector3(0, 0.9, -2))
	await _save_shot("weapons")
	# Flags (closer shot on the race-start flag).
	_look_at_cam(Vector3(-4, 4.5, 22), Vector3(-10, 5, 30))
	await _save_shot("flags")
	# Driving: the fake driver has been turning for a while;
	# catch the SUV mid-turn (body roll + dust). Print the
	# GEVP readouts for the report.
	await get_tree().create_timer(2.0).timeout
	if _drive_car != null:
		print("INT3B_DRIVING speed_kmh=", _drive_car.call("speed_kmh"),
			" gear=", _drive_car.call("gear_number"),
			" rpm_frac=", _drive_car.call("rpm_frac"),
			" surface=", _drive_car.call("surface_name"),
			" drifting=", _drive_car.call("is_drifting"),
			" pos=", _drive_car.global_position)
		_look_at_cam(_drive_car.global_position + Vector3(7, 3, 8), _drive_car.global_position + Vector3(0, 1, 0))
		await _save_shot("driving")
	# Destruction: blow the sedan up, wait for shards/debris
	# mid-flight, then shoot. Count pickups before/after.
	var pickups_before: int = get_tree().get_nodes_in_group("pickup").size()
	print("INT3B_DESTRUCTION pickups_before=", pickups_before)
	if _destruct_car != null:
		_destruct_car.call("take_damage", 500.0)
	await get_tree().create_timer(0.6).timeout
	var pickups_after: int = get_tree().get_nodes_in_group("pickup").size()
	print("INT3B_DESTRUCTION pickups_after=", pickups_after)
	_look_at_cam(Vector3(14, 3.5, 15), Vector3(20, 1.2, 22))
	await _save_shot("destruction")
	# Plane damage: heavy damage (smoke + fire) first.
	if _plane_damage != null:
		_plane_damage.call("take_damage", 210.0)
		print("INT3B_PLANE health=", _plane_damage.get("health"),
			" speed_multiplier=", _plane_damage.get("speed_multiplier"))
	await get_tree().create_timer(0.5).timeout
	# Side view against the ground (not the pale sky) so the
	# white plane + dark smoke trail read.
	_look_at_cam(Vector3(26, 30, -40), Vector3(0, 25, -40))
	await _save_shot("plane_damage")
	# Plane crash: destroy it, catch the replica diving, then
	# wait for ground impact and shoot the wreck.
	if _plane_damage != null:
		_plane_damage.call("take_damage", 200.0)
		print("INT3B_PLANE destroyed=", _plane_damage.get("destroyed"))
	await get_tree().create_timer(0.4).timeout
	var wreck: Node3D = _plane_damage.get("_crash_wreck") as Node3D
	if wreck != null:
		# Farther back: the wreck is 26 m wide; the 21 m shot
		# filled the frame with slabs.
		_look_at_cam(wreck.global_position + Vector3(35, 12, 25), wreck.global_position)
		await _save_shot("plane_crash")
	# Wait for impact (max 8 s), then find the charred
	# fuselage remnant (unique box 3x1x12) and shoot it.
	var waited: float = 0.0
	while _plane_damage != null and not bool(_plane_damage.get("_crashed")) and waited < 8.0:
		await get_tree().create_timer(0.2).timeout
		waited += 0.2
	print("INT3B_PLANE crashed=", _plane_damage.get("_crashed") if _plane_damage != null else "null")
	var remnant: MeshInstance3D = null
	for child in get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh is BoxMesh:
			var bm: BoxMesh = (child as MeshInstance3D).mesh as BoxMesh
			if bm.size == Vector3(3, 1.0, 12):
				remnant = child as MeshInstance3D
	if remnant != null:
		_look_at_cam(remnant.global_position + Vector3(12, 5, 12), remnant.global_position)
		await _save_shot("plane_wreck")
