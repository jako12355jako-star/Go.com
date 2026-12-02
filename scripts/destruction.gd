extends RefCounted
class_name Destruction
## Destructible interiors (INT2) — VoronoiShatter + fallback.
##
## Sources (read first):
##   research-reference/open-source-assets.md §6.1 — VoronoiShatter
##     (MIT, Robert Varadan, pure GDScript, vendored in
##     addons/voronoishatter/ with its LICENSE.md — DO NOT use
##     ShatterKit, it is PAID $19.99).
##   research-reference/mega-houses-interiors.md §6.4 + §10 —
##     the Desert Storm destruction pattern: health tiers per
##     material, crack-stage state machine (0 intact -> 1 cracked
##     -> 2 heavily cracked -> 3 broken), remains + debris,
##     loot-on-break, structural collapse at >=50% supports lost,
##     mobile budgets (max 48 live physics chunks).
##
## HOW IT WORKS
##   * map.gd registers every destructible (walls, furniture,
##     TVs, shelves) with register_destructible() — hp by material
##     tier, kind, house. Walls are also registered with
##     register_wall() so a house can collapse its roof.
##   * Every explosion flows through ExplosionForce.apply_blast
##     (grenade.gd:92, vehicle.gd:225) — ONE hook line at the end
##     of apply_blast calls Destruction.apply_blast() here, so
##     grenades AND vehicle explosions break rooms. Rockets still
##     use the legacy world.explode_grenade path (world.gd is out
##     of scope for this task) — they do NOT trigger destruction
##     until player.gd's rocket sites migrate to apply_blast
##     (see ExplosionForce header hook notes). Documented gap.
##   * Break = Voronoi fracture when it works, grid-cell fracture
##     when it does not (see fracture()). VoronoiShatter is
##     experimental (README: "may crash on some configurations")
##     and needs manifold meshes; Kenney GLBs are manifold boxes
##     in practice, but the fallback guarantees a break always
##     reads as a break. Shards are RigidBody3D with gravity +
##     bounce (real physics, same as ExplosionForce.spawn_debris).
##   * Knock-over: a non-lethal blast tips light furniture
##     (table/chair/sofa/TV/shelf) onto its side instead of
##     breaking it — a grenade in a room knocks the table over.
##   * Crack stages: hp fractions 0.66 / 0.33. Procedural walls
##     darken per stage; GLB furniture puffs dust + cracks sound
##     (its multi-materials are not re-tinted).
##   * Roof collapse: when >=50% of a house's load-bearing walls
##     are broken, the registered roof meshes hide, slabs fall
##     as debris, dust + sound. Scripted collapse, no full sim
##     (mobile budget — R4 §10).
##   * Loot-on-break: shelves/drawers can hide a pickup, spawned
##     on break (R4 §9: "break the shelf, find the stash").
##   * Weapons on the ground: weapon/grenade pickups inside a
##     blast with falloff > 0.5 are destroyed (pickups have no hp
##     system — this is the honest approximation; ammo/health
##     pickups survive).
##   * Budgets: max 48 live physics chunks (shards + debris
##     groups combined); beyond that a break degrades to dust +
##     sound only. Rubble piles: max 12 per house, oldest freed.
##   * Civilians are never touched here — this file only
##     iterates groups "destructible" and "pickup".

## Material health tiers (R4 §10).
const HP_WOOD := 30.0
const HP_PLASTER := 40.0
const HP_GLASS := 5.0
const HP_BRICK := 150.0
const HP_CONCRETE := 300.0
const HP_METAL := 200.0
const HP_TV := 15.0
const HP_FURNITURE := 35.0

const MAX_LIVE_CHUNKS := 48
const MAX_RUBBLE_PER_HOUSE := 12
const SHARD_LIFETIME := 8.0

## house instance id -> {total:int, broken:int, collapsed:bool,
##   roof_nodes:Array, rubble:Array}
static var _houses: Dictionary = {}


static func hp_for_material(material: String) -> float:
	match material:
		"wood":
			return HP_WOOD
		"plaster", "drywall":
			return HP_PLASTER
		"glass":
			return HP_GLASS
		"brick":
			return HP_BRICK
		"concrete":
			return HP_CONCRETE
		"metal":
			return HP_METAL
		"tv":
			return HP_TV
		_:
			return HP_FURNITURE


