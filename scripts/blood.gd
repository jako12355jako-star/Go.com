extends RefCounted
class_name Blood
## Real blood system for Desert Storm (P3 specialist).
##
## Static interface only — zero scene wiring. Damage paths call
## one line (see spawn_blood) and this class adds the spray /
## decals / character stain to the current scene itself.
## P1 (physics core) wires it into the damage paths via a guarded
## dynamic load; player.gd / bot.gd / weapons.gd are NOT edited
## here, so the old player.gd spawn_blood() burst still exists
## until P1 swaps the call sites over.
##
## NO-CHILDREN RULE (user order 2026-12-02): children do not
## exist in this game at all — blood applies to adults, bots
## and players only. The old child guard was removed with the
## rule change (NC1); there is no child kind left to guard.
##
## SETTING: blood_amount Off / Low / High, default High (see
## settings.gd — High is the default because the shipped game
## already shows blood on every hit; the setting exists to turn
## it down/off, not to silently change the current behaviour).
##   Off  = nothing spawns at all.
##   Low  = spray only, no ground/wall decals, no body stain.
##   High = full: spray + droplets + decals + body stain.
## Read fresh from user://settings.cfg on every call via
## SettingsManager, so a menu change applies immediately.
## Tests may override it with set_test_blood_level().
##
## PERFORMANCE (mobile): spray + droplet counts scale with the
## damage amount but are hard-capped; ground/wall decals are
## capped at MAX_DECALS (oldest freed first, same pattern as
## player.gd's 24 bullet marks); concurrent sprays are capped
## at MAX_SPRAYS. All particles are one-shot and free
## themselves; decals fade out and free themselves.
##
## F3 POLISH (2026-12-02): colour retuned to the explosion/combat
## target images (inside-13 / inside-02 — dark, dusty, cinematic):
## the splat texture is now dark crimson (assets/particles/blood.png,
## avg sRGB ~(0.38, 0.03, 0.03)) and the material / particle tints
## are near-white, so the texture IS the colour — no more bright
## cartoon red. Spray is richer (pistol 30 / rifle 40 / shotgun 62 /
## rocket 64 particles, spread + velocity scale with damage, plus a
## fine hanging mist); decals persist 25 s (was 14) and heavy hits
## (amount >= 40) leave a second satellite splatter; body stains
## now sit ON the torso surface facing the hit (they used to sit at
## the body centre, hidden inside the torso mesh) at the hit's height.
## Caps unchanged: spray 29-64, decals 24, stains 3/victim.
## spawn_blood_for_civilian() (added here) is the entry point
## for adult civilians; see the docstring there for the
## one-line call site in civilian.gd take_damage().

const BLOOD_TEXTURE := "res://assets/particles/blood.png"
const MAX_DECALS := 24
const MAX_SPRAYS := 12
const MAX_STAINS_PER_VICTIM := 3
const DECAL_LIFETIME := 25.0
const DECAL_FADE := 3.0
const SPRAY_LIFETIME := 0.7
const DROPLET_LIFETIME := 0.9

## Accepted victim kinds (adults only — no children exist).
const ADULT_KINDS: Array[String] = [
	"adult", "player", "bot", "enemy", "soldier",
	"man", "woman", "elder", "civilian_adult",
	"civilian_man", "civilian_woman", "civilian_elder",
]

static var _active_sprays: Array[Node] = []
static var _active_decals: Array[Node] = []
## Test-only override for the blood level ("" = read settings).
static var _test_level: String = ""


# ------------------------------------------------------------------
# Public API — the one line damage paths use:
#   Blood.spawn_blood(hit_pos, hit_dir, amount, victim_kind)
# ------------------------------------------------------------------

## Spawn a blood spray + (High only) decals at `pos`.
## `direction` is the bullet / blast travel direction — the
## spray flies along it. `amount` is the damage dealt: pistol
## ~15, rifle ~25, SMG ~16, shotgun ~48 (6 pellets), rocket
## ~80 — everything scales from it (see scale_for_amount).
## `victim_kind` is the victim's kind string ("player", "bot",
## "man", "woman", "elder", ...). Returns true when at least
## the spray was spawned, false when refused (blood Off, or no
## scene tree) — callers must NOT treat false as an error.
static func spawn_blood(pos: Vector3, direction: Vector3, amount: float, victim_kind: String = "adult") -> bool:
	var level: String = blood_level()
	if level == "Off":
		return false
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	var parent: Node = tree.current_scene if tree.current_scene != null else tree.root
	if parent == null:
		return false
	var scale: float = scale_for_amount(amount)
	var dir: Vector3 = direction.normalized() if direction.length() > 0.01 else Vector3(0, 1, 0)
	_spawn_spray(parent, pos, dir, scale, level)
	if level == "High":
		_spawn_decal(parent, pos, dir, scale)
	return true


