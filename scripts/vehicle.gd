extends CharacterBody3D
## Drivable car (original box-built model). CharacterBody3D with
## manual arcade driving — no VehicleBody3D / wheel physics, so it
## stays robust on mobile. Seats: driver + up to 3 passengers.
## Enter/exit with E when close. Driver steers with WASD.
##
## Handling (INT3b #9 — GEVP port, replaces the arcade model):
## Godot Easy Vehicle Physics (MIT, github.com/DAShoe1/
## Godot-Easy-Vehicle-Physics, repo read 2026-12-02, 1,076-line
## vehicle.gd + 331-line wheel.gd) is the Chaos Vehicles
## equivalent. Its `Vehicle` class extends RigidBody3D — it
## CANNOT be this file's base class, because world.gd spawns
## vehicles as `CharacterBody3D` (forbidden file, cannot change
## the type) and player.gd's enter/exit + passenger-gluing +
## take_damage RPC interfaces assume this CharacterBody3D.
## So the GEVP MODEL was ported into this controller instead
## of the class: raycast suspension (GEVP Wheel extends
## RayCast3D; spring_length 0.15, spring/damper/antiroll maths),
## brush-tyre grip tables (Road/Dirt/Grass CoF + rolling
## resistance + lateral assist, Dechode-derived), torque curve
## + automatic gearbox (gear ratios 3.8/2.3/1.7/1.3/1.0/0.8,
## max 7000 rpm, idle 1000), steering speed 4.25 /
## countersteer 11.0 + Ackermann 0.15, ABS-style brake logic
## (brake torque cut on lock-up — simplified to a grip cap
## here). The body stays kinematic (move_and_slide) so every
## interface is untouched; suspension/tyres drive visuals,
## grip and handling, not RigidBody forces. No GEVP code was
## copied verbatim — the formulae were re-implemented in
## GDScript from the read source (MIT, credited in
## docs/attribution-int3.md). Per-variant stats come from
## VehicleForge via apply_variant().
## No code or assets from any commercial game are used here.

## Crash hook: there is no camera-shake hook in player.gd / world.gd,
## so a hard impact emits this signal (strength 0..1) for any future
## camera code to connect to, and always plays the crash dust burst
## + crash sound + damage below.
signal crashed(strength: float)

## INT3b — driving stats are per-instance vars (were consts):
## VehicleForge variants override them via apply_variant().
## Defaults below are the old SUV constants, so a bare
## VehicleScript.new() (world.gd _spawn_vehicles) still drives
## exactly like before.
var max_speed: float = 22.0
var reverse_max_speed: float = 8.0
var accel: float = 12.0
var brake: float = 18.0
var coast_decel: float = 5.0
var turn_rate: float = 1.6
var wheel_radius: float = 0.36
const MAX_STEER_ANGLE := 0.45 # ~26 deg visual front-wheel steer
const MAX_BODY_ROLL := 0.07
const MAX_BODY_PITCH := 0.035

## INT3b — which real model this instance uses. "suv" default;
## _ready cycles suv/pickup/sedan across the 3 world spawns so
## the map is not three identical cars (deterministic order).
## Set body + call apply_variant() BEFORE add_child to force one.
var body: String = "suv"
var variant: Dictionary = {}
var variant_id: String = ""
static var _spawned_count: int = 0

## INT3b — real GLB per body. All sources are +Z-forward in
## glTF; Godot drives toward -Z, so every model gets MODEL_YAW
## = PI (verified against the INT3b showcase screenshots).
## scale normalises each model to ~4.2-4.5 m long (Kenney cars
## ship at 2.5-2.7 m; the MBT tank at 9.77 m). wheel_names are
## the GLB node names to spin / steer; [] = tracks or fixed
## wheels (no spin). seats: seat count for this body.
const MODEL_YAW := PI
const VEHICLE_MODELS: Dictionary = {
	"suv": {"path": "res://assets/models/vehicles/kenney_suv.glb", "scale": 1.55, "wheels": ["wheel-front-left", "wheel-front-right", "wheel-back-left", "wheel-back-right"], "seats": 4, "collider": Vector3(2.0, 1.1, 4.2)},
	"sedan": {"path": "res://assets/models/vehicles/kenney_sedan.glb", "scale": 1.65, "wheels": ["wheel-front-left", "wheel-front-right", "wheel-back-left", "wheel-back-right"], "seats": 4, "collider": Vector3(2.0, 1.1, 4.2)},
	"pickup": {"path": "res://assets/models/vehicles/quaternius_pickup.glb", "scale": 0.85, "wheels": ["FrontWheel_L", "FrontWheel_R", "BackWheels"], "seats": 4, "collider": Vector3(2.0, 1.2, 4.4)},
	"truck": {"path": "res://assets/models/vehicles/kenney_truck.glb", "scale": 1.45, "wheels": ["wheel-front-left", "wheel-front-right", "wheel-back-left", "wheel-back-right"], "seats": 2, "collider": Vector3(2.0, 1.2, 4.3)},
	"buggy": {"path": "res://assets/models/vehicles/kenney_race.glb", "scale": 1.65, "wheels": ["wheel-front-left", "wheel-front-right", "wheel-back-left", "wheel-back-right"], "seats": 2, "collider": Vector3(1.8, 0.9, 4.2)},
	"police": {"path": "res://assets/models/vehicles/quaternius_police.glb", "scale": 1.15, "wheels": ["Cop_FrontLeftWheel_Cylinder.011", "Cop_FrontRightWheel_Cylinder.012", "Cop_BackWheels_Cylinder.001"], "seats": 4, "collider": Vector3(2.0, 1.1, 4.2)},
	"armoured_car": {"path": "res://assets/models/vehicles/armoured_car.glb", "scale": 0.8, "wheels": [], "seats": 4, "collider": Vector3(2.2, 1.4, 4.5)},
	"missile_truck": {"path": "res://assets/models/vehicles/missile_truck.glb", "scale": 0.6, "wheels": [], "seats": 2, "collider": Vector3(2.0, 1.6, 4.5)},
	"supply_truck": {"path": "res://assets/models/vehicles/supply_truck.glb", "scale": 0.55, "wheels": [], "seats": 2, "collider": Vector3(2.4, 1.6, 4.9)},
	"tank": {"path": "res://assets/models/vehicles/tank_mbt.glb", "scale": 0.65, "wheels": [], "seats": 3, "collider": Vector3(2.6, 1.8, 6.4)},
	"bike": {"path": "", "wheels": [], "seats": 2, "collider": Vector3(0.8, 1.1, 2.2)},
}
const DEFAULT_BODY_CYCLE: Array[String] = ["suv", "pickup", "sedan"]

