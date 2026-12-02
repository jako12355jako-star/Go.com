extends RefCounted
class_name ExplosionForce
## Shared blast physics (Physics Specialist P1).
##
## ONE place for every explosion's *physics* — force + damage
## falloff + knockback + debris. Presentation (flash / light /
## fire / smoke / shockwave / sound / shake) stays in
## ExplosionFx; this file only moves and hurts things.
## All art here is Godot primitives — nothing copied from any game.
##
## API (callable from any script, no autoload, no scene edits):
##   ExplosionForce.apply_blast(host, center, radius, force, damage, owner_id)
##   ExplosionForce.spawn_debris(parent, pos, count, color, size, blast_dir, blast_speed)
##   ExplosionForce.blast_impulse(center, pos, radius, force) -> Vector3
##   ExplosionForce.damage_falloff(dist, radius, damage) -> float
##
## Falloff: full force/damage at the centre, zero at `radius`
## (linear). Impulse has an upward bias so bodies are thrown
## up-and-out, not just slid along the ground.
##
## WHAT IS REAL vs APPROXIMATED (honest):
##   * Player (player.gd): REAL velocity impulse + knockdown
##     state (see apply_knockback) — the player's own movement
##     code preserves velocity, so the throw is genuine.
##   * RigidBody3D debris: REAL — linear/angular velocity,
##     gravity, bounce (PhysicsMaterial), they tumble and rest.
##   * Vehicles: damage is real (take_damage); the shove is a
##     small positional nudge (apply_blast_shove) because the
##     arcade vehicle controller overwrites velocity every frame
##     (velocity = forward * speed), so a velocity impulse would
##     vanish in one frame. A true vehicle throw needs the
##     vehicle controller to carry a blast velocity — out of
##     scope for this file (vehicle.gd is blast/destruction
##     sections only).
##   * Bots / adult civilians: damage is real; the throw is a
##     positional shove approximation, because bot.gd and
##     civilian.gd overwrite velocity.x/z every physics frame
##     from their AI steering, so a velocity impulse would also
##     vanish in one frame. A true throw needs a
##     `_knockback_velocity` added to bot.gd / civilian.gd and
##     blended into their movement — documented as a hook for
##     the integration specialist (see HOOKS below).
##   * Civilians are adults only — no children exist in this
##     game (user order 2026-12-02), so there is nothing here
##     to skip: every civilian in the blast takes damage.
##   * Knockdown is NOT a full ragdoll: the character is knocked
##     down (velocity impulse + brief no-input fall/get-up state
##     + camera shake, rig tilts). No jointed ragdoll exists in
##     this project and faking one with primitives would look
##     worse than the honest approximation.
##
## HOOKS FOR THE INTEGRATION SPECIALIST (files P1 may not edit):
##   weapons.gd / player.gd rocket path and world.gd
##   explode_grenade(): see the exact lines at the bottom of
##   this file (HOOK LINES section). world.explode_grenade is
##   left untouched and still works — it is the legacy damage
##   path for rockets until the integration specialist swaps
##   those two call sites to apply_blast().
##   bot.gd / civilian.gd knockback (optional, for a true throw):
##     add `var _knockback_vel: Vector3 = Vector3.ZERO`, decay it
##     in _physics_process (`_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 20.0 * delta)`)
##     and add it to velocity before move_and_slide(); then
##     ExplosionForce can call `body.apply_knockback(impulse, falloff)`
##     on bots/civilians the same way it does on the player.

## Close-range blast: full throw speed (m/s) at the centre.
const DEFAULT_FORCE := 16.0
## Upward bias added to every impulse (fraction of `force`).
const UP_BIAS := 0.45
## Falloff above this => knockdown (not just a shove).
const KNOCKDOWN_FALLOFF := 0.55
## How far a bot/civilian shove moves them at full falloff (m).
const SHOVE_DISTANCE := 1.6
## How far a vehicle nudge moves it at full falloff (m).
const VEHICLE_SHOVE := 0.6
## Debris defaults.
const DEBRIS_LIFETIME := 4.5
const DEBRIS_FADE_TIME := 1.0


## Linear falloff 1.0 at the centre -> 0.0 at `radius`.
static func falloff(dist: float, radius: float) -> float:
	if radius <= 0.0:
		return 0.0
	return clampf(1.0 - dist / radius, 0.0, 1.0)


## Damage with the same falloff curve world.explode_grenade uses:
## damage * (1 - d/radius * 0.6), so edge hits still hurt.
static func damage_falloff(dist: float, radius: float, damage: float) -> float:
	if radius <= 0.0:
		return 0.0
	return damage * (1.0 - clampf(dist / radius, 0.0, 1.0) * 0.6)