## Convenience for callers that HAVE the victim node: the same
## spray + decals as spawn_blood(), plus a blood stain attached
## to the victim's body (High only).
static func spawn_blood_on(victim: Node, pos: Vector3, direction: Vector3, amount: float, victim_kind: String = "adult") -> bool:
	var spawned: bool = spawn_blood(pos, direction, amount, victim_kind)
	if spawned and blood_level() == "High" and victim != null and is_instance_valid(victim):
		stain_character(victim, amount, pos)
	return spawned


## Entry point for adult civilians (F3). civilian.gd
## take_damage() has no blood hook (F1 gap) and civilian.gd is
## NOT edited by the blood specialist — so the hook lives here
## and the coordinator adds ONE line in civilian.gd, inside
## take_damage() right after `_spawn_damage_number(amount,
## hit_pos)` (line ~370, so this only ever runs for adults
## that actually took damage):
##     Blood.spawn_blood_for_civilian(self,
##         hit_pos if hit_pos != Vector3.ZERO else global_position + Vector3(0, 1.2, 0),
##         Vector3.ZERO, amount)
## (direction Vector3.ZERO: the spray falls back to the
## up-spray in spawn_blood(); civilian.gd has no shot
## direction. The player.gd harm path needs NO change — it
## already calls take_damage() / take_damage.rpc() on the hit
## collider, which routes through civilian.gd take_damage().
## Bot melee in civilian.gd also routes through take_damage().)
## The victim's kind string is read from the node itself
## (never trusted from the caller). A null / freed victim
## returns false.
static func spawn_blood_for_civilian(victim: Node, pos: Vector3, direction: Vector3, amount: float) -> bool:
	if victim == null or not is_instance_valid(victim):
		return false
	var kind: String = ""
	var kind_raw: Variant = victim.get("kind")
	if kind_raw != null:
		kind = String(kind_raw)
	if kind == "":
		kind = "civilian_adult"
	return spawn_blood_on(victim, pos, direction, amount, kind)


## Attach a blood stain decal to a hit character (moves with
## the victim). Scaled by damage.
## Returns false for blood Off / Low.
## `hit_pos` (global, may be Vector3.ZERO for old callers) is
## where the shot landed: the stain is placed at the hit's
## HEIGHT on the torso surface FACING the hit, not at the body
## centre — the old (0, 1.15, 0) placement sat inside the torso
## mesh (vest half-depth 0.19-0.29, half-width 0.30-0.46), so
## the stain was occluded from every outside angle. The push
## distances below (x ±0.48, z ±0.31) sit just outside the
## widest primitive torso (Titan 0.92 wide / 0.57 deep).
static func stain_character(victim: Node, amount: float, hit_pos: Vector3 = Vector3.ZERO) -> bool:
	if blood_level() != "High":
		return false
	if victim == null or not is_instance_valid(victim) or not (victim is Node3D):
		return false
	# Cap stains per victim: oldest stain freed first.
	var stains: Array[Node] = []
	for child in (victim as Node3D).get_children():
		if child.is_in_group("blood_stain"):
			stains.append(child)
	while stains.size() >= MAX_STAINS_PER_VICTIM:
		var old: Node = stains.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var scale: float = scale_for_amount(amount)
	var size: float = clampf(0.34 * scale, 0.24, 0.70) * randf_range(0.9, 1.1)
	var stain := MeshInstance3D.new()
	stain.name = "BloodStain"
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = _blood_material(Color(0.9, 0.9, 0.9, 0.95), true)
	stain.mesh = quad
	stain.add_to_group("blood_stain")
	# Billboarded splat at the hit height, on the torso surface
	# facing the hit: reads as a wound from any camera angle and
	# needs no facing maths per character.
	(victim as Node3D).add_child(stain)
	stain.position = _stain_offset(victim as Node3D, hit_pos)
	stain.rotation.y = randf() * TAU
	return true