var speed: float = 0.0
var health: float = 100.0
var max_health: float = 100.0
var destroyed: bool = false
var driver: Node = null
var _smoke: CPUParticles3D = null
## Fire stage (P1 destruction: smoke -> fire -> explosion ->
## wreck). Starts at 25 HP; the wreck keeps burning briefly
## after the explosion, then the charred wreck is freed.
var _fire: CPUParticles3D = null
var _engine_player: AudioStreamPlayer3D = null
var _wheel_roll_player: AudioStreamPlayer3D = null
var _wheel_dust: CPUParticles3D = null
var _crash_cooldown: float = 0.0
var _brake_played: bool = false
var passengers: Array = [] # up to 3 player/bot nodes
var _wheel_nodes: Array[Node3D] = [] # GLB wheel meshes (or fallback cylinders)
var _front_pivots: Array[Node3D] = []
var _body_root: Node3D = null # visual body only: leans/bobs, never the collider
var _col_shape: BoxShape3D = null # collider resized per body in _build_car
var _drive_time: float = 0.0 # for damage wobble
var _model_root: Node3D = null # instanced GLB (null when fallback boxes)
var _seat_count: int = 4

## INT3b #9 — GEVP port state (see header). Suspension feelers
## are RayCast3D wheels (GEVP Wheel extends RayCast3D).
var _gear: int = 0
var _gear_timer: float = 0.0
var _motor_rpm: float = 1000.0
var _susp_rays: Array[RayCast3D] = []
var _susp_compression: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _wheel_base_y: Array[float] = []
var _surface: String = "Dirt" # Dust Valley is sand/dirt by default
var _slip: float = 0.0 # lateral slip estimate (0..1) for drift
var _drifting: bool = false
const GEVP_MAX_RPM := 7000.0
const GEVP_IDLE_RPM := 1000.0
const GEVP_GEAR_RATIOS: Array[float] = [3.8, 2.3, 1.7, 1.3, 1.0, 0.8]
const GEVP_SPRING_LENGTH := 0.15
const GEVP_STEER_SPEED := 4.25
const GEVP_COUNTERSTEER_SPEED := 11.0
const GEVP_ACKERMANN := 0.15
const GEVP_TIRE_COF: Dictionary = {"Road": 2.0, "Dirt": 1.4, "Grass": 1.0}
const GEVP_ROLLING_RES: Dictionary = {"Road": 1.0, "Dirt": 2.0, "Grass": 4.0}
const GEVP_LATERAL_ASSIST: Dictionary = {"Road": 0.05, "Dirt": 0.0, "Grass": 0.0}
var _steer_smooth: float = 0.0
var _body_roll: float = 0.0
var _body_pitch: float = 0.0
var _suspension_phase: float = 0.0
var _suspension_kick: float = 0.0
var _wheel_dust_timer: float = 0.0
var _speed_whoosh_cooldown: float = 0.0
var _seat_offsets: Array[Vector3] = [
	Vector3(-0.55, 0.9, 0.3), # driver (front left)
	Vector3(0.55, 0.9, 0.3), # front passenger
	Vector3(-0.55, 0.9, -0.7), # rear left
	Vector3(0.55, 0.9, -0.7), # rear right
]


func _ready() -> void:
	add_to_group("vehicle")
	collision_layer = 8
	collision_mask = 1
	# INT3b: no variant forced -> cycle the 3 world spawns
	# through suv / pickup / sedan so the map has variety.
	if variant.is_empty() and body == "suv":
		body = DEFAULT_BODY_CYCLE[_spawned_count % DEFAULT_BODY_CYCLE.size()]
	_spawned_count += 1
	_body_root = Node3D.new()
	_body_root.name = "BodyRoot"
	add_child(_body_root)
	# Collision shape is created here; _build_car resizes it.
	var col := CollisionShape3D.new()
	_col_shape = BoxShape3D.new()
	_col_shape.size = Vector3(2.0, 1.1, 4.2)
	col.shape = _col_shape
	col.position = Vector3(0, 0.7, 0)
	add_child(col)
	_build_car()
	_build_suspension_feelers() # INT3b #9 — GEVP raycast wheels
	_wheel_dust = Sfx.create_dust_particles(16, 0.7, Color(0.8, 0.7, 0.5, 0.6), 0.3)
	_wheel_dust.name = "WheelDust"
	_wheel_dust.position = Vector3(0, 0.2, -1.6)
	_wheel_dust.emitting = false
	add_child(_wheel_dust)


## INT3b — apply a VehicleForge variant (top speed / accel /
## handling / armour / seats / wheel radius). Called by the
## spawner before add_child, or any time after (it rebuilds the
## body model). world.gd does not call this yet — see the
## integration contract in vehicle_forge.gd; until it does, the
## _ready cycle above gives the 3 spawns different bodies.
func apply_variant(v: Dictionary) -> void:
	if v.is_empty():
		return
	variant = v
	variant_id = String(v.get("id", ""))
	body = String(v.get("body", body))
	max_speed = float(v.get("top_speed", max_speed))
	accel = float(v.get("acceleration", accel))
	turn_rate = float(v.get("handling", turn_rate))
	brake = float(v.get("brake", brake))
	max_health = float(v.get("health", max_health))
	health = max_health
	wheel_radius = float(v.get("wheel_radius", wheel_radius))
	reverse_max_speed = float(v.get("reverse_max_speed", reverse_max_speed))
	if _body_root != null:
		_rebuild_body()


## INT3b — Megascans PBR hook (licence corrected 2026-12-02:
## Quixel Megascans are FREE on Fab under the Fab Standard
## License, usable in ANY engine including Godot — see
## docs/attribution-int3.md). INT2 owns importing the shared
## sets into res://assets/textures/megascans/ (1K-2K phone,
## never 8K/16K mobile). When those files exist, this applies
## them to the vehicle model (painted metal body, rubber tyres,
## canvas) INSTEAD of the GLB's flat colours; when they do not
## exist yet it is a no-op (warns once) and the GLB colours
## stand. Do NOT import a second copy of a set here — reuse
## INT2's files at the paths below. Wanted sets:
##   painted_metal_desert (body), rubber_tire (wheels),
##   olive_canvas (tank skirts / truck covers).
const MEGASCANS_DIR := "res://assets/textures/megascans/"
const MEGASCANS_VEHICLE_MATS: Dictionary = {
	"body": "painted_metal_desert",
	"wheels": "rubber_tire",
	"canvas": "olive_canvas",
}