## Velocity impulse (m/s) a body at `pos` receives from a blast at
## `center`: radial direction + upward bias, scaled by falloff.
## Returns Vector3.ZERO outside the radius.
static func blast_impulse(center: Vector3, pos: Vector3, radius: float, force: float) -> Vector3:
	var to_body: Vector3 = pos - center
	var dist: float = to_body.length()
	var f: float = falloff(dist, radius)
	if f <= 0.0:
		return Vector3.ZERO
	var dir: Vector3 = to_body / maxf(dist, 0.001)
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3(0, 0, 1)
	dir = dir.normalized()
	var impulse: Vector3 = dir * force * f
	impulse.y = force * UP_BIAS * f
	return impulse


## The shared blast. `host` is any node inside the game tree
## (used only for the SceneTree + group lookups).
## Applies, in radius order: players/bots (damage + throw +
## knockdown), adult civilians (damage + shove + scare),
## vehicles (damage + nudge), breakables
## (damage -> debris with blast bias), existing debris (thrown
## again). Returns a result Dictionary with hit counts, so a
## smoke test can assert on it without reading the scene.
## `exclude` is never hit (the exploding vehicle itself).
static func apply_blast(host: Node, center: Vector3, radius: float, force: float, damage: float, owner_id: int = 0, exclude: Node = null) -> Dictionary:
	var result: Dictionary = {
		"players_hit": 0, "vehicles_hit": 0, "breakables_hit": 0,
		"civilians_hit": 0, "debris_thrown": 0,
	}
	if host == null:
		return result
	var tree: SceneTree = host.get_tree()
	if tree == null:
		return result
	var multiplayer_active: bool = _is_multiplayer_active(tree)
	# --- Players + bots (group "player" holds both) ---
	for node in tree.get_nodes_in_group("player"):
		if node == exclude or not (node is Node3D):
			continue
		if not bool(node.get("alive")):
			continue
		var body: Node3D = node as Node3D
		var dist: float = body.global_position.distance_to(center)
		if dist > radius:
			continue
		var f: float = falloff(dist, radius)
		var impulse: Vector3 = blast_impulse(center, body.global_position, radius, force)
		var scaled_damage: float = damage_falloff(dist, radius, damage)
		result["players_hit"] += 1
		# Throw FIRST (so a lethal hit still throws the body),
		# then damage.
		if node.has_method("apply_knockback"):
			node.call("apply_knockback", impulse, f)
		elif node is CharacterBody3D:
			# Bot (no apply_knockback yet — see header): velocity
			# is overwritten by its AI next frame, so add the
			# impulse AND a positional shove so the hit reads.
			(node as CharacterBody3D).velocity += impulse
			_shove_body(body, impulse, f, SHOVE_DISTANCE)
		_apply_damage(node, scaled_damage, owner_id, center, multiplayer_active)
	# --- Civilians (group "civilian") ---
	for node in tree.get_nodes_in_group("civilian"):
		if node == exclude or not (node is Node3D):
			continue
		if not bool(node.get("alive")):
			continue
		var body: Node3D = node as Node3D
		var dist: float = body.global_position.distance_to(center)
		if dist > radius:
			continue
		var f: float = falloff(dist, radius)
		var impulse: Vector3 = blast_impulse(center, body.global_position, radius, force)
		result["civilians_hit"] += 1
		if node.has_method("apply_knockback"):
			node.call("apply_knockback", impulse, f)
		elif node is CharacterBody3D:
			(node as CharacterBody3D).velocity += impulse
			_shove_body(body, impulse, f, SHOVE_DISTANCE)
		# Adult civilians take blast damage through their own
		# take_damage() (which also scares them into fleeing).
		_apply_damage(node, damage_falloff(dist, radius, damage), owner_id, center, multiplayer_active)
	# --- Vehicles (group "vehicle") ---
	for node in tree.get_nodes_in_group("vehicle"):
		if node == exclude or not (node is Node3D):
			continue
		if bool(node.get("destroyed")):
			continue
		var body: Node3D = node as Node3D
		var dist: float = body.global_position.distance_to(center)
		if dist > radius:
			continue
		var f: float = falloff(dist, radius)
		var impulse: Vector3 = blast_impulse(center, body.global_position, radius, force)
		result["vehicles_hit"] += 1
		if node.has_method("apply_blast_shove"):
			node.call("apply_blast_shove", impulse, f)
		elif node is CharacterBody3D:
			_shove_body(body, impulse, f, VEHICLE_SHOVE)
		# Vehicles take 60% blast damage, as before (world.gd).
		_apply_damage(node, damage_falloff(dist, radius, damage) * 0.6, owner_id, center, multiplayer_active)
	# --- Breakables: StaticBody3D with take_damage (crates /
	# barrels). They carry no group, so find them with a sphere
	# shape query against the world layer. Ground / house walls
	# have no take_damage and are filtered out by that check.
	for node in _query_breakables(tree, center, radius):
		if node == exclude:
			continue
		var body: Node3D = node as Node3D
		var dist: float = body.global_position.distance_to(center)
		var f: float = falloff(dist, radius)
		var impulse: Vector3 = blast_impulse(center, body.global_position, radius, force)
		result["breakables_hit"] += 1
		if node.has_method("apply_blast_hit"):
			node.call("apply_blast_hit", impulse.normalized(), impulse.length() * 0.6, damage_falloff(dist, radius, damage))
		elif node.has_method("take_damage"):
			node.call("take_damage", damage_falloff(dist, radius, damage))
	# --- Existing debris gets thrown again by the blast ---
	for node in tree.get_nodes_in_group("debris"):
		if node is RigidBody3D:
			var rb: RigidBody3D = node as RigidBody3D
			var dist: float = rb.global_position.distance_to(center)
			if dist > radius:
				continue
			rb.linear_velocity += blast_impulse(center, rb.global_position, radius, force) * 0.6
			rb.angular_velocity += Vector3(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0), randf_range(-3.0, 3.0))
			result["debris_thrown"] += 1
	# --- INT2 hook (2026-12-02): destructible interiors. ---
	# One line, at the end of the shared blast: walls, furniture,
	# TVs and ground weapons inside the radius break / tip over /
	# are destroyed by Destruction.apply_blast(). This covers
	# grenades (grenade.gd:92) and vehicle explosions (vehicle.gd:225)
	# — every apply_blast caller. Rockets still use the legacy
	# world.explode_grenade path (world.gd, out of INT2 scope) and
	# do NOT reach this hook until player.gd's rocket sites migrate
	# to apply_blast (see HOOK LINES below). No double damage:
	# Destruction only touches groups "destructible"/"pickup",
	# which this function never damages.
	var destr: Dictionary = Destruction.apply_blast(host, center, radius, damage, owner_id)
	result["destructibles_hit"] = destr.get("destructibles_hit", 0)
	result["destructibles_broken"] = destr.get("destructibles_broken", 0)
	result["pickups_destroyed"] = destr.get("pickups_destroyed", 0)
	result["walls_broken"] = destr.get("walls_broken", 0)
	return result