## Local stain offset for a hit at global `hit_pos`: height from
## the hit (clamped to the torso band 0.7-1.6 m), pushed out to
## the torso surface on the side the hit came from. Falls back
## to the chest front when there is no usable hit position
## (old callers, victim outside the tree, dead-centre hit).
static func _stain_offset(victim: Node3D, hit_pos: Vector3) -> Vector3:
	var front := Vector3(0, 1.15, 0.31)
	if hit_pos == Vector3.ZERO or not victim.is_inside_tree():
		return front
	var local: Vector3 = victim.to_local(hit_pos)
	var y: float = clampf(local.y, 0.7, 1.6)
	var dx: float = local.x
	var dz: float = local.z
	if Vector2(dx, dz).length() < 0.05:
		return Vector3(0, y, 0.31)
	# Dominant horizontal axis: push out to just past that
	# face of the torso (width 0.92 -> x ±0.48; depth 0.57 ->
	# z ±0.31), with a small lateral offset so repeated hits
	# don't stack exactly.
	if absf(dx) >= absf(dz):
		return Vector3(0.48 * signf(dx), y, clampf(dz, -0.2, 0.2) + randf_range(-0.06, 0.06))
	return Vector3(clampf(dx, -0.2, 0.2) + randf_range(-0.06, 0.06), y, 0.31 * signf(dz))


## Damage -> visual scale. Pistol 15 -> 0.6, rifle 25 -> 1.0,
## shotgun ~48 -> 1.9, rocket 80 -> 3.0 (capped). Counts and
## decal sizes multiply by this; particle counts are capped
## separately so a rocket never floods a phone.
static func scale_for_amount(amount: float) -> float:
	return clampf(amount / 25.0, 0.5, 3.0)


## Damage for a weapon id, so callers can pass a real amount
## without hard-coding numbers: amount_for_weapon("rifle") = 25.
## Deliberately a local table mirroring weapons.gd (not a call
## into WeaponsData): WeaponsData -> ExplosionFx -> the Sfx
## autoload, and Blood must stay compilable standalone (headless
## -s test runs without autoloads registered). If a weapon's
## damage ever changes in weapons.gd, update this table too.
const WEAPON_DAMAGE: Dictionary = {
	"rifle": 25.0, "pistol": 15.0, "shotgun": 8.0,
	"smg": 16.0, "rocket": 80.0,
}


static func amount_for_weapon(weapon_id: String) -> float:
	return float(WEAPON_DAMAGE.get(weapon_id, 25.0))


## Current blood level ("Off" / "Low" / "High"), honouring the
## test override. Unknown / missing values fall back to High.
static func blood_level() -> String:
	if _test_level != "":
		return _test_level
	var settings: SettingsManager = SettingsManager.load_settings()
	if not settings.blood_enabled:
		return "Off"
	match settings.blood_amount:
		"Off", "Low", "High":
			return settings.blood_amount
		_:
			return "High"


## Test-only: force a blood level without touching
## user://settings.cfg. Pass "" to go back to the real setting.
static func set_test_blood_level(level: String) -> void:
	_test_level = level


## Test-only: free every spray / decal this class created and
## clear the caps bookkeeping. Timers created for those nodes
## check is_instance_valid before freeing, so this is safe.
static func reset_for_test() -> void:
	for node in _active_sprays:
		if is_instance_valid(node):
			node.queue_free()
	for node in _active_decals:
		if is_instance_valid(node):
			node.queue_free()
	_active_sprays.clear()
	_active_decals.clear()


## Live counts (pruned of freed nodes) — used by the test as
## an independent check alongside group counting.
static func spray_count() -> int:
	_prune(_active_sprays)
	return _active_sprays.size()


static func decal_count() -> int:
	_prune(_active_decals)
	return _active_decals.size()


# ------------------------------------------------------------------
# Spray (GPUParticles3D burst + heavy droplets)
# ------------------------------------------------------------------