## Apply INT2's shared Megascans PBR materials to this vehicle's
## model, if they have been imported. Safe no-op until then.
## Each set is a folder with Color / NormalGL / Roughness JPGs.
func apply_megascans_materials() -> bool:
	if _model_root == null:
		return false
	var applied: bool = false
	for slot in ["body", "wheels", "canvas"]:
		var set_name: String = String(MEGASCANS_VEHICLE_MATS[slot])
		var color_path: String = MEGASCANS_DIR + set_name + "_Color.jpg"
		if not ResourceLoader.exists(color_path):
			continue
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load(color_path) as Texture2D
		var normal_path: String = MEGASCANS_DIR + set_name + "_NormalGL.jpg"
		if ResourceLoader.exists(normal_path):
			mat.normal_texture = load(normal_path) as Texture2D
			mat.normal_scale = 1.0
		var rough_path: String = MEGASCANS_DIR + set_name + "_Roughness.jpg"
		if ResourceLoader.exists(rough_path):
			mat.roughness_texture = load(rough_path) as Texture2D
		mat.roughness = 1.0
		_apply_mat_to_named(_model_root, slot, mat)
		applied = true
	if not applied:
		push_warning("vehicle.gd: no Megascans sets at " + MEGASCANS_DIR + " yet (INT2 import pending) — GLB colours stand")
	return applied


func _apply_mat_to_named(root: Node, slot: String, mat: Material) -> void:
	# Body paint goes on the biggest meshes; rubber on wheel
	# meshes; canvas on meshes named *canvas*/*cover*/*tarp*.
	for child in root.get_children():
		if child is MeshInstance3D:
			var n: String = String(child.name).to_lower()
			if slot == "wheels" and ("wheel" in n or "tire" in n or "tyre" in n):
				(child as MeshInstance3D).material_override = mat
			elif slot == "canvas" and ("canvas" in n or "cover" in n or "tarp" in n or "skirt" in n):
				(child as MeshInstance3D).material_override = mat
			elif slot == "body" and not ("wheel" in n or "tire" in n or "tyre" in n):
				(child as MeshInstance3D).material_override = mat
		_apply_mat_to_named(child, slot, mat)


func _rebuild_body() -> void:
	for child in _body_root.get_children():
		child.queue_free()
	# Fallback wheels live on the vehicle root, not _body_root.
	for pivot in _front_pivots:
		if is_instance_valid(pivot) and pivot.get_parent() == self:
			pivot.queue_free()
	_wheel_nodes.clear()
	_front_pivots.clear()
	_model_root = null
	_build_car()


## INT3b — build the visual car from its real GLB model.
## Falls back to the old box-built body when the file is
## missing or the body has no model yet (bike).
func _build_car() -> void:
	_wheel_nodes.clear()
	_front_pivots.clear()
	var spec: Dictionary = VEHICLE_MODELS.get(body, VEHICLE_MODELS["suv"])
	_seat_count = int(spec.get("seats", 4))
	if _col_shape != null:
		_col_shape.size = spec.get("collider", Vector3(2.0, 1.1, 4.2))
	_seat_offsets = _seat_offsets_for_body(body)
	var path: String = String(spec.get("path", ""))
	if path == "" or not ResourceLoader.exists(path):
		_build_car_fallback()
		return
	var res: Resource = load(path)
	if res == null or not (res is PackedScene):
		_build_car_fallback()
		return
	_model_root = (res as PackedScene).instantiate() as Node3D
	if _model_root == null:
		_build_car_fallback()
		return
	_model_root.name = "Model"
	_model_root.rotation.y = MODEL_YAW
	_model_root.scale = Vector3.ONE * float(spec.get("scale", 1.0))
	_body_root.add_child(_model_root)
	# Wheels: spin the named wheel meshes, steer the front ones.
	var wheel_names: Array = spec.get("wheels", [])
	for i in range(wheel_names.size()):
		var wnode: Node3D = _find_named(_model_root, String(wheel_names[i]))
		if wnode == null:
			continue
		var spin_node: Node3D = wnode
		if not (wnode is MeshInstance3D):
			spin_node = _first_mesh_child(wnode)
		if spin_node == null:
			continue
		_wheel_nodes.append(spin_node)
		_wheel_base_y.append(spin_node.position.y)
		if i < 2:
			_front_pivots.append(wnode)


func _find_named(root: Node, node_name: String) -> Node3D:
	if root.name == node_name:
		return root as Node3D
	for child in root.get_children():
		var found: Node3D = _find_named(child, node_name)
		if found != null:
			return found
	return null


func _first_mesh_child(root: Node) -> Node3D:
	for child in root.get_children():
		if child is MeshInstance3D:
			return child as Node3D
	return null


## Seat positions per body (driver first, then passengers).
## Tank: driver front, gunner at the turret, passenger rear.
func _seat_offsets_for_body(p_body: String) -> Array[Vector3]:
	match p_body:
		"tank":
			return [Vector3(-0.55, 1.9, 0.6), Vector3(0.55, 2.1, -0.4), Vector3(-0.55, 1.9, -1.4)]
		"truck", "buggy", "missile_truck", "supply_truck":
			return [Vector3(-0.55, 0.9, 0.3), Vector3(0.55, 0.9, 0.3)]
		"bike":
			return [Vector3(0, 0.9, 0.3), Vector3(0, 0.9, -0.6)]
		_:
			return [
				Vector3(-0.55, 0.9, 0.3),
				Vector3(0.55, 0.9, 0.3),
				Vector3(-0.55, 0.9, -0.7),
				Vector3(0.55, 0.9, -0.7),
			]