## Register a destructible node. `collider` is the matching
## StaticBody3D (freed together with the visual on break).
## `loot_type` ("" = none) spawns a pickup on break.
static func register_destructible(node: Node3D, hp: float, kind: String, material: String, house: Node = null, collider: Node = null, loot_type: String = "", loot_amount: int = 30) -> void:
	if node == null:
		return
	node.add_to_group("destructible")
	node.set_meta("dest_hp", hp)
	node.set_meta("dest_max_hp", hp)
	node.set_meta("dest_kind", kind)
	node.set_meta("dest_material", material)
	node.set_meta("dest_stage", 0)
	node.set_meta("dest_knocked", false)
	if house != null:
		node.set_meta("dest_house", house.get_instance_id())
	if collider != null:
		node.set_meta("dest_collider", collider)
	if loot_type != "":
		node.set_meta("dest_loot_type", loot_type)
		node.set_meta("dest_loot_amount", loot_amount)
	# Remember the original colour for crack-stage darkening.
	var mat: Material = _first_material(node)
	if mat is StandardMaterial3D:
		node.set_meta("dest_orig_color", (mat as StandardMaterial3D).albedo_color)


static func register_wall(node: Node3D, house: Node) -> void:
	if house == null:
		return
	var hid: int = house.get_instance_id()
	if not _houses.has(hid):
		_houses[hid] = {"total": 0, "broken": 0, "collapsed": false, "roof_nodes": [], "rubble": []}
	_houses[hid]["total"] = int(_houses[hid]["total"]) + 1


static func register_roof(house: Node, roof_nodes: Array) -> void:
	if house == null:
		return
	var hid: int = house.get_instance_id()
	if not _houses.has(hid):
		_houses[hid] = {"total": 0, "broken": 0, "collapsed": false, "roof_nodes": [], "rubble": []}
	_houses[hid]["roof_nodes"] = roof_nodes


## The blast entry point (called from ExplosionForce.apply_blast).
## Returns counts so a test can assert on them.
static func apply_blast(host: Node, center: Vector3, radius: float, damage: float, owner_id: int = 0) -> Dictionary:
	var result: Dictionary = {
		"destructibles_hit": 0, "destructibles_broken": 0,
		"pickups_destroyed": 0, "walls_broken": 0,
	}
	if host == null:
		return result
	var tree: SceneTree = host.get_tree()
	if tree == null:
		return result
	for node in tree.get_nodes_in_group("destructible"):
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		var body: Node3D = node as Node3D
		var dist: float = body.global_position.distance_to(center)
		if dist > radius:
			continue
		var f: float = ExplosionForce.falloff(dist, radius)
		if f <= 0.0:
			continue
		result["destructibles_hit"] += 1
		var impulse: Vector3 = ExplosionForce.blast_impulse(center, body.global_position, radius, 16.0)
		var was_broken: bool = bool(node.get_meta("dest_hp", 1.0) <= 0.0)
		var broken_now: bool = damage_destructible(host, node, ExplosionForce.damage_falloff(dist, radius, damage), impulse.normalized(), impulse.length())
		if broken_now and not was_broken:
			result["destructibles_broken"] += 1
			if String(node.get_meta("dest_kind", "")) == "wall":
				result["walls_broken"] += 1
	# Weapons / grenades lying on the ground can be destroyed.
	for node in tree.get_nodes_in_group("pickup"):
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		var ptype: String = String(node.get("pickup_type"))
		if not (ptype.begins_with("weapon") or ptype == "grenade"):
			continue
		var body: Node3D = node as Node3D
		var dist: float = body.global_position.distance_to(center)
		if dist > radius:
			continue
		if ExplosionForce.falloff(dist, radius) > 0.5:
			ExplosionForce.spawn_debris(host, body.global_position + Vector3(0, 0.3, 0), 4, Color(0.2, 0.2, 0.2), 0.12, Vector3.UP, 2.0)
			node.queue_free()
			result["pickups_destroyed"] += 1
	return result


