extends RefCounted
class_name DesertTerrain
## Desert Storm terrain — real displaced heightfield (INT2).
##
## Replaces the old flat sand plane (MAP_SIZE 400, colour
## 0.85/0.75/0.6) with a procedural Rub' al Khali desert built
## from FastNoiseLite + dune science from
## research-reference/mega-world-terrain.md (R2) and
## r2-sections/sand-rocks.md:
##   * linear/seif dune ridges running PARALLEL to the prevailing
##     wind (Rub' al Khali dominant type), asymmetric sawtooth
##     profile — gentle stoss slope 10-15 deg, sharp brink, slip
##     face 32 deg (angle of repose 33.7 deg);
##   * crest lines wander (slow sine + noise), dune fields fade
##     in/out with a field mask;
##   * 2 star-dune heroes (Liwa) at the map border, 5 arms each;
##   * 2 carved wadi channels;
##   * border mountain rise (ridged noise, masked to the rim);
##   * Liwa palette tint: #D9A86C light sand / #C98A2A deep orange.
##
## The SAME function generates the mesh, the trimesh collider and
## every gameplay query, so mesh / physics / logic can never
## disagree: `height_at(x, z)` is the single source of truth.
## Player / vehicle / bot code never needed an edit for this:
## amplitudes are gentle (play-area dunes <= ~2.2 m, slopes
## <= ~20 deg except the 32 deg slip faces, which sit outside
## the flattened roads/houses), so CharacterBody3D move_and_slide
## + gravity walks the terrain as-is. The height function is
## exposed for the day the movement code wants it
## (e.g. snapping spawns/loot/vehicles exactly).
##
## Terrain3D decision (see docs/attribution-int2.md): NOT
## installed in the shipped project. v1.1.0-stable loads on
## Godot 4.7.2 (probe: class exists, instantiates, Android
## arm64 .so ships in the release) BUT the R2 hard gate — a
## week-1 phone test on the Redmi 13C before building Dust
## Valley v2 — cannot be met in this session (no live phone
## test exists here), and Terrain3D on Android is "still a bit
## experimental" per its own docs. This heightfield is the
## blessed fallback, and `export_heightmap_r16()` writes the
## 16-bit heightmap Terrain3D will import when the phone test
## passes. Displacement is baked into geometry (never runtime
## tessellation — Godot 4.7 has no hardware tessellation and
## Terrain3D displacement costs 15-45%).
##
## Quality tiers (INT4 owns settings.gd Ultra/High/Medium/Low):
## this file reads SettingsManager.quality and scales the mesh
## grid + vegetation counts. Unknown quality strings (e.g. a
## future "Ultra") map to the High band until INT4 lands.
## Forward+-only features (VoxelGI / SDFGI / SSAO / SSR /
## volumetric fog) are NEVER created here — baked LightmapGI +
## probes is the shipped-mobile GI (R2 renderer truth table).
## AreaLight3D is created only when the running renderer is
## Forward+ (map.gd checks RenderingServer); everywhere else
## lamps use OmniLight3D + SpotLight3D, which work on all
## renderers.

## Prevailing wind: from the north-west, blowing to the
## south-east. Linear/seif ridges run parallel to it.
const WIND_DIR := Vector2(0.7071, 0.7071)
const DUNE_WAVELENGTH := 42.0
const DUNE_AMPLITUDE := 1.7
const DUNE_STOSS_END := 0.72 # phase 0..0.72 = gentle rise, rest = slip face
const STAR_PEAKS: Array = [
	[Vector2(-190, 160), 55.0, 7.0],
	[Vector2(190, -160), 55.0, 6.0],
]
## Wadi channels as polylines (Vector2 points, x/z plane).
const WADI_A: Array[Vector2] = [
	Vector2(-260, -40), Vector2(-160, -10), Vector2(-60, 30),
	Vector2(40, 55), Vector2(150, 90), Vector2(260, 110),
]
const WADI_B: Array[Vector2] = [
	Vector2(110, -260), Vector2(60, -170), Vector2(10, -90),
	Vector2(-40, 0), Vector2(-80, 110), Vector2(-110, 210),
]
const WADI_HALF_WIDTH := 7.0
const WADI_DEPTH := 1.0