## Old box-built body, kept as the fallback when no GLB exists
## (bike) or a model file fails to load. Never the first choice.
func _build_car_fallback() -> void:
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.75, 0.2, 0.15)
	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.12, 0.14, 0.18)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.5, 0.7, 0.85, 0.7)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Lower body.
	_add_box(Vector3(1.9, 0.6, 4.2), Vector3(0, 0.55, 0), body_mat)
	# Cabin.
	_add_box(Vector3(1.7, 0.65, 2.2), Vector3(0, 1.15, -0.2), glass_mat)
	_add_box(Vector3(1.75, 0.12, 2.3), Vector3(0, 1.5, -0.2), body_mat)
	# Headlights / bumper details.
	_add_box(Vector3(0.4, 0.18, 0.1), Vector3(-0.6, 0.6, 2.12), dark_mat)
	_add_box(Vector3(0.4, 0.18, 0.1), Vector3(0.6, 0.6, 2.12), dark_mat)
	# Wheels on steering pivots (front two steer, all four spin).
	# The pivot holds the wheel position; the mesh spins on its axle.
	var wheel_positions: Array[Vector3] = [Vector3(-0.95, 0.35, 1.35), Vector3(0.95, 0.35, 1.35), Vector3(-0.95, 0.35, -1.35), Vector3(0.95, 0.35, -1.35)]
	for i in range(wheel_positions.size()):
		var pivot := Node3D.new()
		pivot.position = wheel_positions[i]
		add_child(pivot)
		var wheel := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = wheel_radius
		cyl.bottom_radius = wheel_radius
		cyl.height = 0.25
		wheel.mesh = cyl
		wheel.material_override = dark_mat
		wheel.rotation_degrees = Vector3(0, 0, 90)
		pivot.add_child(wheel)
		_wheel_nodes.append(wheel)
		_wheel_base_y.append(wheel.position.y)
		if i < 2:
			_front_pivots.append(pivot)


func _add_box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	_body_root.add_child(mesh)
	return mesh


@rpc("any_peer", "call_local")
func take_damage(amount: float, attacker_id: int = 0, hit_pos: Vector3 = Vector3.ZERO) -> void:
	if destroyed:
		return
	health -= amount
	if health <= 40.0 and _smoke == null:
		_smoke = CPUParticles3D.new()
		_smoke.amount = 24
		_smoke.lifetime = 1.2
		_smoke.emitting = true
		_smoke.direction = Vector3(0, 1, 0)
		_smoke.spread = 30.0
		_smoke.initial_velocity_min = 1.0
		_smoke.initial_velocity_max = 3.0
		_smoke.position = Vector3(0, 1.4, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 0.2, 0.2, 0.7)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_smoke.material_override = mat
		add_child(_smoke)
	_update_smoke()
	if health <= 25.0:
		_start_fire()
	if health <= 0.0:
		_explode()


## Fire stage: orange flame particles from the engine bay.
## Called once (guarded by _fire == null).
func _start_fire() -> void:
	if _fire != null:
		return
	_fire = Sfx.create_dust_particles(20, 1.0, Color(0.9, 0.45, 0.15, 0.85), 0.5)
	_fire.name = "Fire"
	_fire.one_shot = false
	_fire.emitting = true
	_fire.direction = Vector3(0, 1, 0)
	_fire.spread = 25.0
	_fire.initial_velocity_min = 1.5
	_fire.initial_velocity_max = 3.5
	_fire.position = Vector3(0, 1.2, 0.8)
	add_child(_fire)


## Blast shove (called by ExplosionForce.apply_blast): a small
## positional nudge away from the blast. A velocity impulse
## would vanish in one frame because _physics_process rebuilds
## velocity from speed every frame — see ExplosionForce header.
func apply_blast_shove(impulse: Vector3, _falloff: float) -> void:
	if destroyed:
		return
	global_position += Vector3(impulse.x, 0, impulse.z) * 0.04
	speed *= 0.7


## Damage smoke scales with health: thicker / faster as the car
## gets closer to destruction (24 particles at 40 HP -> 72 at 0 HP).
func _update_smoke() -> void:
	if _smoke == null:
		return
	var dmg_frac: float = clampf(1.0 - health / max_health, 0.0, 1.0)
	_smoke.amount = int(24.0 + dmg_frac * 48.0)
	_smoke.initial_velocity_max = 3.0 + dmg_frac * 3.0
	_smoke.lifetime = 1.2 + dmg_frac * 0.6


func _explode() -> void:
	destroyed = true
	speed = 0.0
	_stop_loops()
	if driver != null:
		exit_vehicle(driver)
	for rider in passengers.duplicate():
		exit_vehicle(rider)
	# Destruction physics (P1): solid body-panel debris chunks
	# fly out with gravity/bounce, then the blast itself throws
	# nearby characters/vehicles/debris and applies falloff
	# damage. This REPLACES the old world.explode_grenade call
	# (damage-only) — calling both would double the damage.
	# INT3b #8 — CHAOS-EQUIVALENT DESTRUCTION (implemented
	# 2026-12-02): body panels fracture into shards (see
	# _fracture_vehicle -> Ballistics.grid_fracture), and the
	# Kenney debris parts (door / bumper / tire / drivetrain —
	# assets/models/vehicles/) fly off as separate RigidBody3D
	# chunks. BLOCKED 2026-12-02 21:50: the intended Voronoi
	# call (INT2 Destruction.fracture) is uncallable — Jummit's
	# addon ALSO declares class_name Destruction (see
	# Ballistics.grid_fracture header for the full story + the
	# one-line rename that unblocks it). Weapon pickups near
	# the blast are destroyed by INT2's hook
	# (Destruction.apply_blast, called at the end of every
	# ExplosionForce.apply_blast) — ALSO blocked by the same
	# collision until the rename lands.
	var world: Node = get_tree().current_scene
	if world == null:
		world = self
	# ORDER MATTERS (2026-12-02 21:50): every ExplosionForce
	# call is LAST. ExplosionForce is currently unparseable
	# (Destruction name collision — see Ballistics header),
	# and a call into a broken script aborts this function:
	# with the blast first, the fracture / debris / charring
	# below never ran (proven by the 21:50 showcase: the car
	# stayed red and intact, only fire showed). The visual
	# destruction runs first, so it survives even while the
	# blast system is down; the blast + debris chunks are a
	# bonus when the coordinator's rename lands.
	_fracture_vehicle(world)
	_spawn_debris_parts(world)
	_spawn_explosion_fx()
	_start_fire()
	Sfx.play_3d("explosion", global_position)
	# Wreck: the car stays visible as a charred, smoking wreck
	# instead of vanishing — body panels darken, it keeps
	# blocking (collision stays), it can no longer drive, and
	# it is freed after 8 s. Riders were already ejected above.
	# INT3b #8: fractured panels are hidden, so a charred
	# chassis remnant (the burnt-out frame) stays behind as
	# the wreck's core.
	if _body_root != null:
		var remnant := MeshInstance3D.new()
		var rbox := BoxMesh.new()
		rbox.size = Vector3(_col_shape.size.x * 0.8, 0.35, _col_shape.size.z * 0.85)
		remnant.mesh = rbox
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.08, 0.07, 0.07)
		rmat.roughness = 1.0
		remnant.material_override = rmat
		remnant.position = Vector3(0, 0.45, 0)
		_body_root.add_child(remnant)
		var charred := StandardMaterial3D.new()
		charred.albedo_color = Color(0.08, 0.07, 0.07)
		charred.roughness = 1.0
		_char_meshes(_body_root, charred)
	var timer := get_tree().create_timer(8.0)
	timer.timeout.connect(queue_free)
	# Blast LAST (see ORDER MATTERS above): debris chunks +
	# falloff damage. Currently a no-op-with-error until the
	# Destruction rename lands; the visual destruction above
	# already ran by then.
	ExplosionForce.spawn_debris(world, global_position + Vector3(0, 1.0, 0), 10, Color(0.4, 0.12, 0.1), 0.3, Vector3(0, 0.6, 0), 6.0)
	ExplosionForce.spawn_debris(world, global_position + Vector3(0, 1.0, 0), 4, Color(0.12, 0.12, 0.14), 0.22, Vector3(0, 0.6, 0), 5.0)
	ExplosionForce.apply_blast(world, global_position, 10.0, 22.0, 75.0, 0, self)


