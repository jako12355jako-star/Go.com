extends StaticBody3D
class_name SupplyBalloon
## Shootable supply balloon — Desert Storm (Physics Specialist P4,
## Wave 2: Air, 2026-12-02).
##
## A hot-air-style supply balloon that drifts over Dust Valley on a
## slow wind course. It is a REAL shootable target: the root is a
## StaticBody3D (collision layer 16, mask 0 — it never blocks a
## player or a vehicle, it only catches bullets), so the existing
## hitscan in player.gd `_shoot()` reaches it through the normal
## `target.take_damage(dmg, attacker_id, hit_pos)` path, and
## grenade / rocket blasts reach it through
## ExplosionForce._query_breakables() (StaticBody3D + take_damage).
##
## Flow: drift + bob -> shot down (HP 60) -> fabric pop (burst +
## debris) -> loot crate drops on a drogue chute (real RigidBody3D,
## terminal velocity ~5.7 m/s from gravity_scale 0.35 + linear_damp
## 0.6) -> lands with dust + thud -> 3 real pickups spawn from the
## loot table around the landing point. The landed crate stays as a
## frozen prop; the balloon node frees itself after the drop.
##
## BALANCE (measured against weapons.gd):
##   HP 60 = 3 rifle hits (25) / 1 sniper hit (90) / 1 rocket (80)
##   / 4 SMG hits (16) / 4 pistol hits (15) / 8 shotgun pellets (8).
##   Rifle range is 120 m and the balloon flies at ~60 m, so it is
##   shootable from the ground when roughly overhead — it is a
##   mid-match objective, not free loot and not unreachable.
##
## OWNERSHIP / WIRING (honest): this file is STANDALONE-TESTED
## (tests/test_air_bury.gd). It is NOT spawned by the game yet:
## world.gd (owner) must create it — see docs/air-bury-interface.md
## §1 for the exact 3-line spawn hook (world.gd `_ready`, after
## `_build_plane()`). Until then, no balloon appears in a match.
## All art is Godot primitives — nothing copied from any game.

## Balloon hull hit points.
const MAX_HP := 60.0
## Cruise altitude above the ground.
const CRUISE_ALTITUDE := 60.0
## Horizontal drift speed (m/s).
const DRIFT_SPEED := 2.5
## Drift area half-extent (m); the balloon turns around at the edge.
const DRIFT_BOUNDS := 170.0
## Bob amplitude (m) and period (s).
const BOB_AMPLITUDE := 1.5
const BOB_PERIOD := 7.0
## Drogue descent tuning: terminal velocity ~= g * scale / damp
## = 9.8 * 0.35 / 0.6 ~= 5.7 m/s (measured in the test).
const CRATE_GRAVITY_SCALE := 0.35
const CRATE_LINEAR_DAMP := 0.6
## Crate size (m) and how many loot rolls the crate pays out.
const CRATE_SIZE := 0.9
const LOOT_ROLLS := 3
## Loot table: [pickup_type, amount, weight]. Types are the exact
## strings pickup.gd / player.gd understand ("weapon_rifle" etc.).
const LOOT_TABLE: Array = [
	["weapon_rifle", 30, 30.0],
	["weapon_smg", 30, 20.0],
	["health", 50, 20.0],
	["armour", 50, 15.0],
	["grenade", 2, 15.0],
]

var hp: float = MAX_HP
var popped: bool = false
var crate_landed: bool = false
var loot_spawned: int = 0

var _drift_dir: Vector3 = Vector3(1, 0, 0.35).normalized()
var _bob_phase: float = 0.0
var _base_y: float = CRUISE_ALTITUDE
var _envelope: MeshInstance3D = null
var _gondola: MeshInstance3D = null
var _crate: RigidBody3D = null
var _crate_canopy: MeshInstance3D = null
var _spawned_pickups: Array[Node] = []

signal popped_signal(balloon: SupplyBalloon)
signal crate_landed_signal(crate_pos: Vector3, loot_count: int)


func _ready() -> void:
	add_to_group("balloon")
	collision_layer = 16
	collision_mask = 0
	# _base_y defaults to CRUISE_ALTITUDE; the owner places the
	# balloon with setup() (below) — _ready deliberately does NOT
	# read global_position, because add_child() runs _ready before
	# the owner gets a chance to position the node.
	_build_mesh()
	_build_collision()


## Place the balloon. Call after add_child (or set position
## before add_child and skip this). `altitude` overrides the
## bob centre; default is the spawn height.
func setup(spawn_pos: Vector3, altitude: float = -1.0) -> void:
	global_position = spawn_pos
	_base_y = altitude if altitude > 0.0 else spawn_pos.y