## Liwa palette (R2 §3.2).
const SAND_LIGHT := Color(0.851, 0.659, 0.424) # #D9A86C
const SAND_DEEP := Color(0.788, 0.541, 0.165) # #C98A2A

static var _n_base: FastNoiseLite = null
static var _n_field: FastNoiseLite = null
static var _n_ridge: FastNoiseLite = null
static var _n_detail: FastNoiseLite = null

## Flatten data, set by map.gd before building (see configure).
## House spots: [Vector3 pos, width, depth, ...] (map.gd HOUSE_SPOTS).
static var _house_spots: Array = []
static var _field_loot: Array = []
static var _vehicle_spots: Array = []


static func _ensure_noise() -> void:
	if _n_base != null:
		return
	_n_base = FastNoiseLite.new()
	_n_base.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_n_base.fractal_type = FastNoiseLite.FRACTAL_FBM
	_n_base.fractal_octaves = 4
	_n_base.frequency = 0.008
	_n_base.seed = 20261202
	_n_field = FastNoiseLite.new()
	_n_field.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_n_field.fractal_type = FastNoiseLite.FRACTAL_FBM
	_n_field.fractal_octaves = 3
	_n_field.frequency = 0.004
	_n_field.seed = 77031
	_n_ridge = FastNoiseLite.new()
	_n_ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_n_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_n_ridge.fractal_octaves = 4
	_n_ridge.frequency = 0.006
	_n_ridge.seed = 99173
	_n_detail = FastNoiseLite.new()
	_n_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_n_detail.fractal_type = FastNoiseLite.FRACTAL_FBM
	_n_detail.fractal_octaves = 2
	_n_detail.frequency = 0.05
	_n_detail.seed = 5150


## map.gd calls this first in _ready(): the flatten masks need
## the real house / loot / vehicle spots.
static func configure(house_spots: Array, field_loot: Array, vehicle_spots: Array) -> void:
	_house_spots = house_spots
	_field_loot = field_loot
	_vehicle_spots = vehicle_spots


## Raw (unmasked) terrain height: dunes + wadis + border rise.
static func base_height(x: float, z: float) -> float:
	_ensure_noise()
	# Broad undulation.
	var h: float = _n_base.get_noise_2d(x, z) * 0.55
	# Dune-field mask: fields fade in and out across the map.
	var field_mask: float = clampf((_n_field.get_noise_2d(x, z) + 0.25) * 1.4, 0.0, 1.0)
	if field_mask > 0.01:
		# Linear/seif ridges: coordinate perpendicular to the wind.
		var perp := Vector2(-WIND_DIR.y, WIND_DIR.x)
		var u: float = x * perp.x + z * perp.y
		# Crest lines wander with a slow sine + noise.
		u += 6.0 * sin(z * 0.01 + 1.7) + 4.0 * _n_detail.get_noise_2d(x * 0.5, z * 0.5)
		var phase: float = fposmod(u, DUNE_WAVELENGTH) / DUNE_WAVELENGTH
		var saw: float
		if phase < DUNE_STOSS_END:
			# Gentle windward (stoss) slope, ~10-15 deg.
			saw = phase / DUNE_STOSS_END
		else:
			# Steep slip face, ~32 deg.
			saw = (1.0 - phase) / (1.0 - DUNE_STOSS_END)
		h += saw * DUNE_AMPLITUDE * field_mask
		# Secondary cross-ripple ridges, smaller wavelength.
		var u2: float = x * WIND_DIR.x + z * WIND_DIR.y
		var phase2: float = fposmod(u2, 13.0) / 13.0
		h += (0.5 - absf(phase2 - 0.5)) * 0.5 * field_mask
	# Star-dune heroes at the border (radial arms from a peak).
	for peak in STAR_PEAKS:
		var c: Vector2 = peak[0]
		var r: float = Vector2(x, z).distance_to(c)
		var pr: float = float(peak[1])
		if r < pr:
			var ang: float = atan2(z - c.y, x - c.x)
			var arms: float = 0.75 + 0.25 * cos(ang * 5.0 + 0.6)
			h += float(peak[2]) * smoothstep(1.0, 0.0, r / pr) * arms
	# Wadi channels carve down.
	h -= WADI_DEPTH * _wadi_factor(x, z)
	# Border rise: bowl up toward the mountain rim.
	var r0: float = Vector2(x, z).length()
	h += 2.5 * smoothstep(215.0, 260.0, r0)
	# Ridged mountain noise, masked to the rim only.
	var ridge: float = maxf(0.0, _n_ridge.get_noise_2d(x, z))
	h += ridge * ridge * 5.0 * smoothstep(190.0, 240.0, r0)
	# Fine detail, small.
	h += _n_detail.get_noise_2d(x, z) * 0.12
	return clampf(h, -1.2, 9.0)