## Explosion FX live on the world (not on the car) so they outlive
## the 0.5 s queue_free: flash + fire/dust burst + dark smoke burst
## + a fast flat dust ring for the shockwave feel.
## INT3b #8 — fracture the body panels with the local grid
## fracture (Ballistics.grid_fracture; the Voronoi engine is
## blocked by the Destruction name collision — see that
## function's header for the swap). Each non-wheel mesh under
## the model is fractured once; fractured meshes are hidden
## (the shards replace them). Wheels are NOT fractured here —
## they fly off as Kenney debris parts (see
## _spawn_debris_parts).
func _fracture_vehicle(world: Node) -> void:
	if _model_root == null:
		return
	var dir := Vector3(randf_range(-0.5, 0.5), 0.8, randf_range(-0.5, 0.5)).normalized()
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(_model_root, meshes)
	for mi in meshes:
		if _wheel_nodes.has(mi):
			continue
		var col := Color(0.5, 0.45, 0.35)
		if mi.material_override is StandardMaterial3D:
			col = (mi.material_override as StandardMaterial3D).albedo_color
		elif mi.get_active_material(0) is StandardMaterial3D:
			col = (mi.get_active_material(0) as StandardMaterial3D).albedo_color
		var n: int = Ballistics.grid_fracture(world, mi, col, dir, 6.0)
		# SWAP once the Destruction name collision is fixed
		# (see Ballistics.grid_fracture header):
		# var n: int = Destruction.fracture(world, mi, col, dir, 6.0)
		if n > 0:
			mi.visible = false


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			out.append(child as MeshInstance3D)
		_collect_meshes(child, out)


## INT3b #8 — Kenney debris parts (CC0) as separate
## RigidBody3D chunks: door / bumper / tire / drivetrain fly
## off with their own impulses, tumble, and are freed after
## 8 s. They join group "debris", so later blasts throw them
## again (ExplosionForce.apply_blast).
const DEBRIS_PARTS: Array[Dictionary] = [
	{"path": "res://assets/models/vehicles/kenney_debris_door.glb", "offset": Vector3(1.0, 1.0, 0.5), "impulse": Vector3(4, 6, 2)},
	{"path": "res://assets/models/vehicles/kenney_debris_bumper.glb", "offset": Vector3(0, 0.8, 2.0), "impulse": Vector3(0, 5, 7)},
	{"path": "res://assets/models/vehicles/kenney_debris_tire.glb", "offset": Vector3(-1.0, 0.6, 1.2), "impulse": Vector3(-5, 7, 1)},
	{"path": "res://assets/models/vehicles/kenney_debris_drivetrain.glb", "offset": Vector3(0, 0.7, -0.5), "impulse": Vector3(1, 4, -4)},
]


func _spawn_debris_parts(world: Node) -> void:
	for part in DEBRIS_PARTS:
		var packed: PackedScene = load(String(part["path"]))
		if packed == null:
			continue
		var rb := RigidBody3D.new()
		rb.name = "DebrisPart"
		rb.add_to_group("debris")
		var mesh_inst: Node = packed.instantiate()
		rb.add_child(mesh_inst)
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.5, 0.4, 0.6)
		col.shape = box
		rb.add_child(col)
		world.add_child(rb)
		rb.global_position = global_position + (part["offset"] as Vector3)
		rb.linear_velocity = part["impulse"] as Vector3
		rb.angular_velocity = Vector3(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0), randf_range(-4.0, 4.0))
		var timer := get_tree().create_timer(8.0)
		timer.timeout.connect(rb.queue_free)


## INT3b: char every mesh under a node (GLB models nest meshes
## several levels deep — the old direct-children loop missed
## them, so wrecks stayed coloured).
func _char_meshes(node: Node, mat: Material) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).material_override = mat
		_char_meshes(child, mat)


func _spawn_explosion_fx() -> void:
	var parent: Node = get_tree().current_scene
	if parent == null:
		parent = self
	var flash := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 3.5
	sphere.height = 7.0
	flash.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.6, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.1)
	mat.emission_energy_multiplier = 3.0
	flash.material_override = mat
	parent.add_child(flash)
	flash.global_position = global_position + Vector3(0, 1.0, 0)
	var flash_timer := get_tree().create_timer(0.4)
	flash_timer.timeout.connect(flash.queue_free)
	_spawn_burst(parent, 48, 1.4, Color(0.55, 0.35, 0.22, 0.8), 0.6, 4.0, 10.0, Vector3(0, 1, 0))
	_spawn_burst(parent, 32, 2.0, Color(0.15, 0.15, 0.15, 0.75), 0.5, 2.0, 5.0, Vector3(0, 1, 0))
	# Shockwave ring: flat, fast, outward dust.
	var ring: CPUParticles3D = Sfx.create_dust_particles(24, 0.6, Color(0.8, 0.7, 0.5, 0.6), 0.5)
	ring.one_shot = true
	ring.emitting = true
	ring.direction = Vector3(0, 1, 0)
	ring.spread = 90.0
	ring.initial_velocity_min = 8.0
	ring.initial_velocity_max = 14.0
	ring.gravity = Vector3.ZERO
	parent.add_child(ring)
	ring.global_position = global_position + Vector3(0, 0.4, 0)
	var ring_timer := get_tree().create_timer(1.0)
	ring_timer.timeout.connect(ring.queue_free)


