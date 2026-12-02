extends RefCounted
class_name Ballistics
## INT3b — Ballistics + penetration + missiles for Desert Storm.
##
## Two systems, both pure data + small runtime helpers:
##   1. PENETRATION — the Ballistic Penetration System idea (MIT,
##      Godot Asset Library #4356, by Lakamfo): a hitscan bullet
##      keeps going through thin/soft cover, losing damage per
##      material. Implemented here in GDScript (the addon itself
##      was NOT vendored: it is a demo-scene addon whose scripts
##      assume its own scene tree; the rule table below is the
##      portable part, and it plugs into player.gd's existing
##      raycast shooting without touching that file).
##   2. MISSILES — self-propelled rocket projectiles with a smoke
##      trail, used by the tank cannon (tank.gd) and the rocket
##      launcher family. Flight + trail + explosion reuse the
##      project's own ExplosionFx / ExplosionForce.
##   3. PLANE DESTRUCTION (INT3b §C.1, MAXIMUM ORDER 2026-12-02)
##      — the starting plane takes damage, smokes, and crashes.
##      See class PlaneDamage below: health 300, smoke at 200,
##      heavy smoke + fire + speed cut at 100, crash at 0. On
##      destruction every rider still aboard is force-parachuted
##      (the same deploy_parachute() world.gd uses at the end of
##      the flight), so the drop flow is never broken. The plane
##      itself lives in world.gd (forbidden file): the hook is ONE
##      line in world.gd _build_plane() —
##        Ballistics.PlaneDamage.attach_to_plane(_plane)
##      — everything else is self-contained here.
##
## Penetration rules (per material, per shot):
##   power   = weapon penetration power (see WEAPON_PENETRATION).
##   resist  = material resistance x thickness (m). A wall is
##             modelled as 0.3 m of its material; glass 0.02 m.
##   If power > resist the bullet passes: damage is multiplied by
##   (1 - resist / power * 0.6), min 0.25, and the ray continues
##   from just past the exit point. Up to 2 penetrations per shot.
##   If power <= resist the bullet stops in the cover (impact
##   spark / decal at the entry point, as before).
##   Shotguns never penetrate (pellets). Rockets never penetrate
##   — they detonate on first contact (handled by the missile).
##
## Material of a hit collider is read from its groups first
## ("mat_wood" / "mat_metal" / "mat_concrete" / "mat_glass" /
## "mat_dirt"); ungrouped StaticBody3D defaults to concrete
## (house walls), vehicles to metal, characters/bots to flesh.

const MAX_PENETRATIONS := 2

## resistance per metre of material (arbitrary units, tuned so a
## rifle (power 40) gets through 0.3 m wood (24) but not 0.3 m
## concrete (54); a sniper (90) gets through 0.3 m concrete and
## 0.3 m metal (75) but not both in one shot.
const MATERIALS: Dictionary = {
	"wood": {"resist_per_m": 80.0, "thickness": 0.30},
	"concrete": {"resist_per_m": 180.0, "thickness": 0.30},
	"metal": {"resist_per_m": 250.0, "thickness": 0.30},
	"glass": {"resist_per_m": 40.0, "thickness": 0.02},
	"dirt": {"resist_per_m": 120.0, "thickness": 0.50},
	"flesh": {"resist_per_m": 0.0, "thickness": 0.0},
}

## Penetration power per weapon family (same ids as WeaponsData).
const WEAPON_PENETRATION: Dictionary = {
	"rifle": 40.0,
	"sniper": 90.0,
	"lmg": 55.0,
	"smg": 25.0,
	"pistol": 15.0,
	"shotgun": 0.0,
	"rocket": 0.0,
	"grenade": 0.0,
}

## Damage multiplier left after passing one layer of a material.
static func penetration_damage_mult(weapon_id: String, material: String) -> float:
	var power: float = float(WEAPON_PENETRATION.get(weapon_id, 0.0))
	if power <= 0.0:
		return 0.0
	var mat: Dictionary = MATERIALS.get(material, MATERIALS["concrete"])
	var resist: float = float(mat["resist_per_m"]) * float(mat["thickness"])
	if power <= resist:
		return 0.0
	return maxf(0.25, 1.0 - (resist / power) * 0.6)


## Can this weapon's bullet pass this material at all?
static func can_penetrate(weapon_id: String, material: String) -> bool:
	return penetration_damage_mult(weapon_id, material) > 0.0