static func _spawn_spray(parent: Node, pos: Vector3, dir: Vector3, scale: float, level: String) -> void:
	_prune(_active_sprays)
	while _active_sprays.size() >= MAX_SPRAYS:
		var old: Node = _active_sprays.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	# Dark cinematic spray (F3): the splat texture carries the
	# colour now (avg sRGB ~(0.38, 0.03, 0.03)) — the tints
	# below are near-white multipliers, NOT bright red paint.
	# Counts scale with damage (pistol 30, rifle 40, shotgun
	# 62, rocket capped at 64 — the 29-64 range is kept);
	# spread and velocity scale too, so a rocket hit bursts
	# visibly wider and harder than a pistol graze.
	var spray := GPUParticles3D.new()
	spray.name = "BloodSpray"
	spray.amount = clampi(int(16.0 + 24.0 * scale), 10, 64)
	spray.lifetime = SPRAY_LIFETIME
	spray.one_shot = true
	spray.explosiveness = 0.92
	spray.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	var mat := ParticleProcessMaterial.new()
	mat.direction = dir
	mat.spread = 36.0 + 10.0 * scale
	mat.gravity = Vector3(0, -9.8, 0)
	mat.initial_velocity_min = 2.0 * scale
	mat.initial_velocity_max = 7.5 * scale
	mat.damping_min = 1.0
	mat.damping_max = 2.0
	mat.scale_min = 0.45 * scale
	mat.scale_max = 1.25 * scale
	mat.color = Color(0.9, 0.9, 0.9)
	spray.process_material = mat
	spray.draw_pass_1 = _blood_quad(0.16 * scale, Color(1, 1, 1))
	spray.add_to_group("blood_spray")
	parent.add_child(spray)
	spray.global_position = pos
	spray.emitting = true
	_active_sprays.append(spray)
	_free_after(tree, spray, SPRAY_LIFETIME + 0.6)
	# Heavy dark droplets: fewer, bigger, fall fast and straight
	# — the part that reads as blood hitting the ground.
	var drops := GPUParticles3D.new()
	drops.name = "BloodDroplets"
	drops.amount = clampi(int(6.0 + 8.0 * scale), 6, 28)
	drops.lifetime = DROPLET_LIFETIME
	drops.one_shot = true
	drops.explosiveness = 0.85
	drops.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	var dmat := ParticleProcessMaterial.new()
	dmat.direction = dir
	dmat.spread = 28.0
	dmat.gravity = Vector3(0, -16.0, 0)
	dmat.initial_velocity_min = 1.0 * scale
	dmat.initial_velocity_max = 2.8 * scale
	dmat.scale_min = 0.8 * scale
	dmat.scale_max = 1.6 * scale
	dmat.color = Color(0.7, 0.7, 0.7)
	drops.process_material = dmat
	drops.draw_pass_1 = _blood_quad(0.10 * scale, Color(0.85, 0.85, 0.85))
	drops.add_to_group("blood_spray")
	parent.add_child(drops)
	drops.global_position = pos
	drops.emitting = true
	_active_sprays.append(drops)
	_free_after(tree, drops, DROPLET_LIFETIME + 0.6)
	# Fine hanging mist (F3): small, slow, short-lived dark
	# cloud that lingers a beat after the burst — the part that
	# sells a heavy hit in the target images' dusty air.
	var mist := GPUParticles3D.new()
	mist.name = "BloodMist"
	mist.amount = clampi(int(6.0 + 6.0 * scale), 6, 24)
	mist.lifetime = 0.55
	mist.one_shot = true
	mist.explosiveness = 0.9
	mist.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	var mmat := ParticleProcessMaterial.new()
	mmat.direction = dir
	mmat.spread = 55.0
	mmat.gravity = Vector3(0, -2.5, 0)
	mmat.initial_velocity_min = 0.8 * scale
	mmat.initial_velocity_max = 2.2 * scale
	mmat.damping_min = 2.0
	mmat.damping_max = 3.0
	mmat.scale_min = 0.3 * scale
	mmat.scale_max = 0.7 * scale
	mmat.color = Color(0.8, 0.8, 0.8)
	mist.process_material = mmat
	mist.draw_pass_1 = _blood_quad(0.06 * scale, Color(0.9, 0.9, 0.9))
	mist.add_to_group("blood_spray")
	parent.add_child(mist)
	mist.global_position = pos
	mist.emitting = true
	_active_sprays.append(mist)
	_free_after(tree, mist, 0.55 + 0.6)


# ------------------------------------------------------------------
# Decals (ground / wall splats, High only)
# ------------------------------------------------------------------

static func _spawn_decal(parent: Node, pos: Vector3, dir: Vector3, scale: float) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var surface: Dictionary = _find_surface(parent, pos, dir)
	var hit_pos: Vector3 = Vector3.ZERO
	var hit_normal: Vector3 = Vector3.ZERO
	if not surface.is_empty():
		hit_pos = surface["pos"]
		hit_normal = surface["normal"]
	elif pos.y < 4.0:
		# Flat-ground fallback: Dust Valley's playable ground
		# is flat at y = 0, so a splat under the hit always
		# lands on something real even if the ray missed.
		hit_pos = Vector3(pos.x, 0.03, pos.z)
		hit_normal = Vector3.UP
	else:
		return
	var size: float = clampf(0.42 * scale, 0.28, 1.10)
	_place_decal(parent, hit_pos, hit_normal, size)
	if scale >= 1.6:
		# Heavy hit (shotgun ~48, rocket 80): a second,
		# smaller satellite splatter thrown along the shot,
		# so big hits leave a pool + trail, not one dot.
		var tangent: Vector3 = dir - hit_normal * dir.dot(hit_normal)
		if tangent.length() < 0.01:
			tangent = Vector3(dir.x, 0, dir.z)
		if tangent.length() > 0.01:
			var sat_pos: Vector3 = hit_pos + tangent.normalized() * randf_range(0.35, 0.7)
			_place_decal(parent, sat_pos, hit_normal, size * randf_range(0.5, 0.7))