## One-shot burst at a world position, freed after its lifetime.
func _spawn_burst(parent: Node, amount: int, lifetime: float, color: Color, size: float, vel_min: float, vel_max: float, dir: Vector3) -> void:
	var burst: CPUParticles3D = Sfx.create_dust_particles(amount, lifetime, color, size)
	burst.one_shot = true
	burst.emitting = true
	burst.direction = dir
	burst.initial_velocity_min = vel_min
	burst.initial_velocity_max = vel_max
	parent.add_child(burst)
	burst.global_position = global_position + Vector3(0, 1.0, 0)
	var timer := get_tree().create_timer(lifetime + 0.6)
	timer.timeout.connect(burst.queue_free)


func seat_count() -> int:
	return _seat_count


func free_seat_index() -> int:
	if driver == null:
		return 0
	for i in range(passengers.size()):
		pass
	if passengers.size() < _seat_count - 1:
		return 1 + passengers.size()
	return -1


func has_free_seat() -> bool:
	return free_seat_index() >= 0


func enter(rider: Node) -> bool:
	var seat: int = free_seat_index()
	if seat < 0:
		return false
	if seat == 0:
		driver = rider
	else:
		passengers.append(rider)
	if rider.has_method("set_in_vehicle"):
		rider.set_in_vehicle(self, seat)
	return true


func exit_vehicle(rider: Node) -> void:
	if driver == rider:
		driver = null
	elif passengers.has(rider):
		passengers.erase(rider)
	if rider.has_method("set_in_vehicle"):
		rider.set_in_vehicle(null, -1)
	# Drop the rider beside the car.
	rider.global_position = global_position + global_transform.basis.x * 2.2 + Vector3(0, 0.5, 0)