## Positional shove for bodies whose controller overwrites
## velocity (bots / civilians / vehicles). Horizontal only, so
## the body never sinks into or floats above the ground; the
## vertical part of the impulse is already in velocity for the
## one frame it survives. Documented approximation (see header).
static func _shove_body(body: Node3D, impulse: Vector3, f: float, max_dist: float) -> void:
	var flat := Vector3(impulse.x, 0, impulse.z)
	if flat.length() < 0.01:
		flat = Vector3(0, 0, 1)
	body.global_position += flat.normalized() * f * max_dist


## Damage through the same RPC-or-direct pattern world.gd uses,
## so LAN behaviour matches the existing damage paths.
static func _apply_damage(node: Node, amount: float, owner_id: int, hit_pos: Vector3, multiplayer_active: bool) -> void:
	if amount <= 0.0 or not node.has_method("take_damage"):
		return
	if multiplayer_active:
		node.call("take_damage", amount, owner_id, hit_pos)
		# NOTE: take_damage is @rpc("any_peer","call_local") on
		# player/bot/civilian/vehicle, so a direct call here runs
		# locally; the owning peer's own blast (grenade/vehicle/
		# rocket) is the authority for that blast and replicates
		# through the same call sites the game already uses.
		# See world.explode_grenade for the .rpc() variant; the
		# integration specialist keeps the call-site pattern.
	else:
		node.call("take_damage", amount, owner_id, hit_pos)


static func _is_multiplayer_active(tree: SceneTree) -> bool:
	var net: Node = tree.root.get_node_or_null("Network")
	if net == null:
		return false
	if not net.has_method("is_multiplayer_active"):
		return false
	return bool(net.call("is_multiplayer_active"))


## Sphere shape query for breakables (StaticBody3D + take_damage).
static func _query_breakables(tree: SceneTree, center: Vector3, radius: float) -> Array:
	var out: Array = []
	var viewport: Node = tree.root
	if viewport == null:
		return out
	var world: World3D = (viewport as Window).world_3d if viewport is Window else null
	if world == null:
		return out
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis(), center)
	query.collision_mask = 1 # World layer: ground, houses, breakables.
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hits: Array = world.direct_space_state.intersect_shape(query, 32)
	for hit in hits:
		var collider: Object = hit.get("collider")
		if collider is Node and (collider as Node).has_method("take_damage") and collider is StaticBody3D:
			out.append(collider)
	return out