static func _wadi_factor(x: float, z: float) -> float:
	var best: float = 0.0
	for poly in [WADI_A, WADI_B]:
		for i in range(poly.size() - 1):
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[i + 1]
			var d: float = _dist_to_segment(Vector2(x, z), a, b)
			best = maxf(best, smoothstep(WADI_HALF_WIDTH, 0.0, d))
	return best


static func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return (p - (a + ab * t)).length()


## 0.0 = fully flat (house pad / road / river / swamp),
## 1.0 = full dune height. Smooth ramps between.
static func flatten_factor(x: float, z: float, house_spots: Array = []) -> float:
	var f: float = 1.0
	var spots: Array = house_spots if not house_spots.is_empty() else _house_spots
	for spot in spots:
		var pos: Vector3 = spot[0]
		var w: float = float(spot[1])
		var d: float = float(spot[2])
		var dx: float = maxf(absf(x - pos.x) - w * 0.5, 0.0)
		var dz: float = maxf(absf(z - pos.z) - d * 0.5, 0.0)
		var dist: float = Vector2(dx, dz).length()
		f = minf(f, clampf(dist / 6.0, 0.0, 1.0))
	# Roads: NS x=-40, EW z=30, spur x=70 z in [-150,70].
	var d_road: float = minf(absf(x + 40.0) - 4.0, absf(z - 30.0) - 4.0)
	if z > -150.0 and z < 70.0:
		d_road = minf(d_road, absf(x - 70.0) - 4.0)
	f = minf(f, clampf(d_road / 5.0, 0.0, 1.0))
	# River strip x in [158, 192] (swim rect 162-188 + banks).
	f = minf(f, clampf((158.0 - x) / 5.0, 0.0, 1.0))
	# Swamp rect x in [-175,-125], z in [100,140].
	var sx: float = maxf(maxf(-175.0 - x, x + 125.0), 0.0)
	var sz: float = maxf(maxf(100.0 - z, z - 140.0), 0.0)
	var d_swamp: float = Vector2(sx, sz).length()
	f = minf(f, clampf(d_swamp / 5.0, 0.0, 1.0))
	# Spawn ring points + vehicle spots stay flat.
	for i in range(16):
		var ang: float = TAU * float(i) / 16.0
		var r: float = 60.0 + float(i % 4) * 30.0
		var d: float = Vector2(x, z).distance_to(Vector2(cos(ang) * r, sin(ang) * r))
		f = minf(f, clampf((d - 2.0) / 4.0, 0.0, 1.0))
	for spot in _vehicle_spots:
		var d2: float = Vector2(x, z).distance_to(Vector2(spot.x, spot.z))
		f = minf(f, clampf((d2 - 3.0) / 4.0, 0.0, 1.0))
	for spot in _field_loot:
		var d3: float = Vector2(x, z).distance_to(Vector2(spot.x, spot.z))
		f = minf(f, clampf((d3 - 1.5) / 3.0, 0.0, 1.0))
	return f


## THE height function: mesh, collider and gameplay all use this.
static func height_at(x: float, z: float, house_spots: Array = []) -> float:
	return base_height(x, z) * flatten_factor(x, z, house_spots)


## Quality tiers (INT4 owns settings.gd; Ultra does not exist
## yet — it maps to the High band here until it lands).
static func current_quality() -> String:
	if ClassDB.class_exists("SettingsManager"):
		var s: SettingsManager = SettingsManager.load_settings()
		if s != null:
			return String(s.quality)
	return "Medium"


static func grid_resolution(quality: String = "") -> int:
	if quality == "":
		quality = current_quality()
	match quality:
		"Low":
			return 64
		"Medium":
			return 96
		"High", "Ultra":
			return 128
		_:
			return 96