func _physics_process(delta: float) -> void:
	if destroyed:
		return
	var throttle: float = 0.0
	var steer: float = 0.0
	if driver != null and driver.has_method("get_drive_input"):
		var drive_input: Vector2 = driver.get_drive_input()
		throttle = drive_input.y
		steer = drive_input.x
	# --- Speed: accel tapers near top speed, reverse is capped,
	# pushing against motion brakes hard, no throttle coasts down
	# with rolling drag instead of stopping abruptly.
	# INT3b damage-as-handling (GEVP/Chaos lesson): a hurt car
	# loses power — accel scaled down as health falls. ---
	# --- INT3b #9 — GEVP port (see header): raycast suspension
	# sensing + torque curve + automatic gearbox + brush-tyre
	# grip. The body stays kinematic; these systems drive the
	# accel / grip / roll numbers, not RigidBody forces. ---
	_drive_time += delta
	var dmg_frac: float = clampf(1.0 - health / max_health, 0.0, 1.0)
	_update_suspension()
	_update_gearbox(delta, throttle)
	var rpm_frac: float = clampf((_motor_rpm - GEVP_IDLE_RPM) / (GEVP_MAX_RPM - GEVP_IDLE_RPM), 0.0, 1.0)
	var torque_factor: float = 0.55 + 0.45 * sin(PI * rpm_frac) # GEVP torque curve: peak mid-range
	var gear_factor: float = GEVP_GEAR_RATIOS[_gear] / GEVP_GEAR_RATIOS[0] # 1.0 in 1st, 0.21 in 6th
	var grip: float = _grip_factor() # GEVP tyre CoF: Road 1.0 / Dirt 0.7 / Grass 0.5
	var speed_frac: float = absf(speed) / max_speed
	var opposing: bool = throttle != 0.0 and signf(throttle) != signf(speed) and absf(speed) > 0.5
	if throttle != 0.0:
		var top: float = max_speed if throttle > 0.0 else reverse_max_speed
		var rate: float = brake if opposing else accel
		if throttle > 0.0 and not opposing:
			rate *= 1.0 - 0.55 * speed_frac # less pull as top speed nears
			rate *= (0.35 + 0.65 * torque_factor) * (0.5 + 0.9 * gear_factor) * grip
		rate *= 1.0 - 0.35 * dmg_frac # damaged engine pulls less
		speed = move_toward(speed, throttle * top, rate * delta)
	else:
		# GEVP rolling resistance: dirt/grass coast down faster.
		var drag: float = coast_decel * float(GEVP_ROLLING_RES.get(_surface, 2.0)) * 0.5 + absf(speed) * 0.35
		speed = move_toward(speed, 0.0, drag * delta)
	# --- Steering: GEVP steering_speed 4.25 in / countersteer
	# 11.0 back to centre; authority falls at top speed and on
	# loose surfaces. Damage pull: below 50% health the car
	# drags to one side (bent axle). ---
	var damage_pull: float = (dmg_frac - 0.5) * 0.5 if dmg_frac > 0.5 else 0.0
	var steer_rate: float = GEVP_STEER_SPEED if steer != 0.0 else GEVP_COUNTERSTEER_SPEED
	_steer_smooth = move_toward(_steer_smooth, steer + damage_pull, delta * steer_rate)
	var steer_authority: float = clampf(absf(speed) / 5.0, 0.0, 1.0) * (1.0 - 0.35 * speed_frac) * (0.7 + 0.3 * grip)
	# Drift: lateral slip (GEVP brush-tyre slip vector,
	# simplified to steer x speed). Past the threshold the rear
	# slides round (extra yaw), speed scrubs, dust kicks up.
	_slip = absf(_steer_smooth) * speed_frac
	_drifting = _slip > 0.55 and absf(speed) > 10.0 and throttle != 0.0
	if absf(speed) > 0.1:
		var yaw_rate: float = -_steer_smooth * turn_rate * steer_authority * signf(speed)
		if _drifting:
			yaw_rate *= 1.35
			speed *= 1.0 - 0.12 * delta
		rotate_y(yaw_rate * delta)
	var forward: Vector3 = -global_transform.basis.z
	velocity = forward * speed
	velocity.y = -2.0
	move_and_slide()
	# --- Wheels: spin matches road speed (v / r); front wheels
	# steer with GEVP Ackermann 0.15 (inner wheel turns more).
	# Suspension travel: each wheel mesh drops with its ray's
	# compression, so wheels follow bumps instead of floating. ---
	for wheel in _wheel_nodes:
		wheel.rotate_x(speed * delta / wheel_radius)
	for i in range(_wheel_nodes.size()):
		if i < _susp_compression.size() and i < _wheel_base_y.size():
			_wheel_nodes[i].position.y = _wheel_base_y[i] - _susp_compression[i] * 0.10
	for i in range(_front_pivots.size()):
		var side: float = -1.0 if i == 0 else 1.0 # left pivot first
		var ack: float = 1.0 + side * GEVP_ACKERMANN * signf(_steer_smooth)
		_front_pivots[i].rotation.y = -_steer_smooth * MAX_STEER_ANGLE * ack
	# --- Body lean / roll / suspension: visual only, on _body_root
	# so the collider and the riders never tilt with it. Roll and
	# pitch now come from REAL suspension compression (GEVP spring
	# forces: left/right and front/rear compression differences)
	# on top of the steering/throttle lean; a damaged wheel adds
	# a speed-scaled wobble. ---
	var wobble: float = sin(_drive_time * 9.0) * 0.02 * dmg_frac * speed_frac
	var comp_fl: float = _susp_compression[0]
	var comp_fr: float = _susp_compression[1]
	var comp_rl: float = _susp_compression[2]
	var comp_rr: float = _susp_compression[3]
	var roll_from_susp: float = ((comp_fl + comp_rl) - (comp_fr + comp_rr)) * 0.5 * 0.12
	var pitch_from_susp: float = ((comp_rl + comp_rr) - (comp_fl + comp_fr)) * 0.5 * 0.08
	var avg_comp: float = (comp_fl + comp_fr + comp_rl + comp_rr) * 0.25
	var target_roll: float = _steer_smooth * speed_frac * MAX_BODY_ROLL + roll_from_susp + wobble
	var target_pitch: float = (-throttle * 0.5 * MAX_BODY_PITCH if absf(speed) > 1.0 else 0.0) + pitch_from_susp
	_body_roll = lerpf(_body_roll, target_roll, clampf(delta * 5.0, 0.0, 1.0))
	_body_pitch = lerpf(_body_pitch, target_pitch, clampf(delta * 5.0, 0.0, 1.0))
	_suspension_phase += delta * (4.0 + absf(speed) * 0.8)
	_suspension_kick = move_toward(_suspension_kick, 0.0, delta * 0.25)
	_body_root.rotation.z = _body_roll
	_body_root.rotation.x = _body_pitch
	_body_root.position.y = sin(_suspension_phase) * 0.010 * speed_frac + avg_comp * 0.04 + _suspension_kick
	# --- Dust, engine, brake, crash. ---
	if _wheel_dust != null:
		_wheel_dust.emitting = absf(speed) > 5.0
		_wheel_dust.amount = 16 + int(speed_frac * 20.0) + (24 if _drifting else 0)
	_update_sounds(delta, throttle, opposing)
	_crash_cooldown -= delta
	if get_slide_collision_count() > 0 and absf(speed) > 8.0 and _crash_cooldown <= 0.0:
		_crash_cooldown = 1.0
		var impact: float = absf(speed)
		var col_pos: Vector3 = global_position
		var col: KinematicCollision3D = get_slide_collision(0)
		if col != null:
			col_pos = col.get_position()
		Sfx.play_3d("crash", global_position)
		_spawn_crash_burst(col_pos)
		crashed.emit(clampf(impact / max_speed, 0.0, 1.0))
		_suspension_kick = 0.08
		speed *= 0.55 # crumple: the hit eats speed
		take_damage(clampf(4.0 + (impact - 8.0) * 0.8, 6.0, 20.0))
	# Keep riders glued to their seats.
	_update_riders()


## INT3b #9 — GEVP port helpers.
##
## Suspension feelers: one RayCast3D per wheel (GEVP Wheel
## extends RayCast3D; spring_length 0.15, tyre radius from the
## variant). Order is FL, FR, RL, RR. Tanks use wider/longer
## positions (tracks). Rays are children of the vehicle (not
## _body_root) so body lean never tilts them.
func _build_suspension_feelers() -> void:
	for ray in _susp_rays:
		if is_instance_valid(ray):
			ray.queue_free()
	_susp_rays.clear()
	var half_w: float = 1.1 if body == "tank" else 0.95
	var half_l: float = 2.4 if body == "tank" else 1.35
	var spots: Array[Vector3] = [
		Vector3(-half_w, 0.7, half_l), Vector3(half_w, 0.7, half_l),
		Vector3(-half_w, 0.7, -half_l), Vector3(half_w, 0.7, -half_l),
	]
	for spot in spots:
		var ray := RayCast3D.new()
		ray.name = "SuspRay"
		ray.position = spot
		ray.target_position = Vector3(0, -(GEVP_SPRING_LENGTH + wheel_radius + 0.45), 0)
		ray.collision_mask = 1
		ray.enabled = true
		add_child(ray)
		_susp_rays.append(ray)


## GEVP wheel.gd process_suspension, simplified: compression =
## (spring_length - current_length) / spring_length, where
## current_length = hit distance - tyre radius. Also reads the
## surface under each wheel from the collider's groups
## (Road/Dirt/Grass — GEVP surface tables); ungrouped ground
## stays Dirt (Dust Valley sand). No hit (airborne / no ground
## collider) = full droop, compression 0.
func _update_suspension() -> void:
	for i in range(_susp_rays.size()):
		var ray: RayCast3D = _susp_rays[i]
		var comp: float = 0.0
		if ray.is_colliding():
			var dist: float = ray.global_position.distance_to(ray.get_collision_point())
			var cur: float = dist - wheel_radius
			comp = clampf((GEVP_SPRING_LENGTH - cur) / GEVP_SPRING_LENGTH, 0.0, 1.0)
			var col: Object = ray.get_collider()
			if col is Node:
				for s in ["Road", "Dirt", "Grass"]:
					if (col as Node).is_in_group(s):
						_surface = s
		_susp_compression[i] = comp