func _build_mesh() -> void:
	# Envelope: big orange sphere, slightly squashed.
	_envelope = MeshInstance3D.new()
	_envelope.name = "Envelope"
	var sphere := SphereMesh.new()
	sphere.radius = 2.2
	sphere.height = 4.4
	_envelope.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.45, 0.12)
	_envelope.material_override = mat
	_envelope.scale = Vector3(1.0, 1.15, 1.0)
	add_child(_envelope)
	# Dark band around the envelope so it reads at distance.
	var band := MeshInstance3D.new()
	band.name = "Band"
	var band_mesh := CylinderMesh.new()
	band_mesh.top_radius = 2.05
	band_mesh.bottom_radius = 2.05
	band_mesh.height = 0.5
	band.mesh = band_mesh
	var band_mat := StandardMaterial3D.new()
	band_mat.albedo_color = Color(0.9, 0.85, 0.7)
	band.material_override = band_mat
	add_child(band)
	# Gondola / crate slung underneath on 4 ropes.
	_gondola = MeshInstance3D.new()
	_gondola.name = "Gondola"
	var box := BoxMesh.new()
	box.size = Vector3(1.1, 0.8, 1.1)
	_gondola.mesh = box
	var gondola_mat := StandardMaterial3D.new()
	gondola_mat.albedo_color = Color(0.35, 0.25, 0.15)
	_gondola.material_override = gondola_mat
	_gondola.position = Vector3(0, -3.4, 0)
	add_child(_gondola)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var rope := MeshInstance3D.new()
			rope.name = "Rope"
			var rope_box := BoxMesh.new()
			rope_box.size = Vector3(0.05, 2.2, 0.05)
			rope.mesh = rope_box
			var rope_mat := StandardMaterial3D.new()
			rope_mat.albedo_color = Color(0.15, 0.12, 0.1)
			rope.material_override = rope_mat
			rope.position = Vector3(0.45 * sx, -2.3, 0.45 * sz)
			rope.rotation.z = 0.25 * sx
			rope.rotation.x = -0.25 * sz
			add_child(rope)


func _build_collision() -> void:
	var col := CollisionShape3D.new()
	col.name = "BalloonBody"
	var shape := SphereShape3D.new()
	shape.radius = 2.6
	col.shape = shape
	add_child(col)


func _physics_process(delta: float) -> void:
	if popped:
		_track_crate()
		return
	# Slow drift + gentle bob. At the drift bounds the wind turns.
	_bob_phase += delta
	global_position += _drift_dir * DRIFT_SPEED * delta
	if absf(global_position.x) > DRIFT_BOUNDS or absf(global_position.z) > DRIFT_BOUNDS:
		_drift_dir = Vector3(-_drift_dir.x, 0, -_drift_dir.z).normalized()
		global_position.x = clampf(global_position.x, -DRIFT_BOUNDS, DRIFT_BOUNDS)
		global_position.z = clampf(global_position.z, -DRIFT_BOUNDS, DRIFT_BOUNDS)
	global_position.y = _base_y + sin(_bob_phase * TAU / BOB_PERIOD) * BOB_AMPLITUDE


## Same 3-arg signature as player / vehicle / breakable
## take_damage, so every existing damage path can hit a balloon
## without a special case. Returns a result Dictionary for tests.
func take_damage(amount: float, attacker_id: int = 0, hit_pos: Vector3 = Vector3.ZERO) -> Dictionary:
	if popped:
		return {"hp": 0.0, "popped": true, "already_popped": true}
	hp = maxf(0.0, hp - amount)
	if hp <= 0.0:
		_pop()
		return {"hp": 0.0, "popped": true, "already_popped": false}
	return {"hp": hp, "popped": false, "already_popped": false}


func is_popped() -> bool:
	return popped


func get_loot_table() -> Array:
	return LOOT_TABLE.duplicate()


## Weighted loot roll: returns [pickup_type, amount].
func roll_loot() -> Array:
	var total: float = 0.0
	for entry in LOOT_TABLE:
		total += float(entry[2])
	var roll: float = randf() * total
	var acc: float = 0.0
	for entry in LOOT_TABLE:
		acc += float(entry[2])
		if roll <= acc:
			return [String(entry[0]), int(entry[1])]
	return [String(LOOT_TABLE[0][0]), int(LOOT_TABLE[0][1])]


func _pop() -> void:
	popped = true
	if _envelope != null:
		_envelope.visible = false
	if _gondola != null:
		_gondola.visible = false
	var host: Node = get_parent()
	if host == null:
		host = self
	# Fabric burst: orange envelope chunks (real RigidBody3D
	# debris with gravity) + a dust puff at the pop point.
	ExplosionForce.spawn_debris(host, global_position, 8, Color(0.95, 0.45, 0.12), 0.35, Vector3(0, 1, 0), 3.0)
	ExplosionFx.spawn_dust_burst(host, global_position, 14, Color(0.95, 0.55, 0.2, 0.8), 0.5)
	_play_3d("explosion", global_position, -6.0)
	_spawn_crate()
	popped_signal.emit(self)