## Damage one registered destructible. Returns true if this hit broke it.
static func damage_destructible(host: Node, node: Node, amount: float, blast_dir: Vector3, blast_speed: float) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if not node.has_meta("dest_hp"):
		return false
	var hp: float = float(node.get_meta("dest_hp")) - amount
	node.set_meta("dest_hp", hp)
	if hp <= 0.0:
		break_destructible(host, node, blast_dir, blast_speed)
		return true
	# Crack-stage transitions: dust + crack sound, darken walls.
	var max_hp: float = float(node.get_meta("dest_max_hp", 1.0))
	var stage: int = 0
	if hp < max_hp * 0.33:
		stage = 2
	elif hp < max_hp * 0.66:
		stage = 1
	var old_stage: int = int(node.get_meta("dest_stage", 0))
	if stage > old_stage:
		node.set_meta("dest_stage", stage)
		if node is Node3D:
			var pos: Vector3 = (node as Node3D).global_position
			ExplosionFx.spawn_dust_burst(host, pos + Vector3(0, 0.8, 0), 6, Color(0.75, 0.68, 0.55, 0.5), 0.2)
			Sfx.play_3d("crash", pos, -18.0, randf_range(0.9, 1.1))
		# Procedural walls darken per stage. GLB furniture does NOT
		# darken: its materials are SHARED across every instance
		# of the same PackedScene, so darkening one table would
		# darken every table in the game. GLB props get dust only.
		var kind2: String = String(node.get_meta("dest_kind", ""))
		if kind2 in ["wall", "partition"]:
			var mat: Material = _first_material(node)
			if mat is StandardMaterial3D and node.has_meta("dest_orig_color"):
				var orig: Color = node.get_meta("dest_orig_color")
				(mat as StandardMaterial3D).albedo_color = orig * (0.75 if stage == 1 else 0.55)
	else:
		# Non-lethal blast tips light furniture over (once).
		var kind: String = String(node.get_meta("dest_kind", ""))
		if kind in ["table", "chair", "sofa", "tv", "shelf"] and not bool(node.get_meta("dest_knocked", false)):
			knock_over(node as Node3D, blast_dir)
	return false


## Tip a prop onto its side, away from the blast.
static func knock_over(node: Node3D, blast_dir: Vector3) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.set_meta("dest_knocked", true)
	var flat := Vector3(blast_dir.x, 0, blast_dir.z)
	if flat.length() < 0.01:
		flat = Vector3(0, 0, 1)
	flat = flat.normalized()
	var axis: Vector3 = flat.cross(Vector3.UP).normalized()
	node.rotate(axis, 1.35)
	node.global_position += flat * 0.6 + Vector3(0, 0.1, 0)
	if node.get_tree() != null:
		Sfx.play_3d("crash", node.global_position, -16.0, randf_range(0.9, 1.1))