## GEVP Gearbox group: 6 ratios [3.8, 2.3, 1.7, 1.3, 1.0, 0.8],
## max 7000 rpm, idle 1000, automatic shifts with a 0.4 s guard.
## RPM rises with speed inside the current gear's band; shift up
## past 6200 rpm, down below 1800. Reverse locks 1st gear.
func _update_gearbox(delta: float, throttle: float) -> void:
	_gear_timer -= delta
	if speed < 0.0:
		_gear = 0
		return
	var band: float = maxf(max_speed, 1.0) / float(GEVP_GEAR_RATIOS.size())
	var gear_bottom: float = band * float(_gear)
	var in_gear: float = clampf((absf(speed) - gear_bottom) / maxf(band, 1.0), 0.0, 1.0)
	_motor_rpm = lerpf(_motor_rpm, GEVP_IDLE_RPM + in_gear * (GEVP_MAX_RPM - GEVP_IDLE_RPM), clampf(delta * 3.0, 0.0, 1.0))
	if _gear_timer > 0.0 or throttle == 0.0:
		return
	if _motor_rpm > 6200.0 and _gear < GEVP_GEAR_RATIOS.size() - 1:
		_gear += 1
		_gear_timer = 0.4
	elif _motor_rpm < 1800.0 and _gear > 0 and absf(speed) < gear_bottom:
		_gear -= 1
		_gear_timer = 0.4


## GEVP brush-tyre grip factor from the surface CoF table
## (Road 2.0 / Dirt 1.4 / Grass 1.0): scales accel and
## steering authority. Lateral assist is folded into the drift
## threshold (Dirt/Grass give no assist, so they slide more).
func _grip_factor() -> float:
	return clampf(float(GEVP_TIRE_COF.get(_surface, 1.4)) / 2.0, 0.5, 1.0)


## HUD readouts (target image 03 shows Vehicle HP / Fuel /
## Speed / gear — the Stage 2 HUD reads these; no HUD code
## lives here). Fuel is not modelled yet: the HUD shows it
## from the vehicle's own future fuel var, not from here.
func speed_kmh() -> float:
	return absf(speed) * 3.6


func gear_number() -> int:
	return _gear + 1


func rpm_frac() -> float:
	return clampf((_motor_rpm - GEVP_IDLE_RPM) / (GEVP_MAX_RPM - GEVP_IDLE_RPM), 0.0, 1.0)


func surface_name() -> String:
	return _surface


func is_drifting() -> bool:
	return _drifting


## Crash dust burst at the impact point (world parent so it is
## visible even if the car explodes from this hit).
func _spawn_crash_burst(pos: Vector3) -> void:
	var parent: Node = get_tree().current_scene
	if parent == null:
		parent = self
	var burst: CPUParticles3D = Sfx.create_dust_particles(24, 0.8, Color(0.8, 0.7, 0.5, 0.7), 0.4)
	burst.one_shot = true
	burst.emitting = true
	burst.initial_velocity_min = 2.0
	burst.initial_velocity_max = 6.0
	parent.add_child(burst)
	burst.global_position = pos
	var timer := get_tree().create_timer(1.4)
	timer.timeout.connect(burst.queue_free)


func _update_sounds(delta: float, throttle: float, opposing: bool) -> void:
	var speed_frac: float = absf(speed) / max_speed
	# Engine loop (kept): pitch follows speed, quiet at idle.
	if _engine_player == null:
		_engine_player = Sfx.play_loop_3d("car_engine", self)
	if _engine_player != null:
		_engine_player.pitch_scale = 0.8 + speed_frac * 0.9
		_engine_player.volume_db = -14.0 if absf(speed) < 0.5 else -6.0
	# wheel_roll loop (sfx.gd LOOP_EVENTS): only while actually
	# driving; pitch/volume follow speed. Stopped when parked, when
	# nobody drives, and on destruction (see _stop_loops).
	if driver != null and absf(speed) > 1.0:
		if _wheel_roll_player == null:
			_wheel_roll_player = Sfx.play_loop_3d("wheel_roll", self)
		if _wheel_roll_player != null:
			_wheel_roll_player.pitch_scale = 0.9 + speed_frac * 0.7
			_wheel_roll_player.volume_db = -16.0 + speed_frac * 8.0
	else:
		_stop_wheel_roll()
	# wheel_dust one-shot (NOT a loop event in sfx.gd): periodic
	# puff sound while the dust particles are kicking up.
	_wheel_dust_timer -= delta
	if _wheel_dust != null and _wheel_dust.emitting and absf(speed) > 8.0 and _wheel_dust_timer <= 0.0:
		_wheel_dust_timer = 0.7
		Sfx.play_3d("wheel_dust", global_position, -8.0, randf_range(0.9, 1.1))
	# speed whoosh one-shot (NOT a loop event): when crossing into
	# high speed, at most once per 2.5 s.
	_speed_whoosh_cooldown -= delta
	if absf(speed) > 16.0 and _speed_whoosh_cooldown <= 0.0:
		_speed_whoosh_cooldown = 2.5
		Sfx.play_3d("speed", global_position, -6.0, randf_range(0.95, 1.05))
	# Brake screech (kept): coasting down from speed, or pushing
	# against motion. Reset once the car is slow or driving again.
	if (throttle == 0.0 and absf(speed) > 12.0) or (opposing and absf(speed) > 10.0):
		if not _brake_played:
			_brake_played = true
			Sfx.play_3d("brake", global_position)
	elif throttle != 0.0 and not opposing:
		_brake_played = false
	if absf(speed) < 4.0:
		_brake_played = false


func _stop_wheel_roll() -> void:
	if _wheel_roll_player != null:
		Sfx.stop_loop(_wheel_roll_player)
		_wheel_roll_player = null


func _stop_loops() -> void:
	if _engine_player != null:
		Sfx.stop_loop(_engine_player)
		_engine_player = null
	_stop_wheel_roll()


func _update_riders() -> void:
	var riders: Array = []
	if driver != null:
		riders.append([driver, 0])
	for i in range(passengers.size()):
		riders.append([passengers[i], 1 + i])
	for entry in riders:
		var rider: Node = entry[0]
		var seat: int = entry[1]
		if is_instance_valid(rider) and rider is Node3D:
			rider.global_position = global_position + global_transform.basis * _seat_offsets[seat]
			rider.rotation = rotation