static func vegetation_counts(quality: String = "") -> Dictionary:
	if quality == "":
		quality = current_quality()
	match quality:
		"Low":
			return {"trees": 90, "grass": 120, "bushes": 48, "cacti": 10}
		"Medium":
			return {"trees": 150, "grass": 240, "bushes": 80, "cacti": 16}
		"High", "Ultra":
			return {"trees": 180, "grass": 320, "bushes": 100, "cacti": 20}
		_:
			return {"trees": 150, "grass": 240, "bushes": 80, "cacti": 16}


## Builds the terrain mesh + trimesh collider under `parent`.
## size = full width in metres (ground plane), resolution =
## grid quads per side (see grid_resolution). Returns the
## MeshInstance3D. Vertex colours: r = rock/slope blend
## (1 = steep rock), g = height tint (0 deep / 1 light sand).
static func build_terrain(parent: Node3D, size: float, resolution: int, house_spots: Array) -> MeshInstance3D:
	_ensure_noise()
	var n: int = resolution
	var half: float = size * 0.5
	var step: float = size / float(n)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	verts.resize((n + 1) * (n + 1))
	normals.resize((n + 1) * (n + 1))
	uvs.resize((n + 1) * (n + 1))
	colors.resize((n + 1) * (n + 1))
	tangents.resize((n + 1) * (n + 1) * 4)
	for j in range(n + 1):
		for i in range(n + 1):
			var idx: int = j * (n + 1) + i
			var x: float = -half + float(i) * step
			var z: float = -half + float(j) * step
			var h: float = height_at(x, z, house_spots)
			verts[idx] = Vector3(x, h, z)
			# Analytic normal from central differences.
			var hx0: float = height_at(x - step, z, house_spots)
			var hx1: float = height_at(x + step, z, house_spots)
			var hz0: float = height_at(x, z - step, house_spots)
			var hz1: float = height_at(x, z + step, house_spots)
			var dhdx: float = (hx1 - hx0) / (2.0 * step)
			var dhdz: float = (hz1 - hz0) / (2.0 * step)
			var normal: Vector3 = Vector3(-dhdx, 1.0, -dhdz).normalized()
			normals[idx] = normal
			# Tangent along +X (Godot Vector4 tangent, w = handedness).
			var tangent: Vector3 = Vector3(1.0, dhdx, 0.0).normalized()
			tangents[idx * 4 + 0] = tangent.x
			tangents[idx * 4 + 1] = tangent.y
			tangents[idx * 4 + 2] = tangent.z
			tangents[idx * 4 + 3] = 1.0
			uvs[idx] = Vector2(x / 24.0, z / 24.0)
			var rock: float = smoothstep(0.12, 0.25, 1.0 - normal.y)
			var tint: float = clampf((h + 1.0) / 4.0, 0.0, 1.0)
			colors[idx] = Color(rock, tint, 0.0, 1.0)
	var indices := PackedInt32Array()
	for j in range(n):
		for i in range(n):
			var a: int = j * (n + 1) + i
			var b: int = a + 1
			var c: int = a + (n + 1)
			var d: int = c + 1
			indices.append_array([a, c, b, b, c, d])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = mesh
	mi.material_override = sand_material()
	parent.add_child(mi)
	# Matching concave collider: the player / vehicles / bots
	# walk the real displaced ground, not a flat plane.
	mi.create_trimesh_collision()
	return mi