## Break a destructible: fracture it, spawn remains, maybe loot,
## count the wall toward roof collapse.
static func break_destructible(host: Node, node: Node, blast_dir: Vector3, blast_speed: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	var kind: String = String(node.get_meta("dest_kind", ""))
	var material: String = String(node.get_meta("dest_material", "wood"))
	var pos: Vector3 = (node as Node3D).global_position if node is Node3D else Vector3.ZERO
	var color: Color = _node_color(node)
	# TV flash: glass debris + bright burst.
	if kind == "tv":
		ExplosionFx.spawn_dust_burst(host, pos + Vector3(0, 0.6, 0), 10, Color(0.7, 0.85, 1.0, 0.7), 0.25)
		Sfx.play_3d("crash", pos, -8.0, 1.4)
	# Fracture the visual into physics shards (or debris fallback).
	var shards: int = fracture(host, node as Node3D, color, blast_dir, blast_speed)
	if shards == 0:
		ExplosionForce.spawn_debris(host, pos + Vector3(0, 0.5, 0), 8, color, 0.22, blast_dir, maxf(blast_speed, 3.0))
	# Dust + thud for every break.
	ExplosionFx.spawn_dust_burst(host, pos + Vector3(0, 0.5, 0), 12, Color(0.75, 0.68, 0.55, 0.6), 0.3)
	Sfx.play_3d("crash", pos, -12.0, randf_range(0.85, 1.05))
	# Rubble pile for walls (persists as cover, capped per house).
	if kind == "wall":
		_spawn_rubble(host, node as Node3D, color)
		_count_wall_broken(host, node)
	# Loot-on-break: the stash inside the shelf / drawer.
	if node.has_meta("dest_loot_type"):
		_spawn_break_loot(host, pos, String(node.get_meta("dest_loot_type")), int(node.get_meta("dest_loot_amount", 30)))
	# Free the visual + its collider.
	if node.has_meta("dest_collider"):
		var col: Node = node.get_meta("dest_collider")
		if is_instance_valid(col):
			col.queue_free()
	node.queue_free()


## Fracture `node` into RigidBody3D shards. Tries real Voronoi
## fracture first; falls back to a 2x2x2 grid split when
## Voronoi returns nothing (non-manifold mesh, CSG failure, or
## the 48-chunk budget is exhausted). Returns shard count.
static func fracture(host: Node, node: Node3D, color: Color, blast_dir: Vector3, blast_speed: float) -> int:
	if host == null or node == null or not is_instance_valid(node):
		return 0
	if _live_chunk_count(host) >= MAX_LIVE_CHUNKS:
		return 0
	var mesh_inst: MeshInstance3D = _first_mesh_instance(node)
	if mesh_inst == null or mesh_inst.mesh == null:
		return _grid_fracture(host, node, color, blast_dir, blast_speed)
	var aabb: AABB = mesh_inst.mesh.get_aabb()
	if aabb.size.x < 0.15 or aabb.size.y < 0.15 or aabb.size.z < 0.15:
		return _grid_fracture(host, node, color, blast_dir, blast_speed)
	# --- VoronoiShatter attempt (pure GDScript, CSG clipping) ---
	var gen := VoronoiGenerator.new()
	host.add_child(gen)
	var config := VoronoiGeneratorConfig.new()
	config.random_seed = randi()
	config.num_samples = 10
	var cells: Array = gen.create_from_mesh(mesh_inst, config)
	var made: int = 0
	if cells != null and cells.size() >= 2:
		for cell in cells:
			if made >= 10:
				break
			var vm: VoronoiMesh = cell as VoronoiMesh
			if vm == null or vm.mesh == null or vm.mesh.get_surface_count() == 0:
				continue
			var shard := _make_shard(host, vm.mesh, color, blast_dir, blast_speed)
			if shard != null:
				shard.global_transform = node.global_transform * Transform3D(Basis(), vm.position)
				made += 1
	gen.queue_free()
	if made >= 2:
		return made
	# Voronoi produced too little (or nothing): grid fallback.
	return _grid_fracture(host, node, color, blast_dir, blast_speed)


static func _grid_fracture(host: Node, node: Node3D, color: Color, blast_dir: Vector3, blast_speed: float) -> int:
	var aabb: AABB = _node_aabb(node)
	if aabb.size.length() < 0.1:
		return 0
	var made: int = 0
	for ix in range(2):
		for iy in range(2):
			for iz in range(2):
				if made >= 8 or _live_chunk_count(host) >= MAX_LIVE_CHUNKS:
					break
				var cell_size: Vector3 = aabb.size * 0.5
				var center: Vector3 = aabb.position + Vector3(
					(ix + 0.5) * cell_size.x,
					(iy + 0.5) * cell_size.y,
					(iz + 0.5) * cell_size.z)
				var shard := _make_shard_box(host, cell_size * 0.92, color, blast_dir, blast_speed)
				if shard != null:
					shard.global_transform = node.global_transform * Transform3D(Basis(), center)
					made += 1
	return made


static func _make_shard(host: Node, mesh: ArrayMesh, color: Color, blast_dir: Vector3, blast_speed: float) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.name = "Shard"
	body.collision_layer = 32
	body.collision_mask = 1
	body.mass = 0.6
	body.add_to_group("shard")
	body.add_to_group("debris")
	var phys := PhysicsMaterial.new()
	phys.bounce = 0.3
	phys.friction = 0.9
	body.physics_material_override = phys
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	var s: Vector3 = mesh.get_aabb().size
	shape.size = Vector3(maxf(s.x, 0.08), maxf(s.y, 0.08), maxf(s.z, 0.08))
	col.shape = shape
	body.add_child(col)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	body.add_child(mi)
	host.add_child(body)
	_throw_shard(body, blast_dir, blast_speed)
	_schedule_shard_free(body)
	return body


static func _make_shard_box(host: Node, cell_size: Vector3, color: Color, blast_dir: Vector3, blast_speed: float) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.name = "Shard"
	body.collision_layer = 32
	body.collision_mask = 1
	body.mass = 0.6
	body.add_to_group("shard")
	body.add_to_group("debris")
	var phys := PhysicsMaterial.new()
	phys.bounce = 0.3
	phys.friction = 0.9
	body.physics_material_override = phys
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(maxf(cell_size.x, 0.08), maxf(cell_size.y, 0.08), maxf(cell_size.z, 0.08))
	col.shape = shape
	body.add_child(col)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = shape.size
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	body.add_child(mi)
	host.add_child(body)
	_throw_shard(body, blast_dir, blast_speed)
	_schedule_shard_free(body)
	return body


static func _throw_shard(body: RigidBody3D, blast_dir: Vector3, blast_speed: float) -> void:
	var vel := Vector3(randf_range(-1.0, 1.0), randf_range(0.5, 1.5), randf_range(-1.0, 1.0))
	vel += blast_dir * maxf(blast_speed, 2.0) * randf_range(0.5, 1.0)
	vel += Vector3(randf_range(-2.0, 2.0), randf_range(2.0, 5.0), randf_range(-2.0, 2.0))
	body.linear_velocity = vel
	body.angular_velocity = Vector3(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))


static func _schedule_shard_free(body: RigidBody3D) -> void:
	var tree: SceneTree = body.get_tree()
	if tree == null:
		return
	var timer: SceneTreeTimer = tree.create_timer(SHARD_LIFETIME)
	timer.timeout.connect(_free_shard.bind(body))


