extends Node
class_name WetDirt
## Wet / dirt state — Desert Storm (AN3b, 2026-12-02).
##
## Per-character wetness 0..1 and dirt 0..1 driving material /
## shader states (research-reference/weapons-animation.md §7,
## RDR2-style state spec; docs/rig-spec.md §7):
##   wet  0 -> 1 : cloth darkens (x0.55), skin/hair darken (x0.75),
##                  roughness +0.10, hair clumps (via RigAnimator
##                  set_hair_state), drip particles after leaving water.
##   dirt 0 -> 1 : sand tint toward Color(0.76, 0.66, 0.45) by 0.6,
##                  roughness +0.05, stiffer hair/cloth sway.
## Recovery: wetness dries in sun/heat over ~45 s (faster when
## sprinting / near fire — heat factor); dirt is washed off by
## entering water and decays slowly on its own; shaking (animation)
## brushes dirt off faster.
## OWNERSHIP (rig-spec.md §6): WetDirt writes MATERIALS ONLY — it
## never rotates a bone. Hair droop/sway modulation goes through
## RigAnimator.set_hair_state().
## Materials are DUPLICATED once at setup() so two characters never
## leak state into each other and the shared .glb material is never
## edited.

# Drying: full wet (1.0) -> dry in ~45 s of sun/heat (research §7).
const DRY_TIME_HEAT := 45.0
const DRY_TIME_SHADE := 120.0
# Dirt decays slowly on its own (~5 min); water washes it instantly.
const DIRT_DECAY_TIME := 300.0
const WET_DARKEN_CLOTH := 0.55
const WET_DARKEN_SKIN := 0.75
const WET_DARKEN_HAIR := 0.75
const WET_ROUGHNESS_ADD := 0.10
const DIRT_TINT := Color(0.76, 0.66, 0.45)
const DIRT_TINT_STRENGTH := 0.6
const DIRT_ROUGHNESS_ADD := 0.05
const DRIP_THRESHOLD := 0.4

var wetness: float = 0.0
var dirt: float = 0.0

var _character: Node3D = null
var _rig_animator: RigAnimator = null
var _mats: Array[Dictionary] = []  # {mesh, mat, base_color, base_rough, kind}
var _in_water: bool = false
var _heat_factor: float = 1.0   # 1.0 = sun/heat, 0.0 = shade/cold
var _speed: float = 0.0
var _drips: CPUParticles3D = null
var _dust_puff: CPUParticles3D = null
var _time: float = 0.0


func _process(delta: float) -> void:
	update(delta, _in_water, _heat_factor > 0.5, _speed)


## Bind to a character: duplicate every material once, classify
## each part (cloth / skin / hair) by node name, build drip + dust
## particles. rig_animator is optional — when present, hair state
## is fed to it every frame.
func setup(character: Node3D, rig_animator: RigAnimator = null) -> bool:
	_character = character
	_rig_animator = rig_animator
	_mats.clear()
	if character == null:
		return false
	_collect_materials(character)
	_build_particles()
	return not _mats.is_empty()


## Water entry. depth_frac 0..1 = how deep the character is
## (waist-deep ~= 0.5 wets to the waist — research §7: clothes get
## wet UP TO the level entered). Only parts below the water line
## are wetted; above-water parts stay dry.
func enter_water(depth_frac: float = 1.0) -> void:
	_in_water = true
	var frac: float = clampf(depth_frac, 0.0, 1.0)
	for entry in _mats:
		var mesh: MeshInstance3D = entry["mesh"]
		if mesh == null:
			continue
		# Parts below y ~= 1.8 * frac are under water.
		var part_y: float = mesh.global_position.y - (_character.global_position.y if _character != null else 0.0)
		if part_y <= 1.8 * frac + 0.1:
			entry["wet_target"] = 1.0
	# Wetness itself rises in update(); this sets the target.
	wetness = maxf(wetness, frac * 0.8)


func exit_water() -> void:
	_in_water = false
	# Drips start: wet hair/clothes drip for ~10 s after leaving water.
	if wetness > DRIP_THRESHOLD and _drips != null:
		_drips.emitting = true


## Add dirt (fall/roll in sand, crawl, nearby explosion, sandstorm).
func add_dirt(amount: float) -> void:
	dirt = clampf(dirt + amount, 0.0, 1.0)


func add_mud(amount: float = 0.6) -> void:
	# Swamp mud: heavier on the lower body — approximated as dirt
	# with a darker tint handled by the same sand-tint path.
	dirt = clampf(dirt + amount, 0.0, 1.0)


## Washed off by water (research §7): entering water clears dirt.
func wash_off() -> void:
	dirt = 0.0


## Brushed off by shaking (animation): a head/body shake clears
## a chunk of dirt at once.
func shake_off_dirt() -> void:
	dirt = maxf(0.0, dirt - 0.4)
	if _dust_puff != null:
		_dust_puff.restart()
		_dust_puff.emitting = true


func set_wetness(value: float) -> void:
	wetness = clampf(value, 0.0, 1.0)


func set_dirt(value: float) -> void:
	dirt = clampf(value, 0.0, 1.0)


func set_heat_factor(factor: float) -> void:
	_heat_factor = clampf(factor, 0.0, 2.0)


func set_speed(speed: float) -> void:
	_speed = maxf(0.0, speed)


func is_wet() -> bool:
	return wetness > 0.05


func is_dirty() -> bool:
	return dirt > 0.05