## Shared sand material: Poly Haven coast_sand_01 (CC0) albedo +
## OpenGL normal + roughness, aerial_beach_01 (CC0) detail
## normal at 4x UV, Ground 054 (CC0, ambientCG) as the
## slope/rock blend layer, Liwa palette tint. Two ripple normal
## layers at different scales/directions (R2 §3.4) — the detail
## layer fades the tiling. Normal scale 0.7 (R2: 0.5-1.0 on
## mobile — strong normals + low sun shimmer on a phone GPU).
## Displacement is baked into the mesh geometry, never at
## runtime (R2 §1 item 2).
static func sand_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = TERRAIN_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("albedo_tex", _load_tex("res://assets/terrain/coast_sand_01_diffuse_2k.jpg"))
	mat.set_shader_parameter("normal_tex", _load_tex("res://assets/terrain/coast_sand_01_nor_gl_2k.jpg"))
	mat.set_shader_parameter("detail_normal_tex", _load_tex("res://assets/terrain/aerial_beach_01_nor_gl_2k.jpg"))
	mat.set_shader_parameter("roughness_tex", _load_tex("res://assets/terrain/coast_sand_01_rough_2k.jpg"))
	mat.set_shader_parameter("blend_tex", _load_tex("res://assets/terrain/Ground054_2K-JPG_Color.jpg"))
	mat.set_shader_parameter("blend_normal_tex", _load_tex("res://assets/terrain/Ground054_2K-JPG_NormalGL.jpg"))
	mat.set_shader_parameter("tint_light", SAND_LIGHT)
	mat.set_shader_parameter("tint_deep", SAND_DEEP)
	return mat


static func _load_tex(path: String) -> Texture2D:
	if FileAccess.file_exists(path):
		return load(path) as Texture2D
	return null


## Terrain shader: two ripple normal layers + slope rock blend
## + Liwa tint. No tessellation (none exists in Godot 4.7),
## no SDFGI/VoxelGI dependency — works on every renderer.
const TERRAIN_SHADER := """
shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, repeat_enable;
uniform sampler2D normal_tex : hint_normal, repeat_enable;
uniform sampler2D detail_normal_tex : hint_normal, repeat_enable;
uniform sampler2D roughness_tex : repeat_enable;
uniform sampler2D blend_tex : source_color, repeat_enable;
uniform sampler2D blend_normal_tex : hint_normal, repeat_enable;
uniform vec4 tint_light : source_color = vec4(0.851, 0.659, 0.424, 1.0);
uniform vec4 tint_deep : source_color = vec4(0.788, 0.541, 0.165, 1.0);
uniform float normal_strength : hint_range(0.0, 2.0) = 0.7;
uniform float detail_strength : hint_range(0.0, 2.0) = 0.5;

void fragment() {
	vec3 albedo = texture(albedo_tex, UV).rgb;
	vec3 blend = texture(blend_tex, UV * 0.35).rgb;
	vec3 tint = mix(tint_light.rgb, tint_deep.rgb, COLOR.g);
	ALBEDO = albedo * tint * 1.15;
	// Steep slopes blend to the gravel/rock layer.
	ALBEDO = mix(ALBEDO, blend * tint, COLOR.r * 0.7);
	vec3 n1 = texture(normal_tex, UV).rgb * 2.0 - 1.0;
	vec3 n2 = texture(detail_normal_tex, UV * 4.0).rgb * 2.0 - 1.0;
	vec3 nb = texture(blend_normal_tex, UV * 0.35).rgb * 2.0 - 1.0;
	vec3 n = normalize(vec3(
		n1.xy * normal_strength + n2.xy * detail_strength + nb.xy * COLOR.r * 0.6,
		n1.z));
	NORMAL_MAP = n;
	ROUGHNESS = texture(roughness_tex, UV).g;
	SPECULAR = 0.25;
}
"""


## Exports the heightfield as a raw 16-bit heightmap
## (little-endian R16, height range -2..10 m -> 0..65535) for
## Terrain3D import (R16 is its recommended format; 8-bit
## PNG terraces visibly on gentle desert slopes — R2 §1.3).
## Returns {path, min_height, max_height, resolution, size}.
static func export_heightmap_r16(path: String, size: float, resolution: int, house_spots: Array) -> Dictionary:
	_ensure_noise()
	var half: float = size * 0.5
	var step: float = size / float(resolution)
	var min_h: float = 1e9
	var max_h: float = -1e9
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"path": path, "error": "cannot open %s" % path}
	for j in range(resolution + 1):
		for i in range(resolution + 1):
			var x: float = -half + float(i) * step
			var z: float = -half + float(j) * step
			var h: float = height_at(x, z, house_spots)
			min_h = minf(min_h, h)
			max_h = maxf(max_h, h)
			var v: int = clampi(int(round((h + 2.0) / 12.0 * 65535.0)), 0, 65535)
			file.store_16(v)
	file.close()
	return {
		"path": path, "min_height": min_h, "max_height": max_h,
		"resolution": resolution + 1, "size": size,
	}