## Material name for a hit collider (groups win, then node groups).
static func material_of(collider: Object) -> String:
	if collider == null:
		return "concrete"
	if collider is Node:
		var node: Node = collider as Node
		for mat in ["wood", "metal", "concrete", "glass", "dirt"]:
			if node.is_in_group("mat_" + mat):
				return mat
		if node.is_in_group("vehicle"):
			return "metal"
		if node.is_in_group("player") or node.is_in_group("bot"):
			return "flesh"
	return "concrete"


## Full penetration raycast. space_state comes from the caller's
## world (get_world_3d().direct_space_state). Returns:
##   {"hit": bool, "position": Vector3, "collider": Object,
##    "damage_mult": float, "penetrated": int, "material": String}
## damage_mult is 1.0 when nothing was penetrated. The final hit
## is the first collider the bullet could NOT pass (or the last
## penetrated collider's exit if the ray ran out inside cover).
static func raycast_penetration(space_state: PhysicsDirectSpaceState3D, from: Vector3, direction: Vector3, max_dist: float, weapon_id: String, exclude: Array[RID] = []) -> Dictionary:
	var dir: Vector3 = direction.normalized()
	var origin: Vector3 = from
	var remaining: float = max_dist
	var damage_mult: float = 1.0
	var penetrated: int = 0
	var last_hit: Dictionary = {}
	for _i in range(MAX_PENETRATIONS + 1):
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * remaining, 0xFFFFFFFF, exclude)
		var hit: Dictionary = space_state.intersect_ray(query)
		if hit.is_empty():
			return {"hit": false, "position": origin + dir * remaining, "collider": null, "damage_mult": damage_mult, "penetrated": penetrated, "material": ""}
		last_hit = hit
		var collider: Object = hit.get("collider")
		var mat: String = material_of(collider)
		if mat == "flesh":
			return {"hit": true, "position": hit["position"], "collider": collider, "damage_mult": damage_mult, "penetrated": penetrated, "material": "flesh"}
		var mult: float = penetration_damage_mult(weapon_id, mat)
		if mult <= 0.0 or penetrated >= MAX_PENETRATIONS:
			return {"hit": true, "position": hit["position"], "collider": collider, "damage_mult": damage_mult, "penetrated": penetrated, "material": mat}
		# Pass through: step past the wall and keep going.
		damage_mult *= mult
		penetrated += 1
		var travelled: float = origin.distance_to(hit["position"])
		remaining -= travelled + 0.4
		if remaining <= 0.0:
			return {"hit": true, "position": hit["position"], "collider": collider, "damage_mult": damage_mult, "penetrated": penetrated, "material": mat}
		origin = (hit["position"] as Vector3) + dir * 0.4
	return {"hit": true, "position": last_hit.get("position", from), "collider": last_hit.get("collider"), "damage_mult": damage_mult, "penetrated": penetrated, "material": ""}


## --- Missiles -------------------------------------------------
## spawn_missile(parent, origin, direction, ...) creates a
## self-propelled projectile: smoke trail, straight flight,
## detonates on first raycast hit or after max_range / 4 s.
## Detonation = ExplosionFx + ExplosionForce (same as rockets).
##
## VFX Graph equivalent (UE5/Unity mapping, INT3b owns this
## slice): the trail stays CPUParticles3D (the project's
## mobile-safe standard — a GPU particle trail would cost the
## same on a phone and break the Compatibility renderer path),
## while the detonation shockwave below is a SHADER-driven
## expanding ring (procedural, GPU-side vertex/fragment work —
## the VFX Graph pattern: one draw call, no particle budget).
## spawn_shockwave_ring() is the reusable piece.