static func _free_shard(body: RigidBody3D) -> void:
	if is_instance_valid(body):
		body.queue_free()


static func _live_chunk_count(host: Node) -> int:
	if host == null:
		return 0
	var tree: SceneTree = host.get_tree()
	if tree == null:
		return 0
	return tree.get_nodes_in_group("debris").size() + tree.get_nodes_in_group("shard").size()


static func _spawn_rubble(host: Node, node: Node3D, color: Color) -> void:
	if host == null or node == null:
		return
	var hid: int = int(node.get_meta("dest_house", -1))
	if hid < 0:
		return
	if not _houses.has(hid):
		return
	var rubble: Array = _houses[hid]["rubble"]
	while rubble.size() >= MAX_RUBBLE_PER_HOUSE:
		var old: Node = rubble.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var pile := StaticBody3D.new()
	pile.name = "Rubble"
	pile.collision_layer = 1
	pile.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(randf_range(0.9, 1.4), 0.35, randf_range(0.7, 1.1))
	col.shape = shape
	pile.add_child(col)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = shape.size
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color * 0.8
	mi.material_override = mat
	pile.add_child(mi)
	host.add_child(pile)
	pile.global_position = node.global_position + Vector3(0, 0.18, 0)
	pile.rotation.y = randf() * TAU
	rubble.append(pile)


static func _count_wall_broken(host: Node, node: Node) -> void:
	var hid: int = int(node.get_meta("dest_house", -1))
	if hid < 0 or not _houses.has(hid):
		return
	_houses[hid]["broken"] = int(_houses[hid]["broken"]) + 1
	var total: int = int(_houses[hid]["total"])
	var broken: int = int(_houses[hid]["broken"])
	if total > 0 and broken * 2 >= total and not bool(_houses[hid]["collapsed"]):
		_collapse_roof(host, node)


## Scripted roof collapse (R4 §10): roof meshes hide, slabs
## fall as debris, dust + sound. No full structural sim.
static func _collapse_roof(host: Node, node: Node) -> void:
	var hid: int = int(node.get_meta("dest_house", -1))
	if hid < 0 or not _houses.has(hid):
		return
	_houses[hid]["collapsed"] = true
	var roof_nodes: Array = _houses[hid]["roof_nodes"]
	var pos: Vector3 = Vector3.ZERO
	if node is Node3D:
		pos = (node as Node3D).global_position
	for rn in roof_nodes:
		if is_instance_valid(rn) and rn is Node3D:
			(rn as Node3D).visible = false
	if host != null:
		ExplosionForce.spawn_debris(host, pos + Vector3(0, 2.5, 0), 10, Color(0.5, 0.4, 0.3), 0.4, Vector3(0, 0.4, 0), 4.0)
		ExplosionFx.spawn_dust_burst(host, pos + Vector3(0, 1.5, 0), 24, Color(0.75, 0.68, 0.55, 0.7), 0.6)
		Sfx.play_3d("crash", pos, -6.0, 0.8)
		print("Destruction: roof collapsed for house ", hid)


static func _spawn_break_loot(host: Node, pos: Vector3, ptype: String, amount: int) -> void:
	if host == null:
		return
	var pickup_script: GDScript = load("res://scripts/pickup.gd") as GDScript
	if pickup_script == null:
		return
	var pickup: Node3D = pickup_script.new() as Node3D
	host.add_child(pickup)
	pickup.global_position = pos + Vector3(0, 0.6, 0)
	pickup.setup(ptype, amount)


# --- helpers ---

static func _first_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		if child is MeshInstance3D:
			return child as MeshInstance3D
		var found: MeshInstance3D = _first_mesh_instance(child)
		if found != null:
			return found
	return null


static func _first_material(node: Node) -> Material:
	var mi: MeshInstance3D = _first_mesh_instance(node)
	if mi == null:
		return null
	if mi.material_override != null:
		return mi.material_override
	if mi.mesh != null and mi.mesh.get_surface_count() > 0:
		return mi.mesh.surface_get_material(0)
	return null


static func _node_color(node: Node) -> Color:
	var mat: Material = _first_material(node)
	if mat is StandardMaterial3D:
		return (mat as StandardMaterial3D).albedo_color
	if node.has_meta("dest_orig_color"):
		return node.get_meta("dest_orig_color")
	return Color(0.6, 0.5, 0.4)


static func _node_aabb(node: Node3D) -> AABB:
	var mi: MeshInstance3D = _first_mesh_instance(node)
	if mi != null and mi.mesh != null:
		return mi.mesh.get_aabb()
	return AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1, 1))
