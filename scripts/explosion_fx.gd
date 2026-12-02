extends RefCounted
class_name ExplosionFx
## Shared explosion presentation — ONE blast look for the whole game.
##
## Rockets (player.gd `_spawn_explosion_fx`) and grenades
## (grenade.gd `explode()`) must use the SAME effect: flash sphere +
## additive muzzle flash + OmniLight + fire burst + dark smoke +
## flying debris + flat shockwave dust ring + bomb / explosion sound
## + distance-scaled screen shake. This script is that effect, so a
## fix or tune here lands on every blast at once. player.gd's
## `_spawn_explosion_fx` is the same composition written out inline
## (that file belongs to another specialist); new callers should use
## `WeaponsData.spawn_explosion_fx(...)` or this class directly.
##
## All art is this project's own generated textures
## (assets/particles/dust.png, smoke.png, muzzle.png) or Godot
## primitives — nothing downloaded, nothing copied from any game.
## Particle amounts scale with the quality setting so Low stays
## cheap on mobile; see `_amount_scale()`.

const DUST_TEXTURE := "res://assets/particles/dust.png"
const SMOKE_TEXTURE := "res://assets/particles/smoke.png"
const MUZZLE_TEXTURE := "res://assets/particles/muzzle.png"

## Base particle budgets at Medium quality (matches the old rocket
## FX numbers so the look does not change, only the source).
const BASE_FIRE := 48
const BASE_SMOKE := 32
const BASE_DEBRIS := 18
const BASE_RING := 28


## Quality -> particle amount multiplier. Low halves the budget,
## High adds a third. Read fresh per call so a settings change
## applies without a restart.
static func _amount_scale() -> float:
	var settings: SettingsManager = SettingsManager.load_settings()
	match settings.quality:
		"Low":
			return 0.5
		"High":
			return 1.3
	return 1.0


## The full blast. `parent` is where the FX nodes live (the world,
## so they outlive the grenade / rocket that caused them).
## `use_bomb`: deep bomb boom (rockets) vs regular explosion
## (grenades / generic blasts).
static func spawn_explosion(parent: Node, pos: Vector3, radius: float, use_bomb: bool) -> void:
	if parent == null:
		return
	var tree: SceneTree = parent.get_tree()
	if tree == null:
		return
	var scale: float = _amount_scale()
	_spawn_flash(parent, tree, pos, radius)
	_spawn_light(parent, tree, pos, radius)
	_spawn_fire(parent, tree, pos, radius, scale)
	_spawn_smoke(parent, tree, pos, radius, scale)
	_spawn_debris(parent, tree, pos, scale)
	_spawn_shockwave(parent, tree, pos, radius, scale)
	_play_sound(pos, use_bomb)
	_apply_shake(parent, tree, pos, radius)


## Bright core: emissive sphere (same as the old rocket flash) plus
## a billboarded additive muzzle-texture quad for extra punch.
static func _spawn_flash(parent: Node, tree: SceneTree, pos: Vector3, radius: float) -> void:
	var flash := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius * 0.35
	sphere.height = radius * 0.7
	flash.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.6, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.1)
	mat.emission_energy_multiplier = 4.0
	flash.material_override = mat
	parent.add_child(flash)
	flash.global_position = pos + Vector3(0, 0.8, 0)
	var flash_timer := tree.create_timer(0.35)
	flash_timer.timeout.connect(flash.queue_free)
	# Additive billboard flash using the project's own muzzle texture.
	var quad := MeshInstance3D.new()
	var quad_mesh := QuadMesh.new()
	var qsize: float = radius * 1.4
	quad_mesh.size = Vector2(qsize, qsize)
	var qmat := StandardMaterial3D.new()
	if FileAccess.file_exists(MUZZLE_TEXTURE):
		qmat.albedo_texture = load(MUZZLE_TEXTURE)
	qmat.albedo_color = Color(1.0, 0.75, 0.35)
	qmat.emission_enabled = true
	qmat.emission = Color(1.0, 0.6, 0.2)
	qmat.emission_energy_multiplier = 3.0
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad_mesh.material = qmat
	quad.mesh = quad_mesh
	parent.add_child(quad)
	quad.global_position = pos + Vector3(0, 0.8, 0)
	var quad_timer := tree.create_timer(0.18)
	quad_timer.timeout.connect(quad.queue_free)