## Place one decal quad at `hit_pos` on the plane with
## `hit_normal`, enforcing the MAX_DECALS cap (oldest freed
## first). Decals persist DECAL_LIFETIME (25 s, F3 — was 14)
## and fade out over the last DECAL_FADE seconds.
static func _place_decal(parent: Node, hit_pos: Vector3, hit_normal: Vector3, size: float) -> void:
	_prune(_active_decals)
	while _active_decals.size() >= MAX_DECALS:
		var old: Node = _active_decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var decal := MeshInstance3D.new()
	decal.name = "BloodDecal"
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size * randf_range(0.8, 1.2))
	quad.material = _blood_material(Color(0.85, 0.85, 0.85, 0.95), false)
	decal.mesh = quad
	decal.add_to_group("blood_decal")
	parent.add_child(decal)
	decal.global_position = hit_pos + hit_normal * 0.02
	if absf(hit_normal.y) > 0.9:
		# Flat on the ground (or ceiling): lie flat, random spin.
		decal.rotation = Vector3(-PI / 2.0 if hit_normal.y > 0.0 else PI / 2.0, randf() * TAU, 0)
	else:
		decal.look_at_from_position(decal.global_position, decal.global_position + hit_normal, Vector3.UP)
		decal.rotate_z(randf() * TAU)
	_active_decals.append(decal)
	# Fade out over the last DECAL_FADE s of its life, then free.
	var tween: Tween = decal.create_tween()
	tween.tween_interval(DECAL_LIFETIME - DECAL_FADE)
	tween.tween_property(decal, "transparency", 1.0, DECAL_FADE)
	tween.tween_callback(decal.queue_free)


## Find a surface for the decal: first a short ray along the
## bullet direction (wall / body behind the hit), then a ray
## straight down (ground under the hit). Returns {} when
## neither hits anything, else {"pos": Vector3, "normal": Vector3}.
## (Vector3 is passed by value in GDScript, so out-params
## would silently not propagate — hence the Dictionary.)
static func _find_surface(parent: Node, pos: Vector3, dir: Vector3) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = parent.get_world_3d().direct_space_state
	if space == null:
		return {}
	var from: Vector3 = pos - dir * 0.4
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 2.0, 0xFFFFFFFF)
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		return {"pos": hit.get("position", pos), "normal": (hit.get("normal", Vector3.UP) as Vector3).normalized()}
	var down_query := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 0.6, 0), pos + Vector3(0, -6.0, 0), 0xFFFFFFFF)
	var down_hit: Dictionary = space.intersect_ray(down_query)
	if not down_hit.is_empty():
		return {"pos": down_hit.get("position", pos), "normal": (down_hit.get("normal", Vector3.UP) as Vector3).normalized()}
	return {}


# ------------------------------------------------------------------
# Helpers
# ------------------------------------------------------------------

## Quad draw-pass / decal mesh with the procedural splat
## texture, tinted dark red. `billboard` is true only for the
## body stain (it must face the camera from any angle).
static func _blood_quad(size: float, tint: Color) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size * 2.0, size * 2.0)
	quad.material = _blood_material(tint, false)
	return quad


static func _blood_material(tint: Color, billboard: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	if FileAccess.file_exists(BLOOD_TEXTURE):
		mat.albedo_texture = load(BLOOD_TEXTURE)
	mat.albedo_color = tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if billboard:
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	return mat


static func _free_after(tree: SceneTree, node: Node, delay: float) -> void:
	if tree == null or node == null:
		return
	var timer: SceneTreeTimer = tree.create_timer(delay)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(node):
			node.queue_free()
	)


static func _prune(list: Array[Node]) -> void:
	for i in range(list.size() - 1, -1, -1):
		if not is_instance_valid(list[i]):
			list.remove_at(i)
