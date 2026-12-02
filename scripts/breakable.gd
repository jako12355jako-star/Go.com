extends StaticBody3D
## Breakable cover: crates and barrels with health. Shooting or
## exploding them breaks them apart into REAL debris — RigidBody3D
## chunks (see ExplosionForce.spawn_debris) that fly with the
## blast direction, bounce on the ground with gravity, tumble,
## fade and free themselves — instead of the old tween-faked
## cubes that just sank 1 m and vanished. Used by map.gd.
## All art is Godot primitives; nothing copied from any game.

var health: float = 40.0
var _broken: bool = false
## Blast that broke this object (set by apply_blast_hit before
## take_damage, so _break can bias debris away from the blast).
var _last_blast_dir: Vector3 = Vector3.ZERO
var _last_blast_speed: float = 0.0


func setup(p_health: float) -> void:
	health = p_health


@rpc("any_peer", "call_local")
func take_damage(amount: float, attacker_id: int = 0, hit_pos: Vector3 = Vector3.ZERO) -> void:
	if _broken:
		return
	health -= amount
	if health <= 0.0:
		_break()


## Blast entry point (called by ExplosionForce.apply_blast):
## records the blast direction/speed, then damages. Damage is
## already falloff-scaled by the caller.
func apply_blast_hit(dir: Vector3, speed: float, damage: float) -> void:
	if _broken:
		return
	_last_blast_dir = dir
	_last_blast_speed = speed
	take_damage(damage)


func _break() -> void:
	_broken = true
	var world: Node = get_tree().current_scene
	if world == null:
		world = get_parent()
	# Debris colour follows the object: wood-brown for crates,
	# blue-grey for barrels (read off the child mesh material
	# when present, so a recoloured crate still breaks into
	# matching chunks).
	var debris_color := Color(0.6, 0.45, 0.25)
	var is_barrel: bool = false
	for child in get_children():
		if child is MeshInstance3D:
			var mesh_node: MeshInstance3D = child as MeshInstance3D
			if mesh_node.mesh is CylinderMesh:
				is_barrel = true
			var mat: Material = mesh_node.material_override
			if mat is StandardMaterial3D:
				debris_color = (mat as StandardMaterial3D).albedo_color
			break
	if world != null:
		# 8 solid chunks, biased away from the blast; barrels
		# throw slightly faster (pressurised) than crates.
		var speed: float = _last_blast_speed if _last_blast_speed > 0.0 else 3.0
		if is_barrel:
			speed += 2.0
		ExplosionForce.spawn_debris(world, global_position + Vector3(0, 0.5, 0), 8, debris_color, 0.22, _last_blast_dir, speed)
		# Dust burst at the break point + a low thud.
		ExplosionFx.spawn_dust_burst(world, global_position + Vector3(0, 0.5, 0), 14, Color(0.75, 0.68, 0.55, 0.6), 0.35)
		Sfx.play_3d("crash", global_position, -14.0, randf_range(0.9, 1.1))
	queue_free()