## Point light so the blast briefly lights nearby walls / ground.
static func _spawn_light(parent: Node, tree: SceneTree, pos: Vector3, radius: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 6.0
	light.omni_range = radius * 2.5
	parent.add_child(light)
	light.global_position = pos + Vector3(0, 1.0, 0)
	var light_timer := tree.create_timer(0.4)
	light_timer.timeout.connect(light.queue_free)


static func _spawn_fire(parent: Node, tree: SceneTree, pos: Vector3, radius: float, scale: float) -> void:
	var fire: CPUParticles3D = create_fx_particles(DUST_TEXTURE, int(BASE_FIRE * scale), 1.2, Color(0.9, 0.45, 0.15, 0.85), 0.6)
	fire.one_shot = true
	fire.emitting = true
	fire.initial_velocity_min = 4.0
	fire.initial_velocity_max = 10.0
	parent.add_child(fire)
	fire.global_position = pos
	var timer := tree.create_timer(1.6)
	timer.timeout.connect(fire.queue_free)


## Dark smoke column, using the project's own smoke texture
## (previously the grenade tinted dust.png dark — smoke.png reads
## as real smoke instead of brown dust).
static func _spawn_smoke(parent: Node, tree: SceneTree, pos: Vector3, radius: float, scale: float) -> void:
	var smoke: CPUParticles3D = create_fx_particles(SMOKE_TEXTURE, int(BASE_SMOKE * scale), 2.0, Color(0.12, 0.12, 0.12, 0.75), 0.7)
	smoke.one_shot = true
	smoke.emitting = true
	smoke.initial_velocity_min = 2.0
	smoke.initial_velocity_max = 5.0
	parent.add_child(smoke)
	smoke.global_position = pos + Vector3(0, 0.5, 0)
	var timer := tree.create_timer(2.4)
	timer.timeout.connect(smoke.queue_free)


## Solid debris chunks with real gravity.
static func _spawn_debris(parent: Node, tree: SceneTree, pos: Vector3, scale: float) -> void:
	var debris := CPUParticles3D.new()
	debris.amount = int(BASE_DEBRIS * scale)
	debris.lifetime = 0.9
	debris.one_shot = true
	debris.explosiveness = 0.9
	debris.direction = Vector3(0, 1, 0)
	debris.spread = 60.0
	debris.initial_velocity_min = 5.0
	debris.initial_velocity_max = 12.0
	debris.gravity = Vector3(0, -14, 0)
	var chunk := BoxMesh.new()
	chunk.size = Vector3(0.16, 0.16, 0.16)
	var chunk_mat := StandardMaterial3D.new()
	chunk_mat.albedo_color = Color(0.15, 0.12, 0.1)
	chunk.material = chunk_mat
	debris.mesh = chunk
	parent.add_child(debris)
	debris.global_position = pos + Vector3(0, 0.3, 0)
	debris.emitting = true
	var timer := tree.create_timer(1.4)
	timer.timeout.connect(debris.queue_free)


## Shockwave ring: flat, fast, outward dust.
static func _spawn_shockwave(parent: Node, tree: SceneTree, pos: Vector3, radius: float, scale: float) -> void:
	var ring: CPUParticles3D = create_fx_particles(DUST_TEXTURE, int(BASE_RING * scale), 0.6, Color(0.8, 0.7, 0.5, 0.6), 0.5)
	ring.one_shot = true
	ring.emitting = true
	ring.direction = Vector3(0, 1, 0)
	ring.spread = 90.0
	ring.initial_velocity_min = 8.0
	ring.initial_velocity_max = 15.0
	ring.gravity = Vector3.ZERO
	parent.add_child(ring)
	ring.global_position = pos + Vector3(0, 0.4, 0)
	var timer := tree.create_timer(1.0)
	timer.timeout.connect(ring.queue_free)


static func _play_sound(pos: Vector3, use_bomb: bool) -> void:
	if use_bomb:
		if Sfx.has_sfx("bomb"):
			Sfx.play_3d("bomb", pos, 0.0)
		else:
			# bomb.wav missing: fall back to the regular explosion
			# (which itself falls back to a procedural sound).
			Sfx.play_3d("explosion", pos, 0.0)
	else:
		Sfx.play_3d("explosion", pos, 0.0)


## Distance-scaled shake on the local player's camera, plus trauma
## for the cinematic camera if one is driving the view.
static func _apply_shake(parent: Node, tree: SceneTree, pos: Vector3, radius: float) -> void:
	for node in tree.get_nodes_in_group("player"):
		if node is Node3D and node.has_method("is_local_player") and bool(node.get("alive")):
			if bool(node.call("is_local_player")):
				var dist: float = (node as Node3D).global_position.distance_to(pos)
				if node.has_method("add_shake"):
					node.call("add_shake", clampf(1.0 - dist / (radius * 4.0), 0.0, 1.0) * 0.8)
	for node in tree.get_nodes_in_group("cinematic"):
		if node.has_method("add_trauma"):
			node.call("add_trauma", 0.5)


# --- Reusable particle helpers (for this file and other systems) ---

## A billboarded-quad CPUParticles3D using one of the project's own
## particle textures (dust / smoke / muzzle). Falls back to a small
## translucent sphere if the texture file is missing, so a missing
## asset never breaks a build. Caller sets one_shot / emitting /
## velocities; the mesh, colour and size are set here.
static func create_fx_particles(texture_path: String, amount: int, lifetime: float, color: Color, size: float = 0.25) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = maxi(amount, 1)
	particles.lifetime = lifetime
	particles.one_shot = false
	particles.explosiveness = 0.0
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 35.0
	particles.initial_velocity_min = 0.5
	particles.initial_velocity_max = 2.0
	particles.gravity = Vector3(0, 0.5, 0)
	particles.scale_amount_min = 0.5
	particles.scale_amount_max = 1.5
	if FileAccess.file_exists(texture_path):
		var quad := QuadMesh.new()
		quad.size = Vector2(size * 2.0, size * 2.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load(texture_path)
		mat.albedo_color = color
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		quad.material = mat
		particles.mesh = quad
	else:
		var sphere := SphereMesh.new()
		sphere.radius = size
		sphere.height = size * 2.0
		var mat2 := StandardMaterial3D.new()
		mat2.albedo_color = color
		mat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sphere.material = mat2
		particles.mesh = sphere
	return particles


## One-shot dust burst (landing, running, impacts). Bounded amount,
## quality-scaled. `parent` owns the node; it frees itself.
static func spawn_dust_burst(parent: Node, pos: Vector3, amount: int = 16, color: Color = Color(0.75, 0.68, 0.55, 0.6), size: float = 0.4) -> void:
	if parent == null:
		return
	var tree: SceneTree = parent.get_tree()
	if tree == null:
		return
	var burst: CPUParticles3D = create_fx_particles(DUST_TEXTURE, int(amount * _amount_scale()), 0.9, color, size)
	burst.one_shot = true
	burst.emitting = true
	burst.initial_velocity_min = 1.0
	burst.initial_velocity_max = 4.0
	burst.spread = 60.0
	burst.gravity = Vector3(0, 0.3, 0)
	parent.add_child(burst)
	burst.global_position = pos
	var timer := tree.create_timer(1.3)
	timer.timeout.connect(burst.queue_free)


## One-shot smoke puff (vehicle damage, smouldering wrecks).
static func spawn_smoke_puff(parent: Node, pos: Vector3, amount: int = 12, size: float = 0.7) -> void:
	if parent == null:
		return
	var tree: SceneTree = parent.get_tree()
	if tree == null:
		return
	var puff: CPUParticles3D = create_fx_particles(SMOKE_TEXTURE, int(amount * _amount_scale()), 1.8, Color(0.15, 0.15, 0.15, 0.7), size)
	puff.one_shot = true
	puff.emitting = true
	puff.initial_velocity_min = 0.5
	puff.initial_velocity_max = 2.0
	parent.add_child(puff)
	puff.global_position = pos
	var timer := tree.create_timer(2.2)
	timer.timeout.connect(puff.queue_free)


## Small bright impact sparks (bullet hits on hard surfaces).
## Uses the muzzle texture so sparks read as hot metal, not dust.
static func spawn_impact_sparks(parent: Node, pos: Vector3, amount: int = 10) -> void:
	if parent == null:
		return
	var tree: SceneTree = parent.get_tree()
	if tree == null:
		return
	var sparks: CPUParticles3D = create_fx_particles(MUZZLE_TEXTURE, int(amount * _amount_scale()), 0.4, Color(1.0, 0.8, 0.4, 0.9), 0.12)
	sparks.one_shot = true
	sparks.emitting = true
	sparks.direction = Vector3(0, 1, 0)
	sparks.spread = 180.0
	sparks.initial_velocity_min = 3.0
	sparks.initial_velocity_max = 8.0
	sparks.gravity = Vector3(0, -12, 0)
	parent.add_child(sparks)
	sparks.global_position = pos
	var timer := tree.create_timer(0.8)
	timer.timeout.connect(sparks.queue_free)


## Brief muzzle flash: additive billboarded quad + a tiny light.
## `dir` is the firing direction (quad faces the camera anyway).
static func spawn_muzzle_flash(parent: Node, pos: Vector3, scale: float = 1.0) -> void:
	if parent == null:
		return
	var tree: SceneTree = parent.get_tree()
	if tree == null:
		return
	var quad := MeshInstance3D.new()
	var quad_mesh := QuadMesh.new()
	var qsize: float = 0.9 * scale
	quad_mesh.size = Vector2(qsize, qsize)
	var qmat := StandardMaterial3D.new()
	if FileAccess.file_exists(MUZZLE_TEXTURE):
		qmat.albedo_texture = load(MUZZLE_TEXTURE)
	qmat.albedo_color = Color(1.0, 0.85, 0.5)
	qmat.emission_enabled = true
	qmat.emission = Color(1.0, 0.7, 0.3)
	qmat.emission_energy_multiplier = 3.0
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad_mesh.material = qmat
	quad.mesh = quad_mesh
	parent.add_child(quad)
	quad.global_position = pos
	var quad_timer := tree.create_timer(0.07)
	quad_timer.timeout.connect(quad.queue_free)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.75, 0.4)
	light.light_energy = 3.0
	light.omni_range = 6.0 * scale
	parent.add_child(light)
	light.global_position = pos
	var light_timer := tree.create_timer(0.08)
	light_timer.timeout.connect(light.queue_free)
