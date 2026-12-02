extends Node3D
class_name DayNightCycle
## Day / night cycle for Battle Royale "Desert Storm" (Godot 4.7.2).
##
## Drives the EXISTING DirectionalLight3D ("Sun") and WorldEnvironment
## built by map.gd / map2.gd at runtime — this file creates no map
## geometry and edits no other script or scene. If no Sun /
## WorldEnvironment is found (standalone test, or a scene that has
## none), it builds its own fallback pair as children of itself so
## the cycle still runs and can be tested headless.
##
## Time model: `time_of_day` in hours, 0..24. The sun / moon, sky,
## fog, ambient light, exposure and stars are all sampled from the
## KEY_* anchor tables below and smoothly interpolated (smoothstep)
## between anchors, so there are no pops at phase boundaries.
## Phases: dawn 05:00-07:00, day 07:00-17:00, dusk 17:00-19:00,
## night 19:00-05:00. One DirectionalLight3D plays both roles: the
## warm sun by day, the cool moon by night (same light, new colour /
## energy / elevation) — no second shadow-casting light is ever added.
##
## Default start is 16:00 (late afternoon) and the 16:00 anchor
## reproduces map.gd's look EXACTLY (sun -32 deg, azimuth -35 deg,
## energy 1.25, colour (1.0, 0.82, 0.6), sky top (0.25, 0.48, 0.85),
## horizon (0.98, 0.72, 0.48), fog (0.92, 0.78, 0.6) @ 0.0035,
## ambient 0.55, exposure 1.05), so wiring this node in changes
## nothing on the first frame.
##
## Cycle length: `cycle_length_minutes` (default 12.0) is one full
## 24 h. A typical ~6 minute match starting at 16:00 therefore
## plays through dusk into night — headlights / torch start to
## matter before the match ends — without the sun whipping across
## the sky. Set it longer (e.g. 30.0) for a mostly-fixed afternoon,
## shorter (e.g. 6.0) for a full day in one match.
##
## Night is dark, never pitch black: moon energy 0.20-0.30 plus
## ambient 0.18-0.22 keeps silhouettes readable, and the torch /
## headlights from dynamic_lights.gd are the intended way to see
## clearly at night — that is the point of them.
##
## Stars: one inverted-sphere dome (radius 850, follows the camera
## XZ) with a tiny hash-star shader — one draw call, no textures,
## no per-star nodes. The moon is one small unshaded emissive
## sphere placed along the light direction. Both fade with the
## `star_alpha` / `moon_amount` anchors. The ProceduralSkyMaterial's
## own sun disc follows the DirectionalLight3D automatically, so no
## sun mesh is needed.
##
## Quality scaling (read from SettingsManager, same Low/Medium/High
## as the rest of the game):
##   Low:    sun shadows OFF (world.gd does this too; never
##           re-enabled here), shadow range 160, blur 0, glow OFF,
##           stars hidden, lighting re-applied every 0.5 s (the
##           cycle is slow, so stepping is invisible), fog x0.8.
##   Medium: shadows on, range 220, blur 0.5, glow on, stars on,
##           re-apply every 0.1 s, fog x1.0.
##   High:   shadows on, range 300, blur 1.0, glow stronger,
##           stars on, re-apply every frame, fog x1.15.
## This node takes over the time-varying values (fog density /
## colour, exposure, glow bloom, shadow distance/blur) that
## cinematic.gd sets once at startup — cinematic.gd still owns
## contrast / saturation / vignette, which this node never touches.
##
## ---- WIRING (for the integration specialist; this file alone
## ---- does nothing until wired) --------------------------------
## In scenes/world.tscn, add ONE node as a child of World, AFTER
## the Map node (so Map._ready has already built Sun /
## WorldEnvironment — discovery also retries for a few seconds if
## the order is ever different):
##   [node name="DayNight" type="Node3D" parent="."]
##   script = ExtResource("day_night")   # res://scripts/day_night.gd
## No other scene or script change is needed for the cycle itself.
## Optional, in code (world.gd): `day_night.set_time_of_day(16.0)`
## or a setting-driven start time; `cycle_length_minutes` can be
## set from the node inspector. Headlights / torch are driven by
## dynamic_lights.gd, which reads this node's darkness (see that
## file's header).
##
## Original work only — no art, code or values copied from any
## commercial game. The claimed "Meta license" is unverified and
## is not relied on for anything here.