## Real debris: RigidBody3D chunks with gravity + bounce that
## tumble, bounce and rest — not tween-faked. `blast_dir` /
## `blast_speed` bias the initial velocities away from the blast
## (breakables pass their blast direction here). Each chunk gets
## its own material so it can fade out before being freed.
## Returns the spawned bodies (empty if parent/tree is null).
static func spawn_debris(parent: Node, pos: Vector3, count: int, color: Color, size: float = 0.25, blast_dir: Vector3 = Vector3.ZERO, blast_speed: float = 0.0) -> Array:
	var spawned: Array = []
	if parent == null:
		return spawned
	var tree: SceneTree = parent.get_tree()
	if tree == null:
		return spawned
	var n: int = clampi(count, 1, 14)
	var phys_mat := PhysicsMaterial.new()
	phys_mat.bounce = 0.35
	phys_mat.friction = 0.9
	for i in range(n):
		var body := RigidBody3D.new()
		body.name = "Debris"
		body.collision_layer = 32
		body.collision_mask = 1
		body.mass = 0.5
		body.physics_material_override = phys_mat
		body.add_to_group("debris")
		var col := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		var s: float = size * randf_range(0.7, 1.4)
		box_shape.size = Vector3(s, s, s)
		col.shape = box_shape
		body.add_child(col)
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(s, s, s)
		mesh.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mesh.material_override = mat
		body.add_child(mesh)
		parent.add_child(body)
		body.global_position = pos + Vector3(randf_range(-0.4, 0.4), randf_range(0.0, 0.6), randf_range(-0.4, 0.4))
		# Random tumble + blast bias: chunks fly away from the
		# blast, faster near the centre.
		var vel := Vector3(randf_range(-1.0, 1.0), randf_range(0.5, 1.5), randf_range(-1.0, 1.0))
		vel += blast_dir * blast_speed * randf_range(0.5, 1.0)
		vel += Vector3(randf_range(-2.0, 2.0), randf_range(2.0, 5.0), randf_range(-2.0, 2.0))
		body.linear_velocity = vel
		body.angular_velocity = Vector3(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))
		spawned.append(body)
		# Fade out, then free (guarded: the body may be freed
		# earlier by a scene change).
		var fade_timer: SceneTreeTimer = tree.create_timer(DEBRIS_LIFETIME - DEBRIS_FADE_TIME)
		fade_timer.timeout.connect(_fade_debris.bind(body, mat))
		var free_timer: SceneTreeTimer = tree.create_timer(DEBRIS_LIFETIME)
		free_timer.timeout.connect(_free_debris.bind(body))
	return spawned


static func _fade_debris(body: RigidBody3D, mat: StandardMaterial3D) -> void:
	if not is_instance_valid(body) or mat == null:
		return
	var tween: Tween = body.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, DEBRIS_FADE_TIME)


static func _free_debris(body: RigidBody3D) -> void:
	if is_instance_valid(body):
		body.queue_free()


# ------------------------------------------------------------------
# HOOK LINES FOR THE INTEGRATION SPECIALIST (do NOT edit the
# files below from this task — paste these lines there instead).
# ------------------------------------------------------------------
## 1) player.gd `_shoot()` rocket hits (two sites, ~lines 1405
##    and 1420 in the pre-P1 file) — replace the damage-only call
##    so rockets also throw bodies:
##      BEFORE:
##        if world != null and world.has_method("explode_grenade"):
##            world.explode_grenade(hit_pos, 6.0, float(w["damage"]), multiplayer.get_unique_id())
##      AFTER:
##        ExplosionForce.apply_blast(world, hit_pos, 6.0, 20.0, float(w["damage"]), multiplayer.get_unique_id())
##    (Same replacement at the max-range detonation site, with
##    `end_pos` in place of `hit_pos`.) Keep the
##    `_spawn_explosion_fx(hit_pos, 6.0, true)` line above it —
##    ExplosionForce does physics only, ExplosionFx does the look.
## 2) world.gd `explode_grenade()` — OPTIONAL, keep as the legacy
##    entry point, or make it a one-line forward so every caller
##    gets blast physics without touching call sites:
##      func explode_grenade(pos, radius, damage, owner_id):
##          ExplosionForce.apply_blast(self, pos, radius, 16.0, damage, owner_id)
##    If this forward lands, grenade.gd / vehicle.gd could call
##    world.explode_grenade again — but do NOT then also call
##    apply_blast from those files, or damage would apply twice.
## 3) bot.gd / civilian.gd true throw (optional, see header):
##    add `_knockback_vel`, decay + add it before move_and_slide,
##    and add `func apply_knockback(impulse, strength)` that sets
##    `_knockback_vel += impulse`. ExplosionForce already calls
##    apply_knockback() when the method exists.
## 4) touch_controls.gd (NOT edited here): the DUCK button already
##    injects the "crouch" action, so prone (second C press while
##    crouched) and slide (sprint + crouch) work on touch with no
##    new button — document it in the HUD help instead.