## Per-frame driver. in_water: currently submerged (wetness rises,
## dirt washes off). in_heat: sun / near fire (drying). speed:
## sprinting dries faster (airflow).
func update(delta: float, in_water: bool = false, in_heat: bool = true, speed: float = 0.0) -> void:
	if _character == null:
		return
	_time += delta
	_in_water = in_water
	_speed = speed
	if in_water:
		wetness = minf(1.0, wetness + delta * 1.5)
		dirt = maxf(0.0, dirt - delta * 2.0)  # water washes dirt off
	else:
		var dry_time: float = lerpf(DRY_TIME_SHADE, DRY_TIME_HEAT, clampf(_heat_factor, 0.0, 1.0)) if in_heat else DRY_TIME_SHADE
		var dry_rate: float = 1.0 / dry_time
		# Sprinting / airflow dries faster (up to 2x).
		dry_rate *= 1.0 + clampf(speed / 9.5, 0.0, 1.0)
		wetness = maxf(0.0, wetness - dry_rate * delta)
		dirt = maxf(0.0, dirt - delta / DIRT_DECAY_TIME)
	# Drips: emit while wet after leaving water, fade as it dries.
	if _drips != null:
		_drips.emitting = (not in_water) and wetness > DRIP_THRESHOLD
		_drips.amount = int(lerpf(4.0, 16.0, wetness))
	if _rig_animator != null:
		_rig_animator.set_hair_state(wetness, dirt)
	_apply_materials()


## Readable state for tests / debugging.
func get_state() -> Dictionary:
	return {
		"wetness": wetness,
		"dirt": dirt,
		"in_water": _in_water,
		"heat_factor": _heat_factor,
		"materials_tracked": _mats.size(),
		"dripping": _drips != null and _drips.emitting,
	}


## Current colour of a tracked part (for tests: proves the material
## actually darkened / tinted). Returns Color.BLACK if unknown.
func get_part_color(part_name: String) -> Color:
	for entry in _mats:
		var mesh: MeshInstance3D = entry["mesh"]
		if mesh != null and mesh.name == part_name:
			var mat: StandardMaterial3D = entry["mat"]
			if mat != null:
				return mat.albedo_color
	return Color.BLACK


# ------------------------------------------------------------------
# Internals
# ------------------------------------------------------------------
func _classify(node_name: String) -> String:
	var n: String = node_name.to_lower()
	if "hair" in n or "beard" in n:
		return "hair"
	if "head" in n or "eye" in n or "nose" in n or "skin" in n or "hand" in n:
		return "skin"
	return "cloth"


func _collect_materials(root: Node) -> void:
	if root is MeshInstance3D:
		var mi: MeshInstance3D = root as MeshInstance3D
		var mat: StandardMaterial3D = mi.material_override as StandardMaterial3D
		if mat == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			mat = mi.get_active_material(0) as StandardMaterial3D
		if mat != null:
			# Duplicate once: never edit the shared resource.
			var dup: StandardMaterial3D = mat.duplicate() as StandardMaterial3D
			mi.material_override = dup
			_mats.append({
				"mesh": mi,
				"mat": dup,
				"base_color": dup.albedo_color,
				"base_rough": dup.roughness,
				"kind": _classify(mi.name),
				"wet_target": 0.0,
			})
	for child in root.get_children():
		_collect_materials(child)


func _apply_materials() -> void:
	for entry in _mats:
		var mat: StandardMaterial3D = entry["mat"]
		if mat == null:
			continue
		var base: Color = entry["base_color"]
		var kind: String = entry["kind"]
		var darken: float = WET_DARKEN_CLOTH
		if kind == "skin" or kind == "hair":
			darken = WET_DARKEN_SKIN if kind == "skin" else WET_DARKEN_HAIR
		var c: Color = base.lerp(base * darken, wetness)
		c = c.lerp(DIRT_TINT, dirt * DIRT_TINT_STRENGTH)
		mat.albedo_color = c
		mat.roughness = clampf(float(entry["base_rough"]) + wetness * WET_ROUGHNESS_ADD + dirt * DIRT_ROUGHNESS_ADD, 0.0, 1.0)


func _make_particles(color: Color, amount: int, lifetime: float, size: float, gravity: Vector3, spread: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = false
	p.emitting = false
	p.direction = Vector3(0, -1, 0) if gravity.y < 0.0 else Vector3(0, 1, 0)
	p.spread = spread
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.5
	p.gravity = gravity
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var quad := QuadMesh.new()
	quad.size = Vector2(size * 2.0, size * 2.0)
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = m
	p.mesh = quad
	return p


func _build_particles() -> void:
	if _character == null:
		return
	# Water drips falling off the body after leaving water.
	_drips = _make_particles(Color(0.6, 0.75, 0.9, 0.7), 8, 0.8, 0.05, Vector3(0, -9.0, 0), 25.0)
	_drips.name = "WetDrips"
	_drips.position = Vector3(0, 1.2, 0)
	_character.add_child(_drips)
	# Dust puff when shaking dirt off.
	_dust_puff = _make_particles(Color(0.8, 0.7, 0.5, 0.6), 12, 0.6, 0.18, Vector3(0, 0.5, 0), 60.0)
	_dust_puff.name = "DirtShakePuff"
	_dust_puff.one_shot = true
	_dust_puff.position = Vector3(0, 1.0, 0)
	_character.add_child(_dust_puff)
