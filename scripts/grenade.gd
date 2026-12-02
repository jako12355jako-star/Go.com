extends Node3D
## Throwable grenade: flies in an arc, fuse ~2 s, then explodes.
##
## The explosion uses the SAME shared FX as rockets
## (ExplosionFx.spawn_explosion: flash + OmniLight + fire + smoke
## + debris + shockwave ring + explosion sound + distance-scaled
## screen shake). The old small grenade explosion (flash sphere +
## one dust burst + explosion sound, no light / fire / debris /
## shockwave / shake) is gone. Damage is still applied through
## world.explode_grenade, which the world owns.
## Spawned by player.gd / world.gd; world owns the damage query.

var velocity: Vector3 = Vector3.ZERO
var fuse: float = 2.0
var damage: float = 70.0
var radius: float = 7.0
var owner_id: int = 0
var _world: Node = null
var _exploded: bool = false
var _trail: CPUParticles3D = null
var _trail_timer: float = 0.0


func setup(p_velocity: Vector3, p_owner_id: int, p_world: Node) -> void:
	velocity = p_velocity
	owner_id = p_owner_id
	_world = p_world


func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.14
	sphere.height = 0.28
	mesh.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.5, 0.18)
	mat.metallic = 0.55
	mat.roughness = 0.45
	mesh.material_override = mat
	add_child(mesh)
	# Faint smoke trail while the grenade flies, so the arc reads
	# in the air. Small, bounded budget; freed on explode.
	_trail = ExplosionFx.create_fx_particles(ExplosionFx.SMOKE_TEXTURE, 10, 0.5, Color(0.6, 0.6, 0.6, 0.35), 0.18)
	_trail.emitting = true
	_trail.initial_velocity_min = 0.1
	_trail.initial_velocity_max = 0.4
	_trail.spread = 180.0
	_trail.gravity = Vector3.ZERO
	add_child(_trail)
	add_to_group("grenade")


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	velocity.y -= 14.0 * delta
	position += velocity * delta
	if position.y <= 0.12:
		position.y = 0.12
		velocity = velocity * 0.4
		velocity.y = absf(velocity.y) * 0.3
		# Small dust puff on each ground bounce.
		_trail_timer -= delta
		if _trail_timer <= 0.0:
			_trail_timer = 0.25
			var host: Node = _world if _world != null else get_parent()
			if host != null:
				ExplosionFx.spawn_dust_burst(host, global_position, 6, Color(0.75, 0.68, 0.55, 0.5), 0.25)
	fuse -= delta
	if fuse <= 0.0:
		explode()


func explode() -> void:
	if _exploded:
		return
	_exploded = true
	if _trail != null:
		_trail.emitting = false
	# Shared rocket-grade explosion FX (flash + light + fire +
	# smoke + debris + shockwave + sound + shake). Spawned in the
	# world so it outlives this grenade node.
	var host: Node = _world if _world != null else get_parent()
	if host != null:
		ExplosionFx.spawn_explosion(host, global_position, radius, false)
	# Blast PHYSICS (P1): throws characters/vehicles/debris and
	# applies falloff damage. This REPLACES the old damage-only
	# world.explode_grenade call — calling both would double the
	# damage. world.explode_grenade is left untouched as the
	# legacy path for rockets (see ExplosionForce hook notes).
	ExplosionForce.apply_blast(host if host != null else get_parent(), global_position, radius, 16.0, damage, owner_id)
	queue_free()