signal phase_changed(new_phase: String, old_phase: String)

const PHASE_DAWN := "dawn"
const PHASE_DAY := "day"
const PHASE_DUSK := "dusk"
const PHASE_NIGHT := "night"

const DEFAULT_START_TIME := 16.0
const DEFAULT_CYCLE_LENGTH_MINUTES := 12.0
const HEADLIGHT_DARKNESS_THRESHOLD := 0.45

# Anchor hours. The last anchor (24.0) duplicates midnight (0.0)
# so sampling wraps cleanly.
const KEY_HOURS: Array[float] = [0.0, 5.0, 6.0, 7.0, 12.0, 16.0, 18.0, 19.0, 24.0]
# Elevation (deg) of the active light: sun by day, moon by night.
# 16:00 == 32 deg, matching map.gd's sun exactly.
const KEY_ELEV: Array[float] = [38.0, 18.0, 2.0, 16.0, 68.0, 32.0, 2.0, 12.0, 38.0]
# Azimuth (deg, DirectionalLight3D rotation.y): east (-100) at
# sunrise, sweeping west through the day; moon path at night.
const KEY_AZIM: Array[float] = [40.0, -20.0, -100.0, -85.0, -55.0, -35.0, -5.0, 30.0, 40.0]
const KEY_SUN_ENERGY: Array[float] = [0.22, 0.20, 0.55, 1.0, 1.35, 1.25, 0.60, 0.30, 0.22]
const KEY_SUN_COLOR: Array[Color] = [
	Color(0.55, 0.65, 0.95), Color(0.50, 0.60, 0.90), Color(1.0, 0.55, 0.35),
	Color(1.0, 0.85, 0.65), Color(1.0, 0.98, 0.90), Color(1.0, 0.82, 0.60),
	Color(1.0, 0.50, 0.25), Color(0.70, 0.75, 1.0), Color(0.55, 0.65, 0.95),
]
const KEY_SKY_TOP: Array[Color] = [
	Color(0.015, 0.03, 0.08), Color(0.02, 0.04, 0.10), Color(0.25, 0.35, 0.60),
	Color(0.30, 0.50, 0.85), Color(0.20, 0.45, 0.90), Color(0.25, 0.48, 0.85),
	Color(0.18, 0.25, 0.50), Color(0.05, 0.08, 0.22), Color(0.015, 0.03, 0.08),
]
const KEY_SKY_HORIZON: Array[Color] = [
	Color(0.05, 0.08, 0.16), Color(0.08, 0.10, 0.20), Color(0.98, 0.55, 0.35),
	Color(0.90, 0.75, 0.55), Color(0.65, 0.80, 0.95), Color(0.98, 0.72, 0.48),
	Color(0.95, 0.45, 0.20), Color(0.25, 0.20, 0.35), Color(0.05, 0.08, 0.16),
]
const KEY_GROUND_BOTTOM: Array[Color] = [
	Color(0.02, 0.02, 0.04), Color(0.02, 0.02, 0.05), Color(0.25, 0.18, 0.14),
	Color(0.35, 0.28, 0.20), Color(0.40, 0.33, 0.24), Color(0.45, 0.36, 0.26),
	Color(0.30, 0.20, 0.16), Color(0.05, 0.05, 0.10), Color(0.02, 0.02, 0.04),
]
const KEY_GROUND_HORIZON: Array[Color] = [
	Color(0.04, 0.06, 0.12), Color(0.06, 0.08, 0.15), Color(0.85, 0.55, 0.35),
	Color(0.85, 0.68, 0.48), Color(0.80, 0.85, 0.90), Color(0.95, 0.70, 0.48),
	Color(0.85, 0.45, 0.22), Color(0.18, 0.14, 0.25), Color(0.04, 0.06, 0.12),
]
const KEY_FOG_COLOR: Array[Color] = [
	Color(0.03, 0.05, 0.10), Color(0.04, 0.06, 0.12), Color(0.85, 0.60, 0.45),
	Color(0.88, 0.75, 0.58), Color(0.80, 0.85, 0.90), Color(0.92, 0.78, 0.60),
	Color(0.90, 0.55, 0.35), Color(0.12, 0.12, 0.20), Color(0.03, 0.05, 0.10),
]
const KEY_FOG_DENSITY: Array[float] = [0.0060, 0.0060, 0.0050, 0.0040, 0.0025, 0.0035, 0.0050, 0.0060, 0.0060]
const KEY_AMBIENT: Array[float] = [0.18, 0.18, 0.35, 0.50, 0.65, 0.55, 0.35, 0.22, 0.18]
const KEY_EXPOSURE: Array[float] = [0.95, 0.95, 1.00, 1.03, 1.05, 1.05, 1.00, 0.97, 0.95]
const KEY_BG_ENERGY: Array[float] = [0.30, 0.30, 0.60, 0.90, 1.00, 1.00, 0.70, 0.40, 0.30]
const KEY_STAR_ALPHA: Array[float] = [1.0, 0.9, 0.25, 0.0, 0.0, 0.0, 0.15, 0.7, 1.0]
const KEY_MOON_AMOUNT: Array[float] = [1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0]
const KEY_SUN_SCATTER: Array[float] = [0.0, 0.0, 0.30, 0.30, 0.15, 0.35, 0.35, 0.05, 0.0]
const KEY_GLOW_BLOOM: Array[float] = [0.22, 0.22, 0.20, 0.16, 0.12, 0.15, 0.20, 0.22, 0.22]