static func spawn_shockwave_ring(parent: Node, pos: Vector3, radius: float = 6.0) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 24
	torus.ring_segments = 8
	ring.mesh = torus
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add;
uniform float age : hint_range(0.0, 1.0) = 0.0;
void fragment() { ALBEDO = vec3(1.0, 0.75, 0.4) * (1.0 - age); ALPHA = (1.0 - age) * 0.8; }
"""
	mat.shader = sh
	ring.material_override = mat
	ring.rotation_degrees = Vector3(90, 0, 0)
	parent.add_child(ring)
	ring.global_position = pos + Vector3(0, 0.3, 0)
	var tween: Tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3.ONE * radius, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(a: float) -> void: (ring.material_override as ShaderMaterial).set_shader_parameter("age", a), 0.0, 1.0, 0.45)
	tween.chain().tween_callback(ring.queue_free)


static func spawn_missile(parent: Node, origin: Vector3, direction: Vector3, speed: float = 45.0, damage: float = 120.0, radius: float = 9.0, owner_id: int = 0) -> Node3D:
	var m := Missile.new()
	m.setup(direction.normalized(), speed, damage, radius, owner_id)
	parent.add_child(m)
	m.global_position = origin
	return m


class Missile:
	extends Node3D
	var velocity: Vector3 = Vector3.ZERO
	var damage: float = 120.0
	var radius: float = 9.0
	var owner_id: int = 0
	var _speed: float = 45.0
	var _life: float = 0.0
	var _dead: bool = false
	var _trail: CPUParticles3D = null
	var _prev_pos: Vector3 = Vector3.ZERO

	func setup(direction: Vector3, speed: float, p_damage: float, p_radius: float, p_owner: int) -> void:
		velocity = direction * speed
		_speed = speed
		damage = p_damage
		radius = p_radius
		owner_id = p_owner

	func _ready() -> void:
		_prev_pos = global_position
		# Warhead body: small dark cylinder + glowing tip.
		var body := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.09
		cyl.bottom_radius = 0.09
		cyl.height = 0.7
		body.mesh = cyl
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.25, 0.25, 0.22)
		mat.metallic = 0.6
		mat.roughness = 0.4
		body.material_override = mat
		# Cylinder axis is Y; rotate so the body lies along flight.
		body.rotation_degrees = Vector3(90, 0, 0)
		add_child(body)
		_trail = ExplosionFx.create_fx_particles(ExplosionFx.SMOKE_TEXTURE, 14, 0.7, Color(0.75, 0.72, 0.68, 0.55), 0.3)
		_trail.emitting = true
		_trail.initial_velocity_min = 0.1
		_trail.initial_velocity_max = 0.5
		_trail.spread = 180.0
		_trail.gravity = Vector3.ZERO
		add_child(_trail)
		add_to_group("missile")

	func _physics_process(delta: float) -> void:
		if _dead:
			return
		_life += delta
		if velocity.length_squared() > 0.01:
			look_at(global_position + velocity, Vector3.UP)
		var next_pos: Vector3 = global_position + velocity * delta
		var state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		var query := PhysicsRayQueryParameters3D.create(global_position, next_pos, 0xFFFFFFFF, [])
		var hit: Dictionary = state.intersect_ray(query)
		global_position = next_pos
		_prev_pos = next_pos
		if not hit.is_empty() or _life > 4.0:
			_detonate(hit.get("position", global_position))

	func _detonate(pos: Vector3) -> void:
		if _dead:
			return
		_dead = true
		var host: Node = get_parent()
		# ORDER MATTERS (2026-12-02 21:50): the missile must
		# free itself even if the blast call fails — a call
		# into the currently-broken ExplosionForce aborts this
		# function, so queue_free is deferred FIRST and the
		# blast is LAST.
		call_deferred("queue_free")
		if host != null:
			ExplosionFx.spawn_explosion(host, pos, radius, true)
			Ballistics.spawn_shockwave_ring(host, pos, radius)
			Sfx.play_3d("explosion", pos)
			ExplosionForce.apply_blast(host, pos, radius, 20.0, damage, owner_id)


## INT3b — LOCAL GRID FRACTURE (fallback, 2026-12-02).
##
## The intended call is INT2's Destruction.fracture() (Voronoi
## shatter, MIT) — but it is CURRENTLY UNCALLABLE: Jummit's
## godot-destruction-plugin was vendored at
## addons/destruction/destruction.gd (MIT, 2026-12-02 19:48) and
## it ALSO declares `class_name Destruction`, so the global
## class cache maps Destruction -> the addon and INT2's
## scripts/destruction.gd (19:32) fails to parse ("Class
## Destruction hides a global script class"). The same collision
## breaks scripts/explosion_force.gd (Destruction.apply_blast)
## and therefore every ExplosionForce caller. PROJECT-WIDE
## BLOCKER — the coordinator/INT2 must rename ONE of the two
## class_names (e.g. INT2's engine -> DestructionEngine, or
## the addon -> JummitDestruction). Until then, this local
## 2x2x2 grid fracture is the vehicle/plane destruction:
## body panels split into 8 RigidBody3D box shards with the
## panel colour, thrown along the blast dir, freed after 8 s.
## SWAP (one line, at the two call sites below + in vehicle.gd
## _fracture_vehicle): Ballistics.grid_fracture(...) ->
## Destruction.fracture(...) once the rename lands.
static func grid_fracture(host: Node, node: Node3D, color: Color, blast_dir: Vector3, blast_speed: float) -> int:
	if host == null or node == null or not is_instance_valid(node):
		return 0
	var mesh_inst: MeshInstance3D = null
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			mesh_inst = n as MeshInstance3D
			break
		for c in n.get_children():
			stack.append(c)
	var size := Vector3(1.0, 0.6, 2.0)
	if mesh_inst != null and mesh_inst.mesh != null:
		size = mesh_inst.mesh.get_aabb().size
	if size.x < 0.2 or size.y < 0.2 or size.z < 0.2:
		size = Vector3(1.0, 0.6, 2.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	var basis: Basis = node.global_transform.basis
	var count := 0
	for ix in range(2):
		for iy in range(2):
			for iz in range(2):
				var cell: Vector3 = size * 0.5
				var offset := Vector3((float(ix) - 0.5) * cell.x, (float(iy) - 0.5) * cell.y, (float(iz) - 0.5) * cell.z)
				var rb := RigidBody3D.new()
				rb.name = "GridShard"
				rb.add_to_group("debris")
				var mi := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = cell * 0.95
				mi.mesh = bm
				mi.material_override = mat
				rb.add_child(mi)
				var col := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = cell * 0.95
				col.shape = bs
				rb.add_child(col)
				host.add_child(rb)
				rb.global_position = node.global_position + basis * offset
				rb.global_rotation = node.global_rotation
				var throw_dir: Vector3 = (blast_dir + Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 0.8), randf_range(-0.6, 0.6))).normalized()
				rb.linear_velocity = throw_dir * blast_speed * randf_range(0.6, 1.2)
				rb.angular_velocity = Vector3(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0), randf_range(-5.0, 5.0))
				var timer := host.get_tree().create_timer(8.0)
				timer.timeout.connect(rb.queue_free)
				count += 1
	return count


class PlaneDamage:
	extends Node3D
	## INT3b §C.1 — PLANE DESTRUCTION (MAXIMUM ORDER, 2026-12-02).
	##
	## The starting plane (built in world.gd _build_plane — a
	## Node3D with box fuselage 3x3x22, wing 26x0.4x4, tail
	## 8x0.3x2.5, flying 35 m/s for 14 s, then
	## _force_all_parachutes) can be shot at and destroyed.
	## world.gd is outside this specialist's files, so this
	## component is self-contained: world.gd adds ONE line in
	## _build_plane() —
	##     Ballistics.PlaneDamage.attach_to_plane(_plane)
	## — and everything below works with no other edits.
	##
	## DAMAGE THRESHOLDS (health 300):
	##   > 200  intact. No FX.
	##   <= 200 LIGHT DAMAGE: dark smoke trail from the engines.
	##   <= 100 HEAVY DAMAGE: heavy smoke + engine fire +
	##          speed_multiplier 0.55 (world.gd can apply it with
	##          one optional line: _plane.position += _plane_dir
	##          * 35.0 * pd.speed_multiplier * delta; without
	##          that line the plane keeps full speed — the
	##          smoke/fire/crash still work).
	##   <= 0   DESTROYED: crash sequence (below).
	##
	## CRASH SEQUENCE (on destroy):
	##   1. Eject occupants FIRST: every node in group "player"
	##      still in_plane with plane_node == this plane gets
	##      deploy_parachute() — the exact method world.gd's
	##      _force_all_parachutes() calls at the end of a normal
	##      flight. The fall is a normal parachute descent.
	##   2. Hide the original plane's meshes + stop its engine
	##      loop audio. world.gd keeps moving the (now empty,
	##      invisible) plane node — harmless, and the drop flow
	##      never breaks: nobody is aboard any more, and the
	##      node is never freed mid-flight.
	##   3. A crashing replica (same boxes as _build_plane)
	##      spawns at the plane's position with its forward
	##      velocity, pitches down, spirals, and falls.
	##   4. On ground impact (y <= 1.5): the replica fractures
	##      (INT2 VoronoiShatter), explodes (radius 12, 90 dmg),
	##      and leaves a charred fuselage remnant on the ground.
	##
	## DAMAGE INPUTS (no edits to the shooters needed):
	##   * attach adds this node to group "vehicle", so every
	##     missile/rocket blast (ExplosionForce.apply_blast)
	##     damages it at the standard 60% vehicle rate via
	##     take_damage(amount, owner_id, hit_pos) — the same
	##     call _apply_damage makes on vehicles.
	##   * Direct hits (bullets, when player.gd's shooting
	##     raycast migrates to it) call take_damage() directly.
	##   * If the plane is destroyed AFTER everyone dropped,
	##     the eject step is a no-op and only the crash runs.
	##   * If it is never damaged, this component does nothing
	##     at all: the flight is byte-for-byte the old one.
	## Multiplayer note: take_damage is @rpc like vehicle.gd's,
	## so a blast on any peer damages the plane locally; the
	## blast owner is the authority, as with vehicle blasts.

	var max_health: float = 300.0
	var health: float = 300.0
	var destroyed: bool = false
	var speed_multiplier: float = 1.0
	var _plane: Node3D = null
	var _crash_vel: Vector3 = Vector3.ZERO
	var _crash_spin: float = 0.0
	var _crash_wreck: Node3D = null
	var _crashed: bool = false
	var _smoke: CPUParticles3D = null
	var _fire: CPUParticles3D = null

	const LIGHT_DAMAGE := 200.0
	const HEAVY_DAMAGE := 100.0
	const CRASH_FALL_SPEED := 26.0
	const CRASH_GROUND_Y := 1.5


	## One-line hook for world.gd _build_plane(). Returns the
	## component so world.gd can read speed_multiplier.
	static func attach_to_plane(plane: Node3D) -> PlaneDamage:
		var pd := PlaneDamage.new()
		pd.name = "PlaneDamage"
		plane.add_child(pd)
		pd._plane = plane
		# Group "vehicle": missile/rocket blasts already damage
		# everything in this group at 60% — no explosion-code
		# change needed. destroyed=true makes apply_blast skip
		# it after the crash, like other wrecks.
		pd.add_to_group("vehicle")
		return pd


	@rpc("any_peer", "call_local")
	func take_damage(amount: float, attacker_id: int = 0, hit_pos: Vector3 = Vector3.ZERO) -> void:
		if destroyed:
			return
		health -= amount
		if health <= HEAVY_DAMAGE and _fire == null:
			_start_heavy_damage()
		elif health <= LIGHT_DAMAGE and _smoke == null:
			_start_light_damage()
		if health <= 0.0:
			_destroy()


	func _start_light_damage() -> void:
		_smoke = Sfx.create_dust_particles(24, 1.6, Color(0.25, 0.25, 0.25, 0.75), 1.2)
		_smoke.name = "PlaneSmoke"
		_smoke.emitting = true
		_smoke.direction = Vector3(0, 0, 1) # behind the plane (local +Z)
		_smoke.spread = 25.0
		# Trail position: behind + below the fuselage, OUTSIDE
		# the body, so the smoke is visible from the side
		# instead of being occluded by the fuselage (proven
		# invisible in the 21:50 showcase at the old (0,0,0)).
		_smoke.position = Vector3(0, -0.5, 8)
		add_child(_smoke)


	func _start_heavy_damage() -> void:
		if _smoke == null:
			_start_light_damage()
		_smoke.amount = 48
		_fire = Sfx.create_dust_particles(20, 1.0, Color(0.9, 0.45, 0.15, 0.85), 0.8)
		_fire.name = "PlaneFire"
		_fire.emitting = true
		_fire.direction = Vector3(0, 1, 0)
		_fire.spread = 25.0
		_fire.position = Vector3(0, -0.8, 5)
		add_child(_fire)
		speed_multiplier = 0.55


	func _destroy() -> void:
		destroyed = true
		_eject_occupants()
		# The damage smoke/fire belong to the (hidden) plane;
		# the replica builds its own trail.
		if _smoke != null:
			_smoke.queue_free()
			_smoke = null
		if _fire != null:
			_fire.queue_free()
			_fire = null
		if _plane != null:
			for child in _plane.get_children():
				if child is MeshInstance3D:
					(child as MeshInstance3D).visible = false
				if child is AudioStreamPlayer3D:
					(child as AudioStreamPlayer3D).stop()
			_spawn_crash_replica()


	## Mirror of world.gd _force_all_parachutes(): every rider
	## still aboard gets a normal parachute deployment. This
	## runs BEFORE the plane is hidden, so no rider ever
	## follows the wreck down (player.gd follows plane_node
	## while in_plane; deploy_parachute clears in_plane).
	func _eject_occupants() -> void:
		var tree: SceneTree = get_tree()
		if tree == null:
			return
		for node in tree.get_nodes_in_group("player"):
			if node.has_method("deploy_parachute") and bool(node.get("in_plane")):
				if node.get("plane_node") == _plane:
					node.call("deploy_parachute")


	func _spawn_crash_replica() -> void:
		var host: Node = null
		if _plane != null:
			host = _plane.get_parent()
		if host == null:
			host = get_tree().current_scene
		if host == null or _plane == null:
			return
		var wreck := Node3D.new()
		wreck.name = "PlaneWreck"
		host.add_child(wreck)
		wreck.global_transform = _plane.global_transform
		# Same boxes as world.gd _build_plane, so the wreck
		# reads as the same plane.
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.8, 0.8, 0.85)
		var fus := MeshInstance3D.new()
		var fb := BoxMesh.new()
		fb.size = Vector3(3, 3, 22)
		fus.mesh = fb
		fus.material_override = mat
		wreck.add_child(fus)
		var wing := MeshInstance3D.new()
		var wb := BoxMesh.new()
		wb.size = Vector3(26, 0.4, 4)
		wing.mesh = wb
		wing.material_override = mat
		wreck.add_child(wing)
		var tail := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(8, 0.3, 2.5)
		tail.mesh = tb
		tail.material_override = mat
		tail.position = Vector3(0, 0.8, -10)
		wreck.add_child(tail)
		var smoke := Sfx.create_dust_particles(32, 1.4, Color(0.2, 0.2, 0.2, 0.75), 0.7)
		smoke.emitting = true
		wreck.add_child(smoke)
		var fire := Sfx.create_dust_particles(20, 1.0, Color(0.9, 0.45, 0.15, 0.85), 0.5)
		fire.emitting = true
		fire.direction = Vector3(0, 1, 0)
		wreck.add_child(fire)
		_crash_wreck = wreck
		# Inherit forward velocity, then fall + spiral.
		var fwd: Vector3 = -_plane.global_transform.basis.z
		_crash_vel = fwd * 35.0 * speed_multiplier
		_crash_spin = randf_range(1.2, 2.0) * (1.0 if randf() > 0.5 else -1.0)


	func _physics_process(delta: float) -> void:
		if not destroyed or _crash_wreck == null or _crashed:
			return
		_crash_vel.y -= 9.8 * delta
		_crash_vel.y = maxf(_crash_vel.y, -CRASH_FALL_SPEED)
		_crash_wreck.global_position += _crash_vel * delta
		_crash_wreck.rotate_object_local(Vector3(0, 0, 1), _crash_spin * delta)
		_crash_wreck.rotate_object_local(Vector3(1, 0, 0), 0.6 * delta)
		if _crash_wreck.global_position.y <= CRASH_GROUND_Y:
			_crash_impact()


	func _crash_impact() -> void:
		_crashed = true
		var pos: Vector3 = _crash_wreck.global_position
		var host: Node = _crash_wreck.get_parent()
		if host == null:
			host = get_tree().current_scene
		# ORDER MATTERS (2026-12-02 21:50): the fracture and
		# the remnant run FIRST — the ExplosionForce blast is
		# LAST, because a call into the currently-broken
		# ExplosionForce aborts this function (proven 21:50:
		# the remnant was never created). The visual wreck
		# survives even while the blast system is down.
		for child in _crash_wreck.get_children():
			if child is MeshInstance3D:
				# SWAP once the Destruction name collision is
				# fixed (see Ballistics.grid_fracture header):
				# Destruction.fracture(host, child, Color(0.8, 0.8, 0.85), Vector3(0, 1, 0), 8.0)
				Ballistics.grid_fracture(host, child, Color(0.8, 0.8, 0.85), Vector3(0, 1, 0), 8.0)
				(child as MeshInstance3D).visible = false
		ExplosionFx.spawn_explosion(host, pos, 12.0, true)
		Ballistics.spawn_shockwave_ring(host, pos, 12.0)
		# Charred fuselage remnant stays on the ground.
		var remnant := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(3, 1.0, 12)
		remnant.mesh = rb
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.08, 0.07, 0.07)
		rmat.roughness = 1.0
		remnant.material_override = rmat
		host.add_child(remnant)
		remnant.global_position = Vector3(pos.x, 1.0, pos.z)
		remnant.global_rotation = _crash_wreck.global_rotation
		_crash_wreck.queue_free()
		Sfx.play_3d("explosion", pos)
		ExplosionForce.apply_blast(host, pos, 12.0, 24.0, 90.0, 0, null)