func _spawn_crate() -> void:
	var host: Node = get_parent()
	if host == null:
		return
	_crate = RigidBody3D.new()
	_crate.name = "SupplyCrate"
	_crate.collision_layer = 4
	_crate.collision_mask = 1
	_crate.mass = 8.0
	_crate.gravity_scale = CRATE_GRAVITY_SCALE
	_crate.linear_damp = CRATE_LINEAR_DAMP
	_crate.angular_damp = 0.5
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(CRATE_SIZE, CRATE_SIZE, CRATE_SIZE)
	col.shape = shape
	_crate.add_child(col)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(CRATE_SIZE, CRATE_SIZE, CRATE_SIZE)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.38, 0.16)
	mesh.material_override = mat
	_crate.add_child(mesh)
	# Drogue canopy: orange/white disc above the crate that
	# slows the fall (the damp + gravity_scale do the physics;
	# the canopy is the visual reason for it).
	_crate_canopy = MeshInstance3D.new()
	_crate_canopy.name = "Drogue"
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 1.6
	canopy_mesh.height = 1.0
	_crate_canopy.mesh = canopy_mesh
	var canopy_mat := StandardMaterial3D.new()
	canopy_mat.albedo_color = Color(0.95, 0.85, 0.6)
	_crate_canopy.material_override = canopy_mat
	_crate_canopy.scale = Vector3(1, 0.45, 1)
	_crate_canopy.position = Vector3(0, 1.8, 0)
	_crate.add_child(_crate_canopy)
	host.add_child(_crate)
	_crate.global_position = global_position + Vector3(0, -3.4, 0)
	_crate.linear_velocity = Vector3(_drift_dir.x * DRIFT_SPEED, 0, _drift_dir.z * DRIFT_SPEED)


func _track_crate() -> void:
	if _crate == null or crate_landed:
		return
	if not is_instance_valid(_crate):
		_crate = null
		return
	# Ground contact: the crate is a box of CRATE_SIZE sitting on
	# flat ground (y = 0), so its centre rests at ~0.45 m.
	if _crate.global_position.y <= CRATE_SIZE * 0.5 + 0.05 and _crate.linear_velocity.y <= 0.5:
		_land_crate()


func _land_crate() -> void:
	crate_landed = true
	_crate.freeze = true
	_crate.linear_velocity = Vector3.ZERO
	_crate.angular_velocity = Vector3.ZERO
	# Collapse the drogue onto the crate.
	if _crate_canopy != null and is_instance_valid(_crate_canopy):
		_crate_canopy.scale = Vector3(1.2, 0.12, 1.2)
		_crate_canopy.position = Vector3(0, 0.55, 0)
	var land_pos: Vector3 = _crate.global_position
	var host: Node = get_parent()
	if host == null:
		host = self
	ExplosionFx.spawn_dust_burst(host, land_pos + Vector3(0, 0.2, 0), 18, Color(0.8, 0.7, 0.5, 0.8), 0.4)
	_play_3d("landing_dust", land_pos, 0.0)
	_spawn_loot(land_pos)
	crate_landed_signal.emit(land_pos, loot_spawned)
	# The balloon's job is done; the frozen crate + pickups stay.
	queue_free()


func _spawn_loot(land_pos: Vector3) -> void:
	var host: Node = get_parent()
	if host == null:
		return
	var pickup_script: GDScript = load("res://scripts/pickup.gd")
	if pickup_script == null:
		return
	for i in range(LOOT_ROLLS):
		var rolled: Array = roll_loot()
		var pickup: Node3D = pickup_script.new()
		host.add_child(pickup)
		var angle: float = TAU * float(i) / float(LOOT_ROLLS) + randf_range(-0.3, 0.3)
		var offset := Vector3(cos(angle) * 1.6, 0.0, sin(angle) * 1.6)
		pickup.global_position = land_pos + offset + Vector3(0, 0.6, 0)
		pickup.call("setup", String(rolled[0]), int(rolled[1]))
		_spawned_pickups.append(pickup)
		loot_spawned += 1


func get_crate() -> RigidBody3D:
	return _crate


func spawned_pickups() -> Array:
	return _spawned_pickups.duplicate()


func _play_3d(event: String, pos: Vector3, volume_db: float = 0.0) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var sfx: Node = tree.root.get_node_or_null("Sfx")
	if sfx != null and sfx.has_method("play_3d"):
		sfx.call("play_3d", event, pos, volume_db)