# Hash-star dome shader: one draw call, no textures. Stars are
# cells of a 3D grid on the dome surface whose hash clears a
# threshold, with a per-star brightness + slow twinkle, faded out
# near/below the horizon so they never show through the ground.
const STAR_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_front, fog_disabled, unshaded;
uniform float star_alpha : hint_range(0.0, 1.0) = 1.0;
varying vec3 v_dir;
void vertex() {
	v_dir = normalize(VERTEX);
}
float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
void fragment() {
	vec3 dir = normalize(v_dir);
	float horizon_fade = smoothstep(-0.02, 0.15, dir.y);
	vec3 cell = dir * 90.0;
	vec3 id = floor(cell);
	vec3 f = fract(cell) - 0.5;
	float h = hash13(id);
	vec3 off = vec3(hash13(id + 11.1), hash13(id + 27.7), hash13(id + 47.3)) - 0.5;
	float d = length(f - off * 0.7);
	float star = smoothstep(0.10, 0.0, d) * step(0.992, h);
	float twinkle = 0.75 + 0.25 * sin(TIME * 2.0 + h * 43.0);
	float bright = star * twinkle * horizon_fade * star_alpha;
	ALBEDO = vec3(1.0, 0.96, 0.88) * bright;
	ALPHA = bright;
}
"""

@export var cycle_length_minutes: float = DEFAULT_CYCLE_LENGTH_MINUTES
@export var start_time_of_day: float = DEFAULT_START_TIME
@export var cycle_enabled: bool = true

var time_of_day: float = DEFAULT_START_TIME

# Last applied values (also the test/debug getters).
var sun_elevation_deg: float = 32.0
var sun_azimuth_deg: float = -35.0
var sun_energy: float = 1.25
var sun_color: Color = Color(1.0, 0.82, 0.60)
var sky_top_color: Color = Color(0.25, 0.48, 0.85)
var sky_horizon_color: Color = Color(0.98, 0.72, 0.48)
var fog_color: Color = Color(0.92, 0.78, 0.60)
var fog_density: float = 0.0035
var ambient_energy: float = 0.55
var star_alpha: float = 0.0
var moon_amount: float = 0.0

var _phase: String = PHASE_DAY
var _sun: DirectionalLight3D = null
var _env_node: WorldEnvironment = null
var _env: Environment = null
var _sky_mat: ProceduralSkyMaterial = null
var _stars: MeshInstance3D = null
var _stars_mat: ShaderMaterial = null
var _moon: MeshInstance3D = null
var _quality: String = "Medium"
var _apply_timer: float = 0.0
var _apply_interval: float = 0.1
var _discovery_wait: float = 0.0
var _owns_lighting: bool = false
var _lighting_ready: bool = false


func _ready() -> void:
	add_to_group("day_night")
	_quality = SettingsManager.load_settings().quality
	_apply_quality_settings()
	_build_stars()
	_build_moon()
	time_of_day = wrapf(start_time_of_day, 0.0, 24.0)
	_phase = _phase_for(time_of_day)
	_discover_lighting(false)
	if _lighting_ready:
		_apply_lighting()


func _process(delta: float) -> void:
	if not _lighting_ready:
		_discovery_wait += delta
		_discover_lighting(false)
		if not _lighting_ready and _discovery_wait > 5.0:
			# No map lighting appeared after 5 s: build the
			# fallback pair so the cycle still runs (standalone
			# test scenes, future maps without a Sun yet).
			_discover_lighting(true)
		if not _lighting_ready:
			return
	if cycle_enabled and cycle_length_minutes > 0.0:
		time_of_day = wrapf(time_of_day + delta * (24.0 / (cycle_length_minutes * 60.0)), 0.0, 24.0)
		var new_phase: String = _phase_for(time_of_day)
		if new_phase != _phase:
			var old_phase: String = _phase
			_phase = new_phase
			phase_changed.emit(new_phase, old_phase)
	_apply_timer += delta
	if _apply_timer >= _apply_interval:
		_apply_timer = 0.0
		_apply_lighting()


# --- Public API ---

func get_time_of_day() -> float:
	return time_of_day


func get_phase() -> String:
	return _phase


func get_darkness() -> float:
	# 0.0 full day, 1.0 full night, smooth ramps over dawn/dusk.
	var t: float = time_of_day
	if t >= 7.0 and t < 17.0:
		return 0.0
	if t >= 19.0 or t < 5.0:
		return 1.0
	if t >= 5.0 and t < 7.0:
		return 1.0 - (t - 5.0) / 2.0
	return (t - 17.0) / 2.0


func is_night() -> bool:
	return _phase == PHASE_NIGHT


func is_dark() -> bool:
	return get_darkness() > HEADLIGHT_DARKNESS_THRESHOLD


func set_time_of_day(t: float) -> void:
	time_of_day = wrapf(t, 0.0, 24.0)
	# A direct set must show immediately, even before the first
	# _process discovery retry (headless test path).
	_discover_lighting(true)
	var new_phase: String = _phase_for(time_of_day)
	if new_phase != _phase:
		var old_phase: String = _phase
		_phase = new_phase
		phase_changed.emit(new_phase, old_phase)
	_apply_lighting()


func apply_now() -> void:
	_discover_lighting(true)
	_apply_lighting()


func set_quality(quality: String) -> void:
	_quality = quality
	_apply_quality_settings()
	_apply_lighting()


func get_sun_elevation_deg() -> float:
	return sun_elevation_deg


func get_sun_color() -> Color:
	return sun_color


func get_sun_energy() -> float:
	return sun_energy


func get_sky_top_color() -> Color:
	return sky_top_color


func get_sky_horizon_color() -> Color:
	return sky_horizon_color


func get_fog_color() -> Color:
	return fog_color


func get_fog_density() -> float:
	return fog_density


func get_ambient_energy() -> float:
	return ambient_energy


func get_star_alpha() -> float:
	return star_alpha


func get_moon_amount() -> float:
	return moon_amount


# --- Phase helpers ---

func _phase_for(t: float) -> String:
	if t >= 5.0 and t < 7.0:
		return PHASE_DAWN
	if t >= 7.0 and t < 17.0:
		return PHASE_DAY
	if t >= 17.0 and t < 19.0:
		return PHASE_DUSK
	return PHASE_NIGHT


# --- Lighting discovery ---

func _discover_lighting(allow_fallback: bool) -> void:
	if _lighting_ready:
		return
	var roots: Array[Node] = []
	if get_parent() != null:
		roots.append(get_parent())
	# get_tree() itself errors on a node that is not inside the
	# tree yet (e.g. instantiated but not added, or added during
	# a SceneTree script's _initialize before the first frame),
	# so only touch the tree when actually inside it.
	if is_inside_tree():
		var tree: SceneTree = get_tree()
		if tree != null:
			var cs: Node = tree.current_scene
			if cs != null and not roots.has(cs):
				roots.append(cs)
	for r in roots:
		var map_node: Node = r.get_node_or_null("Map")
		if map_node != null:
			var sun := map_node.get_node_or_null("Sun") as DirectionalLight3D
			var env_node := map_node.get_node_or_null("WorldEnvironment") as WorldEnvironment
			if sun != null:
				_sun = sun
			if env_node != null:
				_env_node = env_node
		if _sun == null:
			_sun = r.find_child("Sun", true, false) as DirectionalLight3D
		if _env_node == null:
			_env_node = r.find_child("WorldEnvironment", true, false) as WorldEnvironment
		if _sun != null and _env_node != null:
			break
	if _sun != null and _env_node != null:
		_env = _env_node.environment
		if _env != null and _env.sky != null:
			_sky_mat = _env.sky.sky_material as ProceduralSkyMaterial
		_lighting_ready = true
		_apply_quality_settings()
		return
	if allow_fallback and not _owns_lighting:
		_build_fallback_lighting()


func _build_fallback_lighting() -> void:
	# Only used when no map lighting exists at all (headless
	# test, empty scene). Named distinctly so discovery never
	# mistakes these for the map's Sun / WorldEnvironment.
	var env_node := WorldEnvironment.new()
	env_node.name = "DayNightEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env_node.environment = env
	add_child(env_node)
	var sun := DirectionalLight3D.new()
	sun.name = "DayNightSun"
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 220.0
	sun.shadow_bias = 0.05
	add_child(sun)
	_env_node = env_node
	_env = env
	_sky_mat = sky_mat
	_sun = sun
	_owns_lighting = true
	_lighting_ready = true
	_apply_quality_settings()


# --- Stars + moon ---

func _build_stars() -> void:
	var shader := Shader.new()
	shader.code = STAR_SHADER
	_stars_mat = ShaderMaterial.new()
	_stars_mat.shader = shader
	_stars_mat.set_shader_parameter("star_alpha", 0.0)
	_stars = MeshInstance3D.new()
	_stars.name = "StarDome"
	var sphere := SphereMesh.new()
	sphere.radius = 850.0
	sphere.height = 1700.0
	sphere.radial_segments = 32
	sphere.rings = 16
	_stars.mesh = sphere
	_stars.material_override = _stars_mat
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stars.visible = false
	add_child(_stars)


func _build_moon() -> void:
	_moon = MeshInstance3D.new()
	_moon.name = "Moon"
	var sphere := SphereMesh.new()
	sphere.radius = 18.0
	sphere.height = 36.0
	_moon.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.92, 0.95, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.92, 0.95, 1.0)
	mat.emission_energy_multiplier = 1.2
	_moon.material_override = mat
	_moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moon.visible = false
	add_child(_moon)


# --- Quality ---

func _apply_quality_settings() -> void:
	match _quality:
		"Low":
			_apply_interval = 0.5
			if _sun != null:
				_sun.shadow_enabled = false
				_sun.directional_shadow_max_distance = 160.0
				_sun.shadow_blur = 0.0
		"High":
			_apply_interval = 0.0
			if _sun != null:
				_sun.shadow_enabled = true
				_sun.directional_shadow_max_distance = 300.0
				_sun.shadow_blur = 1.0
		_:
			_apply_interval = 0.1
			if _sun != null:
				_sun.shadow_enabled = true
				_sun.directional_shadow_max_distance = 220.0
				_sun.shadow_blur = 0.5


func _quality_fog_factor() -> float:
	match _quality:
		"Low":
			return 0.8
		"High":
			return 1.15
	return 1.0


func _quality_exposure_offset() -> float:
	match _quality:
		"Low":
			return -0.03
		"High":
			return 0.03
	return 0.01


# --- Sampling ---

func _sample(values: Array, t: float) -> float:
	for i in range(KEY_HOURS.size() - 1):
		var h0: float = KEY_HOURS[i]
		var h1: float = KEY_HOURS[i + 1]
		if t >= h0 and t < h1:
			var u: float = smoothstep(0.0, 1.0, (t - h0) / (h1 - h0))
			return lerpf(float(values[i]), float(values[i + 1]), u)
	return float(values[values.size() - 1])


func _sample_color(values: Array, t: float) -> Color:
	for i in range(KEY_HOURS.size() - 1):
		var h0: float = KEY_HOURS[i]
		var h1: float = KEY_HOURS[i + 1]
		if t >= h0 and t < h1:
			var u: float = smoothstep(0.0, 1.0, (t - h0) / (h1 - h0))
			return (values[i] as Color).lerp(values[i + 1] as Color, u)
	return values[values.size() - 1] as Color


# --- Per-frame application ---

func _apply_lighting() -> void:
	if not _lighting_ready:
		return
	var t: float = time_of_day
	sun_elevation_deg = _sample(KEY_ELEV, t)
	sun_azimuth_deg = _sample(KEY_AZIM, t)
	sun_energy = _sample(KEY_SUN_ENERGY, t)
	sun_color = _sample_color(KEY_SUN_COLOR, t)
	sky_top_color = _sample_color(KEY_SKY_TOP, t)
	sky_horizon_color = _sample_color(KEY_SKY_HORIZON, t)
	var ground_bottom: Color = _sample_color(KEY_GROUND_BOTTOM, t)
	var ground_horizon: Color = _sample_color(KEY_GROUND_HORIZON, t)
	fog_color = _sample_color(KEY_FOG_COLOR, t)
	fog_density = _sample(KEY_FOG_DENSITY, t) * _quality_fog_factor()
	ambient_energy = _sample(KEY_AMBIENT, t)
	var exposure: float = _sample(KEY_EXPOSURE, t) + _quality_exposure_offset()
	var bg_energy: float = _sample(KEY_BG_ENERGY, t)
	star_alpha = _sample(KEY_STAR_ALPHA, t)
	moon_amount = _sample(KEY_MOON_AMOUNT, t)
	var sun_scatter: float = _sample(KEY_SUN_SCATTER, t)
	var glow_bloom: float = _sample(KEY_GLOW_BLOOM, t)

	if _sun != null:
		_sun.rotation_degrees = Vector3(-sun_elevation_deg, sun_azimuth_deg, 0.0)
		_sun.light_color = sun_color
		_sun.light_energy = sun_energy
		# Low sun / moon angles graze surfaces: a touch more bias
		# keeps long dusk shadows from acne-ing. Daytime keeps
		# map.gd's 0.05.
		_sun.shadow_bias = 0.05 + (1.0 - clampf(sun_elevation_deg / 68.0, 0.0, 1.0)) * 0.03
	if _env != null:
		_env.fog_enabled = true
		_env.fog_light_color = fog_color
		_env.fog_density = fog_density
		_env.fog_sun_scatter = sun_scatter
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		_env.ambient_light_energy = ambient_energy
		_env.tonemap_exposure = exposure
		_env.background_energy_multiplier = bg_energy
		if _quality == "Low":
			_env.glow_enabled = false
		else:
			_env.glow_enabled = true
			_env.glow_bloom = glow_bloom * (1.3 if _quality == "High" else 1.0)
			_env.glow_intensity = 0.9 if _quality == "High" else 0.8
	if _sky_mat != null:
		_sky_mat.sky_top_color = sky_top_color
		_sky_mat.sky_horizon_color = sky_horizon_color
		_sky_mat.ground_bottom_color = ground_bottom
		_sky_mat.ground_horizon_color = ground_horizon

	# Stars + moon follow the camera (XZ) so the dome never
	# parallaxes noticeably at the map edge; headless (no camera)
	# they sit at the origin, which is fine for the test.
	var anchor := Vector3.ZERO
	if is_inside_tree() and get_viewport() != null:
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			anchor = cam.global_position
	if _stars != null:
		var show_stars: bool = star_alpha > 0.01 and _quality != "Low"
		_stars.visible = show_stars
		if show_stars:
			_stars.global_position = Vector3(anchor.x, 0.0, anchor.z)
			_stars_mat.set_shader_parameter("star_alpha", star_alpha)
	if _moon != null:
		var show_moon: bool = moon_amount > 0.05
		_moon.visible = show_moon
		if show_moon:
			var moon_dir := Vector3(0.0, 0.6, -0.8).normalized()
			if _sun != null:
				# The body sits opposite the direction the light
				# travels: the light's +Z axis, in world space.
				moon_dir = _sun.global_transform.basis.z.normalized()
			var moon_pos: Vector3 = anchor + moon_dir * 800.0
			_moon.global_position = moon_pos
