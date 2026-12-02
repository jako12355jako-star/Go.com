extends Node3D
## "Dust Valley" — INT2 rebuild (2026-12-02): real displaced
## terrain, furnished houses, real destruction.
##
## TERRAIN: the flat plane is gone. The ground is a displaced
## heightfield built by scripts/terrain.gd (DesertTerrain):
## FastNoiseLite dunes (linear/seif, slip face ~32°), wadi
## channels, star-dune peaks, Liwa palette #D9A86C / #C98A2A,
## Poly Haven CC0 sand PBR (2K albedo + normal + roughness) with
## an ambientCG Ground054 blend layer. The height function is
## DesertTerrain.height_at(x, z) — the single source of truth
## for placement (loot, spawns, vegetation, crates). House pads,
## roads, river and swamp are flattened to 0, so player / vehicle
## / bot movement (flat-ground assumptions in player.gd,
## vehicle.gd, bot.gd) is unaffected. Play-area slopes stay
## <= ~20° except 32° slip faces outside flattened areas.
## Terrain3D (MIT v1.1.0) was EVALUATED, not installed: it loads
## on desktop 4.7.2, but the R2 hard gate (a) — a week-1 phone
## test on the Redmi 13C before building Dust Valley v2 — cannot
## be met in this session, and Terrain3D on Android is "still a
## bit experimental" per its own docs. A throwaway phone-test APK
## is built (docs/terrain3d-phone-test.md); until it PASSES on
## the real phone, the code heightfield ships. terrain.gd exports
## a 16-bit heightmap for later Terrain3D import.
##
## HOUSES: 12 distinct archetypes (R4 §9 spec) with real
## interiors — Kenney Furniture Kit CC0 .glb props (60 files in
## assets/models/furniture/) plus ORIGINAL majlis props built in
## code (no free pack exists for majlis seating / dallah).
## Every wall is a destructible
## (scripts/destruction.gd); lamps carry real OmniLight3D.
##
## DESTRUCTION: VoronoiShatter (MIT, vendored in
## addons/voronoishatter/) + Jummit godot-destruction-plugin
## (MIT, vendored in addons/destruction/) + Blender Cell Fracture
## bakes (assets/models/destruction/). The blast hook is one line
## at the end of ExplosionForce.apply_blast (grenades + vehicle
## explosions). Rockets still use the legacy world.explode_grenade
## path (world.gd, out of INT2 scope) — no destruction until
## player.gd's rocket sites migrate to apply_blast.
##
## World bounds: MAP_SIZE 400 -> 520, PLAY_RADIUS 180 -> 240.
## Zone phases in world.gd are UNCHANGED (180 m start) — the
## enlarged ring is outskirts beyond the first zone; the
## coordinator scales ZONE_PHASES later. River stays at x=175
## (swim rect 162-188 in player.gd unchanged); swamp rect
## unchanged; house positions unchanged, footprints per R4.
## Caves: NOT built — heightfields can't do caves and no verified
## CC0 cave kit exists (R2 hard gate c); mesh inserts are future
## work. Oasis pool: not added (river already works;
## GodotLearning Stylized Water is the verified next step).

const PickupScript := preload("res://scripts/pickup.gd")

const MAP_SIZE := 520.0
const PLAY_RADIUS := 240.0

# House spots: [position, width, depth, wall colour, roof colour].
# Positions kept from the original map; footprints are the R4 §9
# spec (12 archetypes, one per spot, in HOUSE_ARCHETYPES order).
# Shared with the clearance checks so nothing is ever placed
# inside a house or across a doorway.
const HOUSE_SPOTS: Array = [
	[Vector3(-60, 0, -50), 12.0, 10.0, Color(0.92, 0.88, 0.78), Color(0.6, 0.25, 0.2)],
	[Vector3(-45, 0, -50), 10.0, 8.0, Color(0.95, 0.93, 0.88), Color(0.25, 0.35, 0.55)],
	[Vector3(-60, 0, -35), 8.0, 8.0, Color(0.88, 0.78, 0.6), Color(0.35, 0.55, 0.45)],
	[Vector3(-20, 0, 60), 9.0, 7.0, Color(0.9, 0.85, 0.7), Color(0.5, 0.5, 0.52)],
	[Vector3(-5, 0, 60), 7.0, 6.0, Color(0.72, 0.58, 0.42), Color(0.55, 0.42, 0.28)],
	[Vector3(20, 0, -80), 6.0, 5.0, Color(0.9, 0.85, 0.7), Color(0.75, 0.3, 0.25)],
	[Vector3(35, 0, -80), 5.0, 4.0, Color(0.95, 0.93, 0.88), Color(0.7, 0.15, 0.15)],
	[Vector3(90, 0, 40), 8.0, 6.0, Color(0.75, 0.72, 0.68), Color(0.35, 0.35, 0.38)],
	[Vector3(105, 0, 40), 12.0, 6.0, Color(0.6, 0.45, 0.3), Color(0.45, 0.32, 0.2)],
	[Vector3(-110, 0, 90), 15.0, 12.0, Color(0.88, 0.8, 0.62), Color(0.2, 0.5, 0.55)],
	[Vector3(-95, 0, 90), 8.0, 8.0, Color(0.55, 0.5, 0.45), Color(0.4, 0.35, 0.3)],
	[Vector3(60, 0, -140), 9.0, 7.0, Color(0.7, 0.68, 0.62), Color(0.85, 0.7, 0.2)],
]

# R4 §9 archetype list, one per HOUSE_SPOTS entry, in order.
const HOUSE_ARCHETYPES: Array[String] = [
	"villa3", "villa_modern", "majlis", "farmhouse", "mudbrick",
	"shop", "kiosk", "garage", "stable", "market", "ruin", "construction",
]

# Per-house loot bias (R4 §9 loot rules, adapted to the pickup
# types that exist — there is no "money" pickup type, so money
# becomes health / armour / ammo). _build_loot reads these in
# parallel with loot_points (two points per house, in order).
const HOUSE_LOOT_TYPES: Array = [
	["weapon_rifle", "health"], ["weapon_smg", "armour"],
	["weapon_shotgun", "health"], ["weapon_rifle", "grenade"],
	["weapon_rifle", "health"], ["pistol_ammo", "health"],
	["smg_ammo", "grenade"], ["grenade", "armour"],
	["weapon_rifle", "health"], ["health", "armour"],
	["smg_ammo", "grenade"], ["weapon_rifle", "armour"],
]

# Kenney Furniture Kit ships MINIATURE (probe: table 0.84x0.33 m,
# chair 0.2x0.47 m, sofa 0.98x0.46 m — about half real size).
# Scale factors below are MEASURED from the .glb AABBs
# (tests/int2_glb_probe.gd), not guessed. Default 2.0.
const FURN_SCALE := {
	"bedSingle": 1.0, "bedDouble": 1.0, "bedBunk": 1.0,
	"rugRectangle": 1.5, "rugRound": 1.5, "rugSquare": 1.5,
	"toilet": 0.6, "shower": 0.7, "bathtub": 1.4,
	"stairs": 2.24, "stairsOpen": 2.24, # rise 1.34 m -> 3.0 m floor
	"laptop": 0.6, "bathroomSink": 1.5,
	"lampRoundFloor": 1.5, "lampSquareFloor": 1.5, "lampRoundTable": 1.5,
	"kitchenCoffeeMachine": 1.5, "kitchenMicrowave": 1.5, "toaster": 1.5,
	"radio": 1.5, "trashcan": 1.0, "pottedPlant": 1.0,
	"plantSmall1": 2.0, "plantSmall2": 2.0, "plantSmall3": 2.0,
}

# Kenney Nature Kit is miniature too (palm 1.5 m tall, cactus
# 0.75 m, rock 1 m). R2: rescale x3-x6. Palms x5 -> ~7.5 m.
const NATURE_SCALE := {
	"tree_palm": 5.0, "tree_palmTall": 5.0,
	"tree_palmDetailedTall": 5.0, "tree_palmShort": 5.0,
	"cactus_tall": 3.0, "cactus_short": 3.0,
	"rock_largeA": 3.0, "rock_largeB": 3.0, "rock_largeC": 3.0,
	"rock_tallA": 3.0, "rock_tallB": 3.0,
	"rock_smallA": 3.0, "rock_smallB": 3.0, "rock_smallC": 3.0,
	"rock_smallFlatA": 3.0, "rock_smallTopA": 3.0, "stone_largeA": 3.0,
	"plant_bush": 3.0, "plant_bushLarge": 3.0, "plant_bushSmall": 3.0,
	"plant_bushDetailed": 3.0, "grass": 2.0, "grass_large": 2.0,
	"fence_simple": 2.0, "fence_planks": 2.0, "ground_pathRocks": 2.0,
}

# Field loot caches (the other 24 loot points are inside houses).
const FIELD_LOOT_SPOTS: Array[Vector3] = [
	Vector3(-40, 0.6, 10), Vector3(0, 0.6, -20), Vector3(40, 0.6, 20),
	Vector3(-80, 0.6, 0), Vector3(80, 0.6, -40), Vector3(0, 0.6, 100),
	Vector3(-120, 0.6, -60), Vector3(120, 0.6, 80), Vector3(10, 0.6, -120),
	Vector3(-30, 0.6, -110),
]

# Vehicle spawn spots from world.gd — keep clear of cover.
const VEHICLE_SPOTS: Array[Vector3] = [
	Vector3(-40, 0.5, 10), Vector3(70, 0.5, -20), Vector3(-10, 0.5, 30),
]

# Rock-formation cluster centres (each gets 3–5 boulders).
const ROCK_CLUSTERS: Array[Vector3] = [
	Vector3(-100, 0, -110), Vector3(-30, 0, 110), Vector3(60, 0, 60),
	Vector3(120, 0, -60), Vector3(-140, 0, 10), Vector3(30, 0, -150),
	Vector3(150, 0, 60), Vector3(0, 0, -45),
]

# Satellite peaks beside the two main mountains:
# [position, radius, vertical flattening].
const SATELLITE_PEAKS: Array = [
	[Vector3(-105, 0, -155), 18.0, 0.45],
	[Vector3(-168, 0, -98), 16.0, 0.45],
	[Vector3(102, 0, -158), 18.0, 0.45],
	[Vector3(150, 0, -152), 10.0, 0.45],
	[Vector3(104, 0, -98), 16.0, 0.45],
]

const MOUNTAIN_SPOTS: Array[Vector3] = [
	Vector3(-140, 0, -130), Vector3(130, 0, -130),
]

var spawn_points: Array[Vector3] = []
var loot_points: Array[Vector3] = []
# Parallel to loot_points: the pickup type at each point
# (house points use HOUSE_LOOT_TYPES; field points use the
# default cycle in _build_loot). Kept separate so _build_house
# can append both in one place.
var loot_types: Array[String] = []
var _rng := RandomNumberGenerator.new()

# .glb scene + AABB caches (furniture / nature props):
# every model is loaded once, its combined AABB measured once.
var _glb_scene_cache: Dictionary = {}
var _glb_aabb_cache: Dictionary = {}

# Water ambience trigger state (see _build_water_ambience).
var _water_area: Area3D = null
var _water_ambience_player: AudioStreamPlayer3D = null
var _water_ambience_bodies: int = 0

# Original river shader (written for this project — no copied
# shader code). Two scrolling layers of the project's own
# water.png, a depth tint, animated foam at both banks and sun
# glints; a gentle vertex ripple on the subdivided plane.
# Boujie Water Shader was NOT installed (see note in
# _build_roads_and_river): it is an endless camera-following
# ocean, not a fixed 26 m river strip, and it would need its own
# plane setup plus a buoyancy layer — Bounded Buoyancy only
# floats RigidBody3Ds, while swimming here is a rectangle state
# in player.gd (out of scope for this task). The existing river
# is improved in place instead.
const WATER_SHADER := """
shader_type spatial;
render_mode specular_schlick_ggx, blend_mix, depth_draw_opaque, cull_disabled;

uniform sampler2D water_tex : source_color, repeat_enable;
uniform vec4 deep_color : source_color = vec4(0.08, 0.32, 0.52, 0.92);
uniform vec4 shallow_color : source_color = vec4(0.22, 0.55, 0.68, 0.85);
uniform vec4 foam_color : source_color = vec4(0.9, 0.95, 0.95, 0.9);
uniform float flow_speed : hint_range(0.0, 0.2) = 0.045;
uniform float foam_band : hint_range(0.0, 0.3) = 0.10;
uniform float sparkle : hint_range(0.0, 1.0) = 0.35;

void vertex() {
	// Gentle ripple (max +/-0.02 m, so the surface never rises
	// above the sand islands at y = 0.12).
	VERTEX.y += sin(VERTEX.x * 0.8 + TIME * 1.1) * 0.01
		+ cos(VERTEX.z * 0.35 + TIME * 0.8) * 0.01;
}

void fragment() {
	// Tile the texture along the river (long axis = UV.y) and
	// scroll two layers in opposite directions for flow.
	vec2 uv = UV * vec2(2.0, 30.0);
	vec2 drift = vec2(0.0, TIME * flow_speed);
	vec3 layer_a = texture(water_tex, uv + drift).rgb;
	vec3 layer_b = texture(water_tex, uv * 1.7 - drift * 1.4 + 0.37).rgb;
	vec3 tex_col = mix(layer_a, layer_b, 0.5);
	// Depth tint: darker mid-river, lighter near the banks.
	float bank_dist = min(UV.x, 1.0 - UV.x) / 0.5;
	vec3 water_col = mix(deep_color.rgb, shallow_color.rgb, clamp(bank_dist, 0.0, 1.0) * 0.7);
	ALBEDO = mix(water_col, tex_col, 0.45);
	// Foam at both banks: animated broken stripes.
	float foam_edge = smoothstep(foam_band, 0.0, min(UV.x, 1.0 - UV.x));
	float stripes = 0.5 + 0.5 * sin(UV.y * 220.0 + TIME * 2.2 + sin(UV.y * 47.0) * 2.0);
	float foam = foam_edge * (0.35 + 0.65 * stripes);
	ALBEDO = mix(ALBEDO, foam_color.rgb, clamp(foam, 0.0, 1.0) * 0.8);
	// Sun glints where the two scrolling layers line up.
	float glint = smoothstep(0.75, 0.95, layer_a.r * layer_b.r * 2.2);
	ALBEDO += vec3(glint * sparkle * 0.25);
	ALPHA = mix(deep_color.a, shallow_color.a, clamp(bank_dist, 0.0, 1.0));
	ROUGHNESS = 0.12 + 0.15 * (1.0 - layer_b.g);
	SPECULAR = 0.65;
}
"""


func _ready() -> void:
	_rng.seed = 20261202
	# Terrain first: everything else reads height_at().
	DesertTerrain.configure(HOUSE_SPOTS, FIELD_LOOT_SPOTS, VEHICLE_SPOTS)
	_build_environment()
	_build_day_night()
	_build_ground()
	_build_roads_and_river()
	_build_water_ambience()
	_build_trees()
	_build_palms()
	_build_houses()
	_build_ground_detail()
	_build_mountains()
	_build_cover()
	_build_bushes()
	_build_cacti()
	_build_loot()
	_build_spawn_points()


func _mat(color: Color, rough: float = 0.9) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	return mat


func _add_box(parent: Node, size: Vector3, pos: Vector3, mat: Material, collide: bool = false, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	mesh.rotation = rot
	parent.add_child(mesh)
	if collide:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		body.position = pos
		body.rotation = rot
		parent.add_child(body)
	return mesh


# Ellipsoid collider that exactly matches a scaled sphere mesh.
# FIX (PERF1b: 74-81 Jolt errors per world build): the old code
# put the mesh scale on the StaticBody3D and a SphereShape3D
# inside it; Jolt substitutes a uniform ~0.7 scale for a
# non-uniform body scale, so dune/bush/boulder colliders were the
# WRONG SHAPE in-game. The ellipsoid is now baked into the shape
# itself — a convex hull of a scaled sphere's vertices — and the
# body carries NO scale. The shape centre sits at local y_off,
# exactly the mesh centre (old code divided y_off by the Y scale
# because the body scale stretched the child's local Y).
func _add_ellipsoid_collider(pos: Vector3, radius: float, mesh_scale: Vector3, y_off: float, rot_y: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.rotation.y = rot_y
	var col := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = _ellipsoid_points(radius, mesh_scale)
	col.shape = shape
	col.position = Vector3(0, y_off, 0)
	body.add_child(col)
	add_child(body)


# Vertices of a low-segment sphere scaled to the ellipsoid
# radii — the convex hull of these points IS the ellipsoid
# (a sphere's vertices are already a convex set).
func _ellipsoid_points(radius: float, scl: Vector3) -> PackedVector3Array:
	var sph := SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	sph.radial_segments = 12
	sph.rings = 6
	var arr: Array = sph.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var out := PackedVector3Array()
	out.resize(verts.size())
	for i in range(verts.size()):
		out[i] = verts[i] * scl
	return out


func _on_road(x: float, z: float, margin: float) -> bool:
	# Main roads (unchanged — the minimap draws these straight
	# lines): north-south at x = -40, east-west at z = 30, and
	# the spur at x = 70, z in [-150, 70].
	if absf(x + 40.0) < 4.0 + margin:
		return true
	if absf(z - 30.0) < 4.0 + margin:
		return true
	if absf(x - 70.0) < 4.0 + margin and z > -150.0 - margin and z < 70.0 + margin:
		return true
	return false


func _near_spawn(x: float, z: float, margin: float) -> bool:
	for i in range(16):
		var angle: float = TAU * float(i) / 16.0
		var r: float = 60.0 + float(i % 4) * 30.0
		if Vector2(x, z).distance_to(Vector2(cos(angle) * r, sin(angle) * r)) < 3.0 + margin:
			return true
	for spot in [Vector3(-55, 0, -42), Vector3(-12, 0, 55), Vector3(95, 0, 35)]:
		if Vector2(x, z).distance_to(Vector2(spot.x, spot.z)) < 3.0 + margin:
			return true
	return false


func _is_clear(x: float, z: float, margin: float) -> bool:
	# True when a solid / cover object may be placed here:
	# inside the playable bounds, off roads, river and swamp,
	# clear of houses, loot, vehicles and spawn points.
	# (Dunes are terrain now — no DUNE_SPOTS checks; dune
	# slopes are placement-legal, houses/roads stay flat.)
	if Vector2(x, z).length() > 245.0:
		return false
	if Vector2(x, z).length() < 25.0 + margin:
		return false
	if _on_road(x, z, margin):
		return false
	if x > 162.0 - margin:
		return false
	if x > -175.0 - margin and x < -125.0 + margin and z > 100.0 - margin and z < 140.0 + margin:
		return false
	for spot in HOUSE_SPOTS:
		if absf(x - spot[0].x) < float(spot[1]) / 2.0 + margin and absf(z - spot[0].z) < float(spot[2]) / 2.0 + margin:
			return false
	for spot in FIELD_LOOT_SPOTS:
		if Vector2(x, z).distance_to(Vector2(spot.x, spot.z)) < 3.0 + margin:
			return false
	for spot in VEHICLE_SPOTS:
		if Vector2(x, z).distance_to(Vector2(spot.x, spot.z)) < 4.0 + margin:
			return false
	if _near_spawn(x, z, margin):
		return false
	return true


func _far_enough(placed: Array[Vector2], x: float, z: float, sep: float) -> bool:
	for p in placed:
		if Vector2(x, z).distance_to(p) < sep:
			return false
	return true


func _build_environment() -> void:
	# Late-afternoon desert light: the sun sits lower and warmer
	# than midday, so shadows stretch long across the dunes, the
	# horizon glows warm, and the scene stays bright enough to
	# read enemies at distance (ambient 0.55 + exposure 1.05).
	# Nothing here touches the quality system: settings.gd still
	# controls MSAA / viewport scale and world.gd still disables
	# sun shadows on Low.
	var env_node := WorldEnvironment.new()
	env_node.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.48, 0.85)
	sky_mat.sky_horizon_color = Color(0.98, 0.72, 0.48)
	sky_mat.ground_bottom_color = Color(0.45, 0.36, 0.26)
	sky_mat.ground_horizon_color = Color(0.95, 0.7, 0.48)
	sky_mat.sun_angle_max = 30.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color(0.92, 0.78, 0.6)
	env.fog_density = 0.0035
	env.fog_sun_scatter = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_bloom = 0.15
	env.glow_intensity = 0.7
	env_node.environment = env
	add_child(env_node)
	# Directional sun with shadows (quality Low disables shadows
	# at runtime via world.gd reading the settings).
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-32, -35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 220.0
	sun.shadow_bias = 0.05
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.82, 0.6)
	add_child(sun)


func _build_day_night() -> void:
	# Stage 1 §B: wire the orphan DayNightCycle + DynamicLights.
	# DECISION (evidence in docs/attribution-int2.md): WIRE these,
	# do NOT replace them with Sky3D. DayNightCycle reproduces
	# map.gd's exact 16:00 first frame, is quality-scaled, and
	# already integrates with DynamicLights via the "day_night"
	# group + get_darkness(). Sky3D would fight it for the same
	# Sun / WorldEnvironment, change the first frame, and expose
	# no get_darkness() for the headlight/torch polling.
	# Both nodes live under Map so they exist before World spawns
	# players; DayNightCycle discovers Map's Sun / WorldEnvironment
	# itself (parent search + find_child, 5 s retry) and
	# DynamicLights self-registers via its "dynamic_lights" group.
	# The muzzle-flash / explosion / fire call sites in player.gd,
	# bot.gd, grenade.gd and vehicle.gd are NOT wired here (those
	# files belong to other specialists — see dynamic_lights.gd
	# header); night headlights + torch work from this wiring
	# alone because DynamicLights polls the day_night group.
	var dn := DayNightCycle.new()
	dn.name = "DayNight"
	add_child(dn)
	var dl := DynamicLights.new()
	dl.name = "DynamicLights"
	add_child(dl)


func _build_ground() -> void:
	# INT2: real displaced terrain (see header). DesertTerrain
	# builds one ArrayMesh grid with analytic normals, vertex
	# colours (slope-rock blend + height tint) and the Poly Haven
	# sand PBR shader, plus a matching trimesh collider — the
	# ground IS the heightfield, not a flat plane with bumps on
	# top. Resolution follows the quality tier (Low 64 / Medium
	# 96 / High+Ultra 128); the mesh is rebuilt per tier, so the
	# height function and the mesh always agree.
	var res: int = DesertTerrain.grid_resolution()
	DesertTerrain.build_terrain(self, MAP_SIZE, res, HOUSE_SPOTS)


func _build_track(points: Array, width: float, mat: Material) -> void:
	# A winding dirt track: short straight segments chained
	# along the given waypoints, each rotated to its heading.
	for i in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var mid: Vector3 = (a + b) * 0.5
		var length: float = a.distance_to(b) + 1.5
		var angle: float = atan2(b.x - a.x, b.z - a.z)
		_add_box(self, Vector3(width, 0.05, length), Vector3(mid.x, 0.03, mid.z), mat, false, Vector3(0, angle, 0))


func _build_roads_and_river() -> void:
	# Main roads: dark strips slightly above the ground.
	# Positions unchanged (minimap draws these exact lines).
	var road_mat := _mat(Color(0.22, 0.22, 0.24))
	if FileAccess.file_exists("res://assets/textures/road.png"):
		road_mat.albedo_texture = load("res://assets/textures/road.png")
		road_mat.uv1_scale = Vector3(20, 1, 1)
	_add_box(self, Vector3(8, 0.06, MAP_SIZE), Vector3(-40, 0.04, 0), road_mat)
	_add_box(self, Vector3(MAP_SIZE, 0.06, 8), Vector3(0, 0.04, 30), road_mat)
	_add_box(self, Vector3(8, 0.06, 220), Vector3(70, 0.04, -40), road_mat)
	# Sandy shoulders alongside the two main roads.
	var shoulder_mat := _mat(Color(0.85, 0.72, 0.5))
	_add_box(self, Vector3(1.6, 0.04, MAP_SIZE), Vector3(-45.8, 0.025, 0), shoulder_mat)
	_add_box(self, Vector3(1.6, 0.04, MAP_SIZE), Vector3(-34.2, 0.025, 0), shoulder_mat)
	_add_box(self, Vector3(MAP_SIZE, 0.04, 1.6), Vector3(0, 0.025, 24.2), shoulder_mat)
	_add_box(self, Vector3(MAP_SIZE, 0.04, 1.6), Vector3(0, 0.025, 35.8), shoulder_mat)
	# Worn patches on the asphalt (repairs / tyre-darkened spots).
	var wear_mat := _mat(Color(0.16, 0.16, 0.18))
	var wear_light := _mat(Color(0.32, 0.32, 0.34))
	for i in range(12):
		var on_ns: bool = i % 2 == 0
		var wmat: Material = wear_mat if i % 3 == 0 else wear_light
		if on_ns:
			_add_box(self, Vector3(_rng.randf_range(2.0, 4.5), 0.02, _rng.randf_range(3.0, 7.0)), Vector3(-40.0 + _rng.randf_range(-1.5, 1.5), 0.075, _rng.randf_range(-240.0, 240.0)), wmat)
		else:
			_add_box(self, Vector3(_rng.randf_range(3.0, 7.0), 0.02, _rng.randf_range(2.0, 4.5)), Vector3(_rng.randf_range(-240.0, 240.0), 0.075, 30.0 + _rng.randf_range(-1.5, 1.5)), wmat)
	# Centre line dashes on both main roads.
	var dash_mat := _mat(Color(0.9, 0.85, 0.5))
	for z in range(-250, 251, 12):
		_add_box(self, Vector3(0.4, 0.02, 3), Vector3(-40, 0.09, float(z)), dash_mat)
	for x in range(-250, 251, 12):
		_add_box(self, Vector3(3, 0.02, 0.4), Vector3(float(x), 0.09, 30), dash_mat)
	# Winding dirt tracks branching off the main roads: town to
	# the east houses, east-west road down to the swamp, and the
	# north-south road up to the north-west mountain base.
	var track_mat := _mat(Color(0.62, 0.48, 0.3))
	if FileAccess.file_exists("res://assets/textures/dirt.png"):
		track_mat.albedo_texture = load("res://assets/textures/dirt.png")
		track_mat.uv1_scale = Vector3(6, 1, 1)
	_build_track([Vector3(-48, 0, -38), Vector3(-20, 0, -10), Vector3(10, 0, 5), Vector3(45, 0, 15), Vector3(75, 0, 30)], 5.0, track_mat)
	_build_track([Vector3(-100, 0, 30), Vector3(-115, 0, 55), Vector3(-110, 0, 80), Vector3(-122, 0, 98)], 4.5, track_mat)
	_build_track([Vector3(-40, 0, -140), Vector3(-65, 0, -150), Vector3(-88, 0, -142), Vector3(-100, 0, -125)], 4.5, track_mat)
	# Small roadside stones along the north-south road.
	var stone_mat := _mat(Color(0.6, 0.57, 0.52))
	for z in range(-240, 241, 26):
		for side in [-1.0, 1.0]:
			var stone := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			var r: float = _rng.randf_range(0.25, 0.5)
			sphere.radius = r
			sphere.height = r * 1.4
			stone.mesh = sphere
			stone.material_override = stone_mat
			stone.position = Vector3(-40.0 + side * _rng.randf_range(5.2, 6.2), r * 0.3, float(z) + _rng.randf_range(-4.0, 4.0))
			stone.scale = Vector3(1, 0.7, 1)
			add_child(stone)
	# River: blue strip along the east edge. Position/size
	# unchanged — player.gd swims for x in [162, 188].
	# The surface is a subdivided plane (26 x 400 m, centred at
	# x = 175, surface at y = 0.09 — the same footprint and
	# height as the old box) so the WATER_SHADER above can ripple
	# it in the vertex shader; a plain box has only 4 top-face
	# vertices and cannot ripple. The swim rect is untouched.
	var water_mesh := MeshInstance3D.new()
	var water_plane := PlaneMesh.new()
	water_plane.size = Vector2(26, MAP_SIZE)
	water_plane.subdivide_width = 8
	water_plane.subdivide_depth = 64
	water_mesh.mesh = water_plane
	water_mesh.position = Vector3(175, 0.09, 0)
	if FileAccess.file_exists("res://assets/textures/water.png"):
		var water_shader := Shader.new()
		water_shader.code = WATER_SHADER
		var water_mat := ShaderMaterial.new()
		water_mat.shader = water_shader
		water_mat.set_shader_parameter("water_tex", load("res://assets/textures/water.png"))
		water_mesh.material_override = water_mat
	else:
		# No texture: fall back to the old flat translucent blue.
		var water_mat := StandardMaterial3D.new()
		water_mat.albedo_color = Color(0.2, 0.5, 0.75, 0.9)
		water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		water_mat.roughness = 0.15
		water_mesh.material_override = water_mat
	add_child(water_mesh)
	# Sandy banks on both sides of the river.
	var bank_mat := _mat(Color(0.86, 0.74, 0.52))
	_add_box(self, Vector3(4, 0.04, MAP_SIZE), Vector3(159, 0.03, 0), bank_mat)
	_add_box(self, Vector3(4, 0.04, MAP_SIZE), Vector3(191, 0.03, 0), bank_mat)
	# Reeds along the west bank and two low sand islands
	# (visual only, no collision — the river stays swimmable).
	# INT2 + PERF1b: via PropInstancing.scatter() ("reed" kind).
	# Same 42 reeds, same bank, heights 0.8-1.5 m, same tone.
	var reed_trs: Array = []
	var reed_cols: Array = []
	for i in range(42):
		var h: float = _rng.randf_range(0.8, 1.5)
		var rx: float = _rng.randf_range(158.5, 161.5)
		var rz: float = _rng.randf_range(-250.0, 250.0)
		var ry: float = DesertTerrain.height_at(rx, rz, HOUSE_SPOTS)
		var lean := Basis.from_euler(Vector3(_rng.randf_range(-0.08, 0.08), 0.0, _rng.randf_range(-0.08, 0.08)))
		reed_trs.append(Transform3D(lean.scaled(Vector3(1, h, 1)), Vector3(rx, ry, rz)))
		reed_cols.append(Color(0.25, 0.5, 0.22))
	PropInstancing.scatter(self, "reed", reed_trs, reed_cols, SettingsManager.load_settings().quality)
	for island in [Vector3(175, 0.08, -80), Vector3(175, 0.08, 110)]:
		_add_box(self, Vector3(7, 0.08, 12), island, bank_mat)


func _build_water_ambience() -> void:
	# Water ambience trigger: an Area3D over the river (x 158–192,
	# a little wider than the swim rect 162–188 so the sound fades
	# in as the player reaches the bank, z +/-200, y -1.5..4.5).
	# Starts the "water_ambience" loop (assets/sfx/water.wav,
	# already in Sfx.LOOP_EVENTS) when the LOCAL player enters and
	# stops it when they leave. Bots / remote players never
	# trigger it: only bodies in group "player" with
	# is_local_player() count (player.gd:118). The loop player is
	# parented to this area, so the sound stays positional at the
	# river instead of following the player. No new meshes or
	# lights — one Area3D + one collision shape.
	_water_area = Area3D.new()
	_water_area.name = "WaterAmbienceArea"
	_water_area.position = Vector3(175, 1.5, 0)
	_water_area.collision_layer = 0
	_water_area.collision_mask = 2 # player CharacterBody3D layer (player.gd)
	_water_area.monitoring = true
	_water_area.monitorable = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(34, 6, MAP_SIZE)
	shape.shape = box
	_water_area.add_child(shape)
	_water_area.body_entered.connect(_on_water_area_body_entered)
	_water_area.body_exited.connect(_on_water_area_body_exited)
	add_child(_water_area)


func _on_water_area_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	if not body.has_method("is_local_player") or not body.is_local_player():
		return
	_water_ambience_bodies += 1
	if _water_ambience_bodies == 1 and _water_ambience_player == null:
		# Verified API in sfx.gd: play_loop_3d(event, parent)
		# returns the AudioStreamPlayer3D; stop_loop() frees it.
		_water_ambience_player = Sfx.play_loop_3d("water_ambience", _water_area)
		if _water_ambience_player != null:
			_water_ambience_player.volume_db = -10.0
			_water_ambience_player.max_distance = 90.0


func _on_water_area_body_exited(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	if not body.has_method("is_local_player") or not body.is_local_player():
		return
	_water_ambience_bodies = maxi(0, _water_ambience_bodies - 1)
	if _water_ambience_bodies == 0 and _water_ambience_player != null:
		Sfx.stop_loop(_water_ambience_player)
		_water_ambience_player = null


# --- INT2 vegetation via PERF1b PropInstancing (R2 budget:
# <10 draw calls, <150k tris for all vegetation) ---------------
# Trees / grass / bushes / reeds are built with
# PropInstancing.scatter() — chunked (120 m) MultiMeshes with 2
# LOD bands + visibility ranges (coordinator decision
# 2026-12-02: PERF1b's module adopted, the old global MultiMesh
# version replaced, NOT kept alongside). Chunking culls
# off-screen chunks; LOD1 halves far-field tris. Kenney GLB
# hero props (palms, cacti, scatter rocks) stay on _make_multimesh
# / _place_glb_prop with their own materials — PropInstancing
# covers primitive kinds only. Displaced boulders stay individual
# meshes (the smooth "boulder" kind would regress their varied
# silhouettes). Wind sway is gone with the old foliage shader
# (PERF1b's shared material is static; sway can return as a
# shader on the merged meshes in a PERF1b follow-up).

func _merge_primitives(parts: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var base: int = 0
	for part in parts:
		var m: Mesh = part["mesh"]
		var xf: Transform3D = part["xform"]
		var arr: Array = m.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var basis: Basis = xf.basis
		for i in range(v.size()):
			verts.append(xf * v[i])
			normals.append((basis * n[i]).normalized())
		if idx.is_empty():
			for i in range(v.size()):
				indices.append(base + i)
		else:
			for i in range(idx.size()):
				indices.append(base + idx[i])
		base += v.size()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


func _make_multimesh(mesh: Mesh, material: Material, transforms: Array, colors: PackedColorArray) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	# use_colors MUST be set before instance_count (Godot errors
	# "Instance count must be 0 to toggle whether colors are
	# used" otherwise — this bit the rock scatter, which passes
	# a full white colour array).
	var use_col: bool = colors.size() == transforms.size()
	mm.use_colors = use_col
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		if use_col:
			mm.set_instance_color(i, colors[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	if material != null:
		inst.material_override = material
	add_child(inst)
	return inst


func _sphere_mesh(radius: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	return s


# --- INT2 .glb prop placement ------------------------------------
# _place_glb_prop: load a .glb from assets/models/<dir>/, centre
# its AABB on the target position (bottom on the floor), apply
# rotation + measured scale. kind == "" means scenery (no
# collider, no destructible registration). Otherwise the prop
# gets a box collider sized to the scaled AABB and registers as
# a destructible of `kind` / `material` (hp from
# Destruction.hp_for_material); `loot_type` spawns a pickup on
# break (shelf stashes). Returns the prop root, or null when the
# file is missing (caller falls back to a procedural box prop).
func _place_glb_prop(parent: Node, dir: String, model: String, pos: Vector3, rot_y: float, kind: String, material: String, house: Node, loot_type: String = "") -> Node3D:
	var path: String = "res://assets/models/%s/%s.glb" % [dir, model]
	var scene: PackedScene = _glb_scene_cache.get(path, null)
	if scene == null:
		if not FileAccess.file_exists(path):
			return null
		scene = load(path) as PackedScene
		if scene == null:
			return null
		_glb_scene_cache[path] = scene
	var scale: float = 2.0
	if dir == "furniture":
		scale = float(FURN_SCALE.get(model, 2.0))
	elif dir == "nature":
		scale = float(NATURE_SCALE.get(model, 2.0))
	var inst: Node = scene.instantiate()
	# Measure the AABB at scale 1 (before scaling the instance).
	var box: AABB = AABB()
	var found: bool = false
	if _glb_aabb_cache.has(path):
		box = _glb_aabb_cache[path]
		found = true
	else:
		var res: Array = _measure_aabb_rec(inst, Transform3D.IDENTITY, AABB(), false)
		box = res[0]
		found = bool(res[1])
		if found:
			_glb_aabb_cache[path] = box
	if not found:
		inst.free()
		return null
	var root := Node3D.new()
	root.name = "Prop_%s" % model
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	inst.scale = Vector3(scale, scale, scale)
	# Centre the model on the root: -AABB centre (x,z), -AABB min (y).
	inst.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
	root.add_child(inst)
	if kind == "":
		return root
	var size: Vector3 = box.size * scale
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(0, size.y * 0.5, 0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	root.add_child(body)
	Destruction.register_destructible(root, Destruction.hp_for_material(material), kind, material, house, body, loot_type)
	return root


# [AABB, found] of all MeshInstance3D meshes under node.
func _measure_aabb_rec(node: Node, xf: Transform3D, box: AABB, found: bool) -> Array:
	var cur_box: AABB = box
	var cur_found: bool = found
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			var w: AABB = xf * mi.mesh.get_aabb()
			if not cur_found:
				cur_box = w
				cur_found = true
			else:
				cur_box = cur_box.merge(w)
	var node_xf: Transform3D = xf
	if node is Node3D:
		node_xf = xf * (node as Node3D).transform
	for c in node.get_children():
		var res: Array = _measure_aabb_rec(c, node_xf, cur_box, cur_found)
		cur_box = res[0]
		cur_found = res[1]
	return [cur_box, cur_found]


# Collect {mesh, xform, material} for every MeshInstance3D in a
# .glb scene (xform relative to the scene root). Used to build
# MultiMeshes from GLB models (Kenney rocks).
func _glb_mesh_parts(path: String) -> Array:
	var out: Array = []
	var scene: PackedScene = _glb_scene_cache.get(path, null)
	if scene == null:
		if not FileAccess.file_exists(path):
			return out
		scene = load(path) as PackedScene
		if scene == null:
			return out
		_glb_scene_cache[path] = scene
	var inst: Node = scene.instantiate()
	_collect_mesh_parts(inst, Transform3D.IDENTITY, out)
	inst.free()
	return out


func _collect_mesh_parts(node: Node, parent_xf: Transform3D, out: Array) -> void:
	var xf: Transform3D = parent_xf
	if node is Node3D:
		xf = parent_xf * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			out.append({"mesh": mi.mesh, "xform": xf, "material": mi.get_active_material(0)})
	for c in node.get_children():
		_collect_mesh_parts(c, xf, out)


func _build_trees() -> void:
	# INT2 + PERF1b (coordinator decision 2026-12-02): trees via
	# PropInstancing.scatter() — chunked (120 m) MultiMeshes with
	# 2 LOD bands + visibility ranges, NOT one global MultiMesh
	# (R2 §9: never one global MultiMesh — a map-wide node is
	# drawn whole from every camera angle; chunking culls
	# off-screen chunks and LOD1 halves far-field tris). The
	# previous global version (4 draw calls, sway shader) is
	# replaced, not kept alongside — do NOT wire both. Accepted
	# differences (PERF1b §5): the two trunk tones collapse to
	# one TRUNK_COLOR (instance tint multiplies trunk + canopy),
	# and the wind sway shader is gone (PERF1b's shared material
	# is unshaded-static; sway can return as a shader on the
	# merged meshes in a PERF1b follow-up). Same three shapes,
	# same rejection sampling, same kind choice (count % 3),
	# same scale/rotation ranges; the per-kind canopy radius
	# variation is folded into the instance scale (bigger tree
	# overall, trunk included). Trunks stay collision-free on
	# purpose (cover comes from rocks / bushes / crates).
	# Counts follow the quality tier.
	var counts: Dictionary = DesertTerrain.vegetation_counts()
	var target: int = int(counts.get("trees", 150))
	var leaf_tones: Array[Color] = [
		Color(0.25, 0.5, 0.2), Color(0.35, 0.55, 0.22),
		Color(0.3, 0.48, 0.18), Color(0.45, 0.52, 0.22),
	]
	var round_trs: Array = []
	var round_cols: Array = []
	var pine_trs: Array = []
	var pine_cols: Array = []
	var acacia_trs: Array = []
	var acacia_cols: Array = []
	var placed: Array[Vector2] = []
	var count: int = 0
	var tries: int = 0
	while count < target and tries < 3000:
		tries += 1
		var x: float = _rng.randf_range(-240.0, 240.0)
		var z: float = _rng.randf_range(-240.0, 240.0)
		if not _is_clear(x, z, 2.0):
			continue
		if not _far_enough(placed, x, z, 4.5):
			continue
		placed.append(Vector2(x, z))
		var kind: int = count % 3
		var s: float = _rng.randf_range(0.8, 1.6)
		var sy: float = s * _rng.randf_range(0.9, 1.15)
		var y: float = DesertTerrain.height_at(x, z, HOUSE_SPOTS)
		var rot_y: float = _rng.randf_range(0.0, TAU)
		var lean := Vector3(_rng.randf_range(-0.04, 0.04), 0.0, _rng.randf_range(-0.04, 0.04))
		var leaf: Color = leaf_tones[_rng.randi_range(0, leaf_tones.size() - 1)]
		if kind == 0:
			# Round canopy: radius 1.4-2.2 m (mesh r 1.8) — fold
			# the variation into the instance scale.
			var r: float = _rng.randf_range(1.4, 2.2) / 1.8
			var tr := Transform3D(Basis.from_euler(Vector3(lean.x, rot_y, lean.z)).scaled(Vector3(s * r, sy * r, s * r)), Vector3(x, y, z))
			round_trs.append(tr)
			round_cols.append(leaf)
		elif kind == 1:
			var tr := Transform3D(Basis.from_euler(Vector3(lean.x, rot_y, lean.z)).scaled(Vector3(s, sy, s)), Vector3(x, y, z))
			pine_trs.append(tr)
			pine_cols.append(leaf)
		else:
			# Acacia: canopy 1.8-2.4 m (mesh r 2.0) — same fold.
			var ar: float = _rng.randf_range(1.8, 2.4) / 2.0
			var tr := Transform3D(Basis.from_euler(Vector3(lean.x, rot_y, lean.z)).scaled(Vector3(s * ar, sy * ar, s * ar)), Vector3(x, y, z))
			acacia_trs.append(tr)
			acacia_cols.append(leaf)
		count += 1
	var tier: String = SettingsManager.load_settings().quality
	PropInstancing.scatter(self, "tree_round", round_trs, round_cols, tier)
	PropInstancing.scatter(self, "tree_pine", pine_trs, pine_cols, tier)
	PropInstancing.scatter(self, "tree_acacia", acacia_trs, acacia_cols, tier)

func _build_palms() -> void:
	# INT2: 12 Kenney date palms (tree_palm variants, x5 scale ->
	# ~7.5 m tall) — the desert identity tree. Hero instances,
	# not MultiMesh (only 12, each GLB keeps its own materials).
	# River-bank cluster + a few by the town houses. A spot that
	# fails _is_clear is skipped, never forced.
	var models: Array[String] = ["tree_palm", "tree_palmTall", "tree_palmDetailedTall", "tree_palmShort"]
	var spots: Array[Vector2] = [
		Vector2(155, -60), Vector2(156, -20), Vector2(154, 20), Vector2(157, 80),
		Vector2(150, 130), Vector2(-50, -40), Vector2(-50, -60), Vector2(-14, 52),
		Vector2(84, 48), Vector2(112, 34), Vector2(-98, 80), Vector2(66, -132),
	]
	for i in range(spots.size()):
		var p: Vector2 = spots[i]
		if not _is_clear(p.x, p.y, 3.0):
			continue
		var y: float = DesertTerrain.height_at(p.x, p.y, HOUSE_SPOTS)
		var prop: Node3D = _place_glb_prop(self, "nature", models[i % models.size()], Vector3(p.x, y, p.y), _rng.randf_range(0.0, TAU), "", "", null)
		if prop != null:
			prop.name = "Palm_%d" % i

# --- INT2 houses: 12 archetypes (R4 §9) -----------------------
# Every house: real door gap, windows (destructible glass),
# destructible walls (brick hp 150; roof collapses at >=50%
# walls broken via Destruction), furnished interior from Kenney
# Furniture Kit GLBs (measured scales in FURN_SCALE), lamps with
# real OmniLight3D, TV (hp 15), loot points + HOUSE_LOOT_TYPES.
# Majlis props are ORIGINALS built in code (no free pack exists
# for majlis seating / dallah).
# Market hall (H10): neutral secular storage/market building —
# stalls, counters, crates, lamps; loot in the back annex. Positions are LOCAL to the house node
# (origin = house centre, floor top y = 0.15 ground / 3.15
# upper, door on the +z face, no rotations — rotated footprints
# would break the axis-aligned _is_clear checks).

func _build_houses() -> void:
	for i in range(HOUSE_SPOTS.size()):
		var spot: Array = HOUSE_SPOTS[i]
		_build_house(i, spot[0], float(spot[1]), float(spot[2]), spot[3], spot[4])


func _build_house(idx: int, pos: Vector3, width: float, depth: float, wall_color: Color, roof_color: Color) -> void:
	var arch: String = HOUSE_ARCHETYPES[idx]
	var house := Node3D.new()
	house.name = "House_%s" % arch
	house.position = pos
	house.add_to_group("house")
	add_child(house)
	var jitter := _rng.randf_range(-0.04, 0.04)
	var wall_mat := _mat(Color(clampf(wall_color.r + jitter, 0.0, 1.0), clampf(wall_color.g + jitter, 0.0, 1.0), clampf(wall_color.b + jitter, 0.0, 1.0)))
	var roof_mat := _mat(Color(clampf(roof_color.r + jitter, 0.0, 1.0), clampf(roof_color.g + jitter, 0.0, 1.0), clampf(roof_color.b + jitter, 0.0, 1.0)))
	match arch:
		"villa3":
			_arch_villa3(house, width, depth, wall_mat, roof_mat)
		"villa_modern":
			_arch_villa_modern(house, width, depth, wall_mat, roof_mat)
		"majlis":
			_arch_majlis(house, width, depth, wall_mat, roof_mat)
		"farmhouse":
			_arch_farmhouse(house, width, depth, wall_mat, roof_mat)
		"mudbrick":
			_arch_mudbrick(house, width, depth, wall_mat, roof_mat)
		"shop":
			_arch_shop(house, width, depth, wall_mat, roof_mat)
		"kiosk":
			_arch_kiosk(house, width, depth, wall_mat, roof_mat)
		"garage":
			_arch_garage(house, width, depth, wall_mat, roof_mat)
		"stable":
			_arch_stable(house, width, depth, wall_mat, roof_mat)
		"market":
			_arch_market(house, width, depth, wall_mat, roof_mat)
		"ruin":
			_arch_ruin(house, width, depth, wall_mat, roof_mat)
		"construction":
			_arch_construction(house, width, depth, wall_mat, roof_mat)
	# Loot points + types for this house (2 per house).
	var lt: Array = HOUSE_LOOT_TYPES[idx]
	_house_loot(house, pos, width, depth, arch, lt)
	# Occluder for the house volume (takes effect only when the
	# project enables occlusion culling — project.godot flag,
	# INT4/coordinator owns it).
	var occ := OccluderInstance3D.new()
	var occ_shape := BoxOccluder3D.new()
	var occ_h: float = 7.0 if arch in ["villa3", "villa_modern"] else (6.0 if arch == "market" else 4.0)
	occ_shape.size = Vector3(width + 1.0, occ_h, depth + 1.0)
	occ.occluder = occ_shape
	occ.position = Vector3(0, occ_h * 0.5, 0)
	house.add_child(occ)


# Loot positions per archetype (local coords; y = floor + 0.6).
# The market's two points are in the back storage annex. The
# ruin's points are among the rubble. The farmhouse loft point
# is on the upper floor (3.15 + 0.6).
func _house_loot(house: Node, pos: Vector3, w: float, d: float, arch: String, lt: Array) -> void:
	var a := Vector3(w / 4.0, 0.6, d / 4.0)
	var b := Vector3(-w / 4.0, 0.6, d / 4.0)
	match arch:
		"villa3":
			a = Vector3(3.0, 0.6, 2.5)
			b = Vector3(-2.0, 3.75, 1.0)
		"villa_modern":
			a = Vector3(2.0, 0.6, 1.5)
			b = Vector3(-1.5, 3.75, 0.5)
		"farmhouse":
			a = Vector3(2.0, 0.6, 1.0)
			b = Vector3(-2.0, 3.75, -1.0) # upper floor
		"market":
			a = Vector3(5.0, 0.6, -4.5)
			b = Vector3(-5.0, 0.6, -4.5)
		"ruin":
			a = Vector3(1.5, 0.6, 1.0)
			b = Vector3(-2.0, 0.6, -1.5)
		"stable":
			a = Vector3(4.0, 0.6, 1.0)
			b = Vector3(-4.0, 0.6, -1.0)
	loot_points.append(pos + a)
	loot_types.append(String(lt[0]))
	loot_points.append(pos + b)
	loot_types.append(String(lt[1]))


# Wall segment: mesh + matching StaticBody3D, registered as a
# destructible wall (brick hp 150) and counted for roof collapse.
# `kind` "partition" instead registers plaster hp 40 (interior).
func _add_wall_box(house: Node, size: Vector3, pos: Vector3, mat: Material, kind: String = "wall") -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	house.add_child(mesh)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	house.add_child(body)
	var hp: float = Destruction.hp_for_material("brick" if kind == "wall" else "plaster")
	Destruction.register_destructible(mesh, hp, kind, "brick" if kind == "wall" else "plaster", house, body)
	if kind == "wall":
		Destruction.register_wall(mesh, house)
	return mesh


# One house floor: slab, 4 walls (front with a real 1.2 x 2.05 m
# door gap when has_door), framed windows with destructible
# glass, roof. floor_y = floor TOP (0.15 ground, 3.15 upper).
# stair_gap (x0, x1; Vector2.ZERO = solid slab) leaves a
# stairwell opening in the slab along the back wall.
# Returns {"walls": [...], "roof": [...]}; roof registered.
func _house_shell(house: Node, w: float, d: float, wall_h: float, floor_y: float, wall_mat: Material, roof_mat: Material, roof_kind: String, has_door: bool = true, stair_gap: Vector2 = Vector2.ZERO) -> Dictionary:
	var walls: Array = []
	var roofs: Array = []
	var thick: float = 0.3
	var half_w: float = w / 2.0
	var half_d: float = d / 2.0
	# Floor slab.
	if stair_gap == Vector2.ZERO:
		_add_box(house, Vector3(w, 0.15, d), Vector3(0, floor_y - 0.075, 0), _mat(Color(0.6, 0.55, 0.45)), true)
	else:
		# Front part (full width) + two back strips around the gap.
		var gap_d: float = 1.9
		_add_box(house, Vector3(w, 0.15, d - gap_d), Vector3(0, floor_y - 0.075, gap_d / 2.0), _mat(Color(0.6, 0.55, 0.45)), true)
		_add_box(house, Vector3(stair_gap.x - (-half_w), 0.15, gap_d), Vector3((-half_w + stair_gap.x) / 2.0, floor_y - 0.075, -half_d + gap_d / 2.0), _mat(Color(0.6, 0.55, 0.45)), true)
		_add_box(house, Vector3(half_w - stair_gap.y, 0.15, gap_d), Vector3((stair_gap.y + half_w) / 2.0, floor_y - 0.075, -half_d + gap_d / 2.0), _mat(Color(0.6, 0.55, 0.45)), true)
	# Front wall (+z): door gap or solid.
	var door_w: float = 1.2
	var door_h: float = 2.05
	if has_door:
		var seg: float = (w - door_w) / 2.0
		walls.append(_add_wall_box(house, Vector3(seg, wall_h, thick), Vector3(-(door_w / 2.0 + seg / 2.0), floor_y + wall_h / 2.0, half_d), wall_mat))
		walls.append(_add_wall_box(house, Vector3(seg, wall_h, thick), Vector3(door_w / 2.0 + seg / 2.0, floor_y + wall_h / 2.0, half_d), wall_mat))
		walls.append(_add_wall_box(house, Vector3(door_w, wall_h - door_h, thick), Vector3(0, floor_y + door_h + (wall_h - door_h) / 2.0, half_d), wall_mat))
	else:
		walls.append(_add_wall_box(house, Vector3(w, wall_h, thick), Vector3(0, floor_y + wall_h / 2.0, half_d), wall_mat))
	# Back + side walls.
	walls.append(_add_wall_box(house, Vector3(w, wall_h, thick), Vector3(0, floor_y + wall_h / 2.0, -half_d), wall_mat))
	walls.append(_add_wall_box(house, Vector3(thick, wall_h, d), Vector3(-half_w, floor_y + wall_h / 2.0, 0), wall_mat))
	walls.append(_add_wall_box(house, Vector3(thick, wall_h, d), Vector3(half_w, floor_y + wall_h / 2.0, 0), wall_mat))
	if has_door:
		# Door frame (posts + top beam, proud of the wall) + step.
		var wood_mat := _mat(Color(0.4, 0.27, 0.15))
		_add_box(house, Vector3(0.15, 2.3, 0.1), Vector3(-0.68, floor_y + 1.15, half_d + 0.16), wood_mat)
		_add_box(house, Vector3(0.15, 2.3, 0.1), Vector3(0.68, floor_y + 1.15, half_d + 0.16), wood_mat)
		_add_box(house, Vector3(1.5, 0.15, 0.1), Vector3(0, floor_y + 2.28, half_d + 0.16), wood_mat)
		_add_box(house, Vector3(2.0, 0.12, 0.8), Vector3(0, floor_y + 0.06, half_d + 0.55), _mat(Color(0.62, 0.6, 0.55)))
	# Windows: framed, with destructible glass panes.
	var frame_mat := _mat(Color(0.92, 0.88, 0.78))
	var door_off: float = (w - door_w) / 4.0 + door_w / 2.0 if has_door else w / 4.0
	for sx in [-1.0, 1.0]:
		_add_window(house, Vector3(sx * door_off, floor_y + 1.7, half_d + 0.14), 0.0, frame_mat)
		_add_window(house, Vector3(sx * w / 4.0, floor_y + 1.7, -half_d - 0.14), 0.0, frame_mat)
		_add_window(house, Vector3(-half_w - 0.16, floor_y + 1.7, sx * d / 4.0), PI / 2.0, frame_mat)
		_add_window(house, Vector3(half_w + 0.16, floor_y + 1.7, sx * d / 4.0), PI / 2.0, frame_mat)
	# Roof.
	match roof_kind:
		"flat":
			roofs.append(_add_box(house, Vector3(w + 0.6, 0.25, d + 0.6), Vector3(0, floor_y + wall_h + 0.12, 0), roof_mat, false))
			_add_box(house, Vector3(w + 0.6, 0.35, 0.15), Vector3(0, floor_y + wall_h + 0.4, half_d + 0.22), wall_mat)
			_add_box(house, Vector3(w + 0.6, 0.35, 0.15), Vector3(0, floor_y + wall_h + 0.4, -half_d - 0.22), wall_mat)
			_add_box(house, Vector3(0.15, 0.35, d + 0.6), Vector3(-half_w - 0.22, floor_y + wall_h + 0.4, 0), wall_mat)
			_add_box(house, Vector3(0.15, 0.35, d + 0.6), Vector3(half_w + 0.22, floor_y + wall_h + 0.4, 0), wall_mat)
		"pitch":
			var slope: float = _rng.randf_range(0.18, 0.26) * (1.0 if _rng.randf() < 0.5 else -1.0)
			roofs.append(_add_box(house, Vector3(w + 0.6, 0.18, d + 0.8), Vector3(0, floor_y + wall_h + 0.55, 0), roof_mat, false, Vector3(slope, 0, 0)))
			_add_box(house, Vector3(0.6, 1.2, 0.6), Vector3(w / 4.0, floor_y + wall_h + 1.0, -d / 4.0), _mat(Color(0.55, 0.3, 0.22)))
		"none":
			pass
	if not roofs.is_empty():
		Destruction.register_roof(house, roofs)
	return {"walls": walls, "roof": roofs}


# Window: light frame (decor) + glass pane (destructible, hp 5).
func _add_window(house: Node, pos: Vector3, rot_y: float, frame_mat: Material) -> void:
	var frame := MeshInstance3D.new()
	var fbox := BoxMesh.new()
	fbox.size = Vector3(1.3, 1.2, 0.05)
	frame.mesh = fbox
	frame.material_override = frame_mat
	frame.position = pos
	frame.rotation.y = rot_y
	house.add_child(frame)
	var glass := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(1.1, 1.0, 0.06)
	glass.mesh = gbox
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.12, 0.18, 0.28, 0.85)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.2
	glass.material_override = glass_mat
	glass.position = pos + Vector3(0, 0, 0.02).rotated(Vector3.UP, rot_y)
	glass.rotation.y = rot_y
	house.add_child(glass)
	Destruction.register_destructible(glass, Destruction.hp_for_material("glass"), "window", "glass", house, null)


# Interior partition wall, optionally with a 0.9 m door gap.
# along_x = true: wall runs along X at (x, z); else along Z.
func _add_room_divider(house: Node, x: float, z: float, length: float, along_x: bool, floor_y: float, wall_mat: Material, door_gap: bool = false) -> void:
	var wall_h: float = 2.8
	var thick: float = 0.2
	if not door_gap:
		var size := Vector3(length, wall_h, thick) if along_x else Vector3(thick, wall_h, length)
		_add_wall_box(house, size, Vector3(x, floor_y + wall_h / 2.0, z), wall_mat, "partition")
		return
	var gap: float = 0.9
	var seg: float = (length - gap) / 2.0
	for s in [-1.0, 1.0]:
		var off: float = s * (gap / 2.0 + seg / 2.0)
		var size := Vector3(seg, wall_h, thick) if along_x else Vector3(thick, wall_h, seg)
		var p := Vector3(x + off, floor_y + wall_h / 2.0, z) if along_x else Vector3(x, floor_y + wall_h / 2.0, z + off)
		_add_wall_box(house, size, p, wall_mat, "partition")
	var lintel_size := Vector3(gap, wall_h - 2.05, thick) if along_x else Vector3(thick, wall_h - 2.05, gap)
	_add_wall_box(house, lintel_size, Vector3(x, floor_y + 2.05 + (wall_h - 2.05) / 2.0, z), wall_mat, "partition")


# Furniture placement: GLB prop with a procedural box fallback
# (same footprint, same registration) if the file is missing.
func _place_furniture(house: Node, model: String, pos: Vector3, rot_y: float, kind: String, material: String, loot_type: String = "") -> Node3D:
	var prop: Node3D = _place_glb_prop(house, "furniture", model, pos, rot_y, kind, material, house, loot_type)
	if prop != null:
		return prop
	var fallback := _add_box(house, Vector3(0.9, 0.8, 0.9), pos + Vector3(0, 0.4, 0), _mat(Color(0.45, 0.3, 0.18)), true)
	Destruction.register_destructible(fallback, Destruction.hp_for_material(material), kind, material, house, null, loot_type)
	return fallback


# Lamp: Kenney lamp GLB + a real warm OmniLight3D parented UNDER
# the prop root, so breaking the lamp frees its light too.
# `shadow` enables light shadows (hero room, High tier only).
func _add_lamp(house: Node, pos: Vector3, floor_y: float, shadow: bool = false, table: bool = false) -> Node3D:
	var model: String = "lampRoundTable" if table else "lampRoundFloor"
	var root: Node3D = _place_glb_prop(house, "furniture", model, Vector3(pos.x, floor_y, pos.z), _rng.randf_range(0.0, TAU), "lamp", "glass", house)
	if root == null:
		return null
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.82, 0.6)
	light.light_energy = 1.1
	light.omni_range = 3.5 if table else 6.0
	light.omni_attenuation = 1.2
	light.shadow_enabled = shadow
	light.position = Vector3(0, 0.45 if table else 1.15, 0)
	root.add_child(light)
	return root


# TV on a stand: sideTableDrawers + televisionModern, both
# destructible (TV hp 15). Floor y is the room floor top.
func _add_tv(house: Node, pos: Vector3, rot_y: float, floor_y: float) -> void:
	_place_furniture(house, "sideTableDrawers", Vector3(pos.x, floor_y, pos.z), rot_y, "shelf", "wood")
	_place_furniture(house, "televisionModern", Vector3(pos.x, floor_y + 0.77, pos.z), rot_y, "tv", "tv")


# Staircase (Kenney stairs.glb, measured: rises toward +X,
# 4.08 m run, 3.0 m rise at scale 2.24) + a sloped ramp
# collider the player can actually climb (~36°, under the
# CharacterBody 45° floor_max_angle). `from_x` = bottom step x,
# `z` = stair centre line, floor_y = ground floor top (0.15).
# Returns the top-step x (where the stairwell gap must end).
func _add_staircase(house: Node, from_x: float, z: float, floor_y: float) -> float:
	var top_x: float = from_x + 4.08
	var cx: float = (from_x + top_x) / 2.0
	_place_glb_prop(house, "furniture", "stairs", Vector3(cx, floor_y, z), 0.0, "", "", null)
	var ramp := StaticBody3D.new()
	ramp.collision_layer = 1
	ramp.collision_mask = 0
	ramp.position = Vector3(cx, floor_y + 1.5, z)
	ramp.rotation.z = atan2(3.0, 4.08)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.06, 0.15, 1.77)
	col.shape = shape
	ramp.add_child(col)
	house.add_child(ramp)
	return top_x


# --- Majlis set (ORIGINAL, built in code) ----------------------
# Floor cushions in a U around a low table, a rug, and a dallah
# (coffee pot) on the table. No free pack exists for these, so
# they are originals built from primitives, not copies of any
# model. `rot_y` rotates the whole set.
func _majlis_set(house: Node, cx: float, cz: float, floor_y: float, rot_y: float = 0.0) -> void:
	var rug := _add_box(house, Vector3(3.2, 0.05, 2.4), Vector3(cx, floor_y + 0.025, cz), _mat(Color(0.55, 0.2, 0.18)))
	rug.rotation.y = rot_y
	var cushion_cols: Array[Color] = [Color(0.6, 0.25, 0.2), Color(0.2, 0.4, 0.35), Color(0.75, 0.6, 0.35)]
	var spots: Array = [
		[Vector3(-1.2, 0, -0.8), 0.0], [Vector3(0, 0, -0.8), 0.0], [Vector3(1.2, 0, -0.8), 0.0],
		[Vector3(-1.2, 0, 0.8), 0.0], [Vector3(1.2, 0, 0.8), 0.0],
		[Vector3(-1.35, 0, 0), PI / 2.0],
	]
	for i in range(spots.size()):
		var s: Array = spots[i]
		var off: Vector3 = (s[0] as Vector3).rotated(Vector3.UP, rot_y)
		var c := _add_box(house, Vector3(1.0, 0.35, 0.55), Vector3(cx + off.x, floor_y + 0.22, cz + off.z), _mat(cushion_cols[i % cushion_cols.size()]), true)
		c.rotation.y = rot_y + float(s[1])
		Destruction.register_destructible(c, Destruction.hp_for_material("fabric"), "furniture", "fabric", house, null)
	# Low table (top + base) + dallah on top.
	var top := _add_box(house, Vector3(1.2, 0.08, 0.7), Vector3(cx, floor_y + 0.35, cz), _mat(Color(0.35, 0.22, 0.12)), true)
	top.rotation.y = rot_y
	Destruction.register_destructible(top, Destruction.hp_for_material("wood"), "table", "wood", house, null)
	_add_box(house, Vector3(0.8, 0.3, 0.5), Vector3(cx, floor_y + 0.15, cz), _mat(Color(0.3, 0.19, 0.1)), true)
	var dallah := MeshInstance3D.new()
	var dcyl := CylinderMesh.new()
	dcyl.top_radius = 0.035
	dcyl.bottom_radius = 0.07
	dcyl.height = 0.22
	dallah.mesh = dcyl
	dallah.material_override = _mat(Color(0.55, 0.45, 0.2), 0.35)
	dallah.position = Vector3(cx, floor_y + 0.5, cz)
	house.add_child(dallah)
	Destruction.register_destructible(dallah, Destruction.hp_for_material("metal"), "prop", "metal", house, null)
	var spout := _add_box(house, Vector3(0.2, 0.03, 0.03), Vector3(cx + 0.1, floor_y + 0.56, cz), _mat(Color(0.55, 0.45, 0.2)))
	spout.rotation.z = 0.5


# Fence run (Kenney nature-kit fence GLBs) along a straight line
# on the ground — yard / paddock enclosures. One segment every
# 2 m (fence_simple is 1 m at scale 1, x2 by NATURE_SCALE).
func _fence_run(parent: Node, from: Vector3, to: Vector3, floor_y: float) -> void:
	var length: float = from.distance_to(to)
	var count: int = maxi(1, int(length / 2.0))
	var dir: Vector3 = (to - from).normalized()
	var angle: float = atan2(dir.x, dir.z)
	for i in range(count + 1):
		var p: Vector3 = from.lerp(to, float(i) / float(count))
		_place_glb_prop(parent, "nature", "fence_simple", Vector3(p.x, floor_y, p.z), angle, "", "", null)


# H1 family villa, 3 floors (ground + upper + roof with water
# tank): majlis + living room, kitchen, bathroom, 2 bedrooms,
# study corner. Stairwell along the back wall.
func _arch_villa3(house: Node, w: float, d: float, wall_mat: Material, roof_mat: Material) -> void:
	_house_shell(house, w, d, 3.0, 0.15, wall_mat, roof_mat, "none", true, Vector2(-2.0, 2.08))
	_add_staircase(house, -2.0, -4.05, 0.15)
	# Ground: living front, kitchen + bath back.
	_add_room_divider(house, 0, -1.0, 11.4, true, 0.15, wall_mat, true)
	_add_room_divider(house, -3.0, -3.0, 4.0, false, 0.15, wall_mat, true)
	# Living: sofa + TV + coffee table + rug + floor lamp.
	_place_furniture(house, "loungeSofa", Vector3(-3.5, 0.15, 2.5), 0.0, "sofa", "fabric")
	_place_furniture(house, "tableCoffee", Vector3(-3.5, 0.15, 3.6), 0.0, "table", "wood")
	_place_furniture(house, "rugRectangle", Vector3(-3.5, 0.15, 3.0), 0.0, "furniture", "fabric")
	_add_tv(house, Vector3(-3.5, 0.15, 4.4), PI, 0.15)
	_add_lamp(house, Vector3(-5.0, 0.15, 3.8), 0.15, true)
	_place_furniture(house, "bookcaseOpen", Vector3(-5.5, 0.15, 0.5), PI / 2.0, "shelf", "wood")
	# Stack of books on the floor beside the bookcase (small
	# items sit on the floor, never floating on a guessed
	# shelf height, never clipping the furniture under them).
	_place_furniture(house, "books", Vector3(-4.6, 0.15, 0.5), PI / 2.0, "prop", "wood")
	# Majlis corner (front-right) + dining table.
	_majlis_set(house, 3.2, 2.6, 0.15, 0.0)
	_place_furniture(house, "table", Vector3(3.0, 0.15, -0.2), 0.0, "table", "wood")
	for chair_off in [Vector3(-0.8, 0, 0), Vector3(0.8, 0, 0), Vector3(0, 0, -0.8), Vector3(0, 0, 0.8)]:
		_place_furniture(house, "chair", Vector3(3.0, 0.15, -0.2) + chair_off, _rng.randf_range(0.0, TAU), "chair", "wood")
	# Kitchen (back-right): counters, stove, sink, fridge.
	_place_furniture(house, "kitchenCabinet", Vector3(1.5, 0.15, -4.4), 0.0, "shelf", "wood")
	_place_furniture(house, "kitchenSink", Vector3(2.8, 0.15, -4.4), 0.0, "shelf", "metal")
	_place_furniture(house, "kitchenStove", Vector3(4.0, 0.15, -4.4), 0.0, "shelf", "metal")
	_place_furniture(house, "kitchenFridge", Vector3(5.2, 0.15, -4.2), 0.0, "shelf", "metal")
	_place_furniture(house, "kitchenCoffeeMachine", Vector3(1.5, 0.15, -3.5), 0.0, "prop", "metal")
	# Bathroom (back-left, behind the second divider).
	_place_furniture(house, "toilet", Vector3(-4.6, 0.15, -4.3), PI / 2.0, "furniture", "glass")
	_place_furniture(house, "bathroomSink", Vector3(-3.6, 0.15, -4.5), 0.0, "furniture", "glass")
	_place_furniture(house, "bathtub", Vector3(-4.8, 0.15, -2.2), 0.0, "furniture", "glass")
	# Upper floor: 2 bedrooms + study.
	_house_shell(house, w, d, 2.8, 3.15, wall_mat, roof_mat, "flat", false, Vector2(-2.0, 2.08))
	_add_room_divider(house, 0, 0.5, 11.4, true, 3.15, wall_mat, true)
	_place_furniture(house, "bedDouble", Vector3(-3.5, 3.15, 2.8), 0.0, "bed", "fabric")
	_place_furniture(house, "sideTableDrawers", Vector3(-5.0, 3.15, 2.8), 0.0, "shelf", "wood")
	_add_lamp(house, Vector3(-5.0, 3.15, 2.8), 3.15, false, true)
	_place_furniture(house, "rugRound", Vector3(-3.5, 3.15, 1.2), 0.0, "furniture", "fabric")
	_place_furniture(house, "bedSingle", Vector3(3.5, 3.15, -3.0), PI, "bed", "fabric")
	_place_furniture(house, "bedSingle", Vector3(3.5, 3.15, -1.2), PI, "bed", "fabric")
	_place_furniture(house, "desk", Vector3(-3.5, 3.15, -3.5), 0.0, "table", "wood")
	_place_furniture(house, "chairDesk", Vector3(-3.5, 3.15, -2.6), PI, "chair", "wood")
	_place_furniture(house, "laptop", Vector3(-2.6, 3.15, -3.5), 0.0, "prop", "metal")
	_place_furniture(house, "bookcaseClosed", Vector3(5.2, 3.15, -3.5), -PI / 2.0, "shelf", "wood")
	_add_lamp(house, Vector3(5.0, 3.15, 2.5), 3.15)
	# Roof: water tank + AC unit (visual, no access).
	var tank := MeshInstance3D.new()
	var tcyl := CylinderMesh.new()
	tcyl.top_radius = 0.8
	tcyl.bottom_radius = 0.8
	tcyl.height = 1.5
	tank.mesh = tcyl
	tank.material_override = _mat(Color(0.75, 0.72, 0.65))
	tank.position = Vector3(-4.0, 6.95, -3.0)
	house.add_child(tank)
	_add_box(house, Vector3(1.2, 0.7, 0.9), Vector3(3.0, 6.55, 2.0), _mat(Color(0.6, 0.6, 0.58)))


# H2 modern villa, 2 floors: open-plan ground, bedroom + study up.
func _arch_villa_modern(house: Node, w: float, d: float, wall_mat: Material, roof_mat: Material) -> void:
	_house_shell(house, w, d, 3.0, 0.15, wall_mat, roof_mat, "none", true, Vector2(-1.5, 2.58))
	_add_staircase(house, -1.5, -3.05, 0.15)
	_place_furniture(house, "loungeSofaCorner", Vector3(-2.5, 0.15, 2.0), PI / 2.0, "sofa", "fabric")
	_place_furniture(house, "tableCoffeeGlass", Vector3(-2.5, 0.15, 3.2), 0.0, "table", "glass")
	_add_tv(house, Vector3(-2.5, 0.15, 3.6), PI, 0.15)
	_place_furniture(house, "rugSquare", Vector3(-2.5, 0.15, 2.6), 0.0, "furniture", "fabric")
	_add_lamp(house, Vector3(-4.2, 0.15, 0.5), 0.15, true)
	_place_furniture(house, "tableRound", Vector3(2.5, 0.15, 1.5), 0.0, "table", "wood")
	for chair_off in [Vector3(-0.9, 0, 0), Vector3(0.9, 0, 0), Vector3(0, 0, -0.9), Vector3(0, 0, 0.9)]:
		_place_furniture(house, "chairRounded", Vector3(2.5, 0.15, 1.5) + chair_off, _rng.randf_range(0.0, TAU), "chair", "wood")
	_place_furniture(house, "kitchenBar", Vector3(2.5, 0.15, -2.5), 0.0, "shelf", "wood")
	_place_furniture(house, "kitchenFridge", Vector3(4.2, 0.15, -3.2), 0.0, "shelf", "metal")
	_place_furniture(house, "kitchenStove", Vector3(1.0, 0.15, -3.4), 0.0, "shelf", "metal")
	_place_furniture(house, "stoolBar", Vector3(1.8, 0.15, -1.6), PI, "chair", "wood")
	_place_furniture(house, "stoolBar", Vector3(3.2, 0.15, -1.6), PI, "chair", "wood")
	_place_furniture(house, "pottedPlant", Vector3(-4.3, 0.15, 3.4), 0.0, "prop", "fabric")
	_house_shell(house, w, d, 2.8, 3.15, wall_mat, roof_mat, "flat", false, Vector2(-1.5, 2.58))
	_place_furniture(house, "bedDouble", Vector3(-2.0, 3.15, 1.5), 0.0, "bed", "fabric")
	_place_furniture(house, "sideTable", Vector3(-3.8, 3.15, 1.5), 0.0, "shelf", "wood")
	_add_lamp(house, Vector3(-3.8, 3.15, 1.5), 3.15, false, true)
	_place_furniture(house, "rugRectangle", Vector3(-2.0, 3.15, 0.0), 0.0, "furniture", "fabric")
	_place_furniture(house, "desk", Vector3(2.5, 3.15, -2.5), 0.0, "table", "wood")
	_place_furniture(house, "chairDesk", Vector3(2.5, 3.15, -1.6), PI, "chair", "wood")
	_place_furniture(house, "computerScreen", Vector3(3.4, 3.15, -2.5), 0.0, "prop", "metal")
	_place_furniture(house, "bookcaseOpen", Vector3(4.2, 3.15, 1.5), -PI / 2.0, "shelf", "wood")


# H3 majlis house: the social house — two majlis sets, low
# tables, rugs, lamps, a vintage TV, kitchen corner, plants.
func _arch_majlis(house: Node, w: float, d: float, wall_mat: Material, roof_mat: Material) -> void:
	_house_shell(house, w, d, 3.0, 0.15, wall_mat, roof_mat, "flat", true)
	_majlis_set(house, -1.0, 1.5, 0.15, 0.0)
	_majlis_set(house, 2.2, -2.2, 0.15, PI / 2.0)
	_place_furniture(house, "rugRound", Vector3(-1.0, 0.15, -2.0), 0.0, "furniture", "fabric")
	_add_lamp(house, Vector3(-3.2, 0.15, 3.2), 0.15, true)
	_add_lamp(house, Vector3(3.2, 0.15, 3.2), 0.15)
	_place_furniture(house, "sideTable", Vector3(0.5, 0.15, 3.4), 0.0, "shelf", "wood")
	_place_furniture(house, "radio", Vector3(1.3, 0.15, 3.4), 0.0, "prop", "metal")
	# Vintage TV on its stand (same +0.77 offset as _add_tv).
	_place_furniture(house, "televisionVintage", Vector3(-3.2, 0.77, -0.5), PI / 2.0, "tv", "tv")
	_place_furniture(house, "sideTableDrawers", Vector3(-3.2, 0.15, -0.5), PI / 2.0, "shelf", "wood")
	_place_furniture(house, "kitchenCabinet", Vector3(3.4, 0.15, -3.4), PI, "shelf", "wood")
	_place_furniture(house, "kitchenFridge", Vector3(1.8, 0.15, -3.4), 0.0, "shelf", "metal")
	_place_furniture(house, "pottedPlant", Vector3(-3.4, 0.15, -3.4), 0.0, "prop", "fabric")
	_place_furniture(house, "plantSmall1", Vector3(3.4, 0.15, 0.5), 0.0, "prop", "fabric")


# H4 farmhouse: living + kitchen ground, upper loft floor with
# bed and crates (reachable by the staircase).
func _arch_farmhouse(house: Node, w: float, d: float, wall_mat: Material, roof_mat: Material) -> void:
	_house_shell(house, w, d, 3.0, 0.15, wall_mat, roof_mat, "none", true, Vector2(-1.5, 2.58))
	_add_staircase(house, -1.5, -2.55, 0.15)
	_place_furniture(house, "loungeSofa", Vector3(-2.5, 0.15, 1.5), 0.0, "sofa", "fabric")
	_place_furniture(house, "tableCoffee", Vector3(-2.5, 0.15, 2.6), 0.0, "table", "wood")
	_add_tv(house, Vector3(-2.5, 0.15, 3.0), PI, 0.15)
	_place_furniture(house, "rugRectangle", Vector3(-2.5, 0.15, 2.0), 0.0, "furniture", "fabric")
	_add_lamp(house, Vector3(-4.0, 0.15, 2.8), 0.15)
	_place_furniture(house, "table", Vector3(2.5, 0.15, 0.5), 0.0, "table", "wood")
	for chair_off in [Vector3(-0.8, 0, 0), Vector3(0.8, 0, 0)]:
		_place_furniture(house, "chair", Vector3(2.5, 0.15, 0.5) + chair_off, _rng.randf_range(0.0, TAU), "chair", "wood")
	_place_furniture(house, "kitchenCabinet", Vector3(2.0, 0.15, -2.9), 0.0, "shelf", "wood")
	_place_furniture(house, "kitchenStove", Vector3(3.2, 0.15, -2.9), 0.0, "shelf", "metal")
	_place_furniture(house, "kitchenFridge", Vector3(4.0, 0.15, -2.9), 0.0, "shelf", "metal")
	_place_furniture(house, "bedSingle", Vector3(-3.5, 0.15, -2.5), 0.0, "bed", "fabric")
	_house_shell(house, w, d, 2.8, 3.15, wall_mat, roof_mat, "pitch", false, Vector2(-1.5, 2.58))
	_place_furniture(house, "bedDouble", Vector3(2.0, 3.15, 0.5), 0.0, "bed", "fabric")
	_place_furniture(house, "cardboardBoxClosed", Vector3(-3.0, 3.15, -2.0), 0.4, "prop", "wood")
	_place_furniture(house, "cardboardBoxOpen", Vector3(-2.0, 3.15, -2.2), -0.3, "prop", "wood")
	_add_lamp(house, Vector3(3.5, 3.15, -2.5), 3.15)
	_place_furniture(house, "rugSquare", Vector3(2.0, 3.15, -1.0), 0.0, "furniture", "fabric")


# H5 mud-brick house: low seating, rugs, kitchen corner, bed.
func _arch_mudbrick(house: Node, w: float, d: float, wall_mat: Material, roof_mat: Material) -> void:
	_house_shell(house, w, d, 2.8, 0.15, wall_mat, roof_mat, "flat", true)
	_majlis_set(house, -0.8, 1.0, 0.15, 0.0)
	_place_furniture(house, "rugRound", Vector3(-0.8, 0.15, -1.5), 0.0, "furniture", "fabric")
	_add_lamp(house, Vector3(-2.8, 0.15, 2.2), 0.15)
	_place_furniture(house, "kitchenCabinet", Vector3(2.2, 0.15, -2.4), 0.0, "shelf", "wood")
	_place_furniture(house, "kitchenStove", Vector3(2.9, 0.15, -2.4), 0.0, "shelf", "metal")
	_place_furniture(house, "bedSingle", Vector3(2.2, 0.15, 1.5), PI / 2.0, "bed", "fabric")
	_place_furniture(house, "sideTable", Vector3(2.9, 0.15, 0.6), 0.0, "shelf", "wood")
	_add_lamp(house, Vector3(2.9, 0.15, 0.6), 0.15, false, true)
	_place_furniture(house, "bookcaseOpen", Vector3(-2.8, 0.15, -1.5), PI / 2.0, "shelf", "wood")
	_place_furniture(house, "pottedPlant", Vector3(2.9, 0.15, 2.2), 0.0, "prop", "fabric")


# H6 shop: counter, shelves with goods, crates, desk.
func _arch_shop(house: Node, w: float, d: float, wall_mat: Material, roof_mat: Material) -> void:
	_house_shell(house, w, d, 3.0, 0.15, wall_mat, roof_mat, "flat", true)
	_place_furniture(house, "kitchenBar", Vector3(0, 0.15, 0.5), 0.0, "shelf", "wood")
	_place_furniture(house, "bookcaseOpen", Vector3(-2.2, 0.15, -1.8), 0.0, "shelf", "wood")
	_place_furniture(house, "bookcaseOpen", Vector3(0, 0.15, -1.8), 0.0, "shelf", "wood")
	_place_furniture(house, "bookcaseClosed", Vector3(2.2, 0.15, -1.8), 0.0, "shelf", "wood")
	_place_furniture(house, "cardboardBoxClosed", Vector3(-2.2, 0.15, -0.8), 0.3, "prop", "wood")
	_place_furniture(house, "cardboardBoxOpen", Vector3(2.2, 0.15, -0.8), -0.4, "prop", "wood")
	_place_furniture(house, "desk", Vector3(2.2, 0.15, 1.5), PI, "table", "wood")
	_place_furniture(house, "chair", Vector3(2.2, 0.15, 0.7), 0.0, "chair", "wood")
	_place_furniture(house, "radio", Vector3(1.4, 0.15, 1.5), 0.0, "prop", "metal")
	_place_furniture(house, "rugRectangle", Vector3(0, 0.15, 1.6), 0.0, "furniture", "fabric")
	_add_lamp(house, Vector3(-2.2, 0.15, 1.8), 0.15)
	_place_furniture(house, "trashcan", Vector3(2.6, 0.15, -1.8), 0.0, "prop", "metal")


# H7 gas kiosk: counter, fridge, shelves, stools, front canopy.
func _arch_kiosk(house: Node, w: float, d: float, wall_mat: Material, roof_mat: Material) -> void:
	_house_shell(house, w, d, 2.8, 0.15, wall_mat, roof_mat, "flat", true)
	_place_furniture(house, "kitchenBar", Vector3(0, 0.15, 1.0), 0.0, "shelf", "wood")
	_place_furniture(house, "kitchenFridge", Vector3(-1.8, 0.15, -1.5), 0.0, "shelf", "metal")
	_place_furniture(house, "bookcaseOpen", Vector3(1.8, 0.15, -1.5), 0.0, "shelf", "wood")
	_place_furniture(house, "cardboardBoxClosed", Vector3(0.8, 0.15, -1.5), 0.2, "prop", "wood")
	_place_furniture(house, "stoolBar", Vector3(-0.8, 0.15, 1.8), PI, "chair", "wood")
	_place_furniture(house, "stoolBar", Vector3(0.8, 0.15, 1.8), PI, "chair", "wood")
	_place_furniture(house, "radio", Vector3(-1.8, 0.15, -0.6), 0.0, "prop", "metal")
	_add_lamp(house, Vector3(1.8, 0.15, 1.5), 0.15, false, true)
	# Front canopy: 4 posts + flat slab over the forecourt.
	var post_mat := _mat(Color(0.5, 0.5, 0.48))
	for px in [-2.2, 2.2]:
		for pz in [3.6, 5.6]:
			_add_box(house, Vector3(0.18, 3.0, 0.18), Vector3(px, 1.5, pz), post_mat)
	_add_box(house, Vector3(5.2, 0.18, 3.0), Vector3(0, 3.1, 4.6), roof_mat)
	_place_furniture(house, "bench", Vector3(-1.5, 0.15, 4.6), 0.0, "furniture", "wood")
	_place_furniture(house, "trashcan", Vector3(2.2, 0.15, 4.6), 0.0, "prop", "metal")


# H8 garage / workshop: workbench, shelves, crates, boxes.
# Entry is the 1.2 m person door; the big roller door panel on
# the front is visual (closed).
func _arch_garage(house: Node, w: float, d: float, wall_mat: Material, roof_mat: Material) -> void:
	_house_shell(house, w, d, 3.2, 0.15, wall_mat, roof_mat, "flat", true)
	_place_furniture(house, "desk", Vector3(-2.5, 0.15, -2.2), 0.0, "table", "wood")
	_place_furniture(house, "computerScreen", Vector3(-1.6, 0.15, -1.4), 0.0, "prop", "metal")
	_place_furniture(house, "chairDesk", Vector3(-2.5, 0.15, -1.3), PI, "chair", "wood")
	_place_furniture(house, "bookcaseOpen", Vector3(0, 0.15, -2.4), 0.0, "shelf", "wood")
	_place_furniture(house, "bookcaseClosed", Vector3(2.5, 0.15, -2.4), 0.0, "shelf", "wood")
	_place_furniture(house, "cardboardBoxClosed", Vector3(-3.2, 0.15, 0.5), 0.5, "prop", "wood")
	_place_furniture(house, "cardboardBoxClosed", Vector3(-3.2, 0.15, 1.4), -0.2, "prop", "wood")
	_place_furniture(house, "cardboardBoxOpen", Vector3(3.2, 0.15, 0.5), 0.9, "prop", "wood")
	_place_furniture(house, "bench", Vector3(0, 0.15, 1.5), 0.0, "furniture", "wood")
	_add_lamp(house, Vector3(0, 0.15, -0.5), 0.15, true)
	_place_furniture(house, "trashcan", Vector3(3.4, 0.15, -2.4), 0.0, "prop", "metal")
	# Roller door panel (closed, visual) on the front face.
	_add_box(house, Vector3(3.0, 2.5, 0.12), Vector3(1.8, 1.4, d / 2.0 + 0.16), _mat(Color(0.45, 0.47, 0.5), 0.6))


# H9 stable: 4 stalls, tack room, feed store, paddock fence.
func _arch_stable(house: Node, w: float, d: float, wall_mat: Material, roof_mat: Material) -> void:
	_house_shell(house, w, d, 3.0, 0.15, wall_mat, roof_mat, "pitch", true)
	# Stalls along the back wall: 3 dividers make 4 stalls.
	for sx in [-3.0, 0.0, 3.0]:
		_add_room_divider(house, sx, -1.5, 3.0, false, 0.15, wall_mat, false)
	# Straw bedding in each stall (flat straw-coloured boxes).
	for bx in [-4.5, -1.5, 1.5, 4.5]:
		_add_box(house, Vector3(2.4, 0.12, 2.4), Vector3(bx, 0.21, -1.6), _mat(Color(0.75, 0.65, 0.4)))
	# Tack room (front-left divider) + feed store (front-right).
	_add_room_divider(house, -3.0, 1.5, 3.0, false, 0.15, wall_mat, true)
	_place_furniture(house, "bench", Vector3(-4.5, 0.15, 1.5), 0.0, "furniture", "wood")
	_place_furniture(house, "cardboardBoxClosed", Vector3(-4.5, 0.15, 2.4), 0.2, "prop", "wood")
	_place_furniture(house, "cardboardBoxOpen", Vector3(4.5, 0.15, 1.5), -0.3, "prop", "wood")
	_place_furniture(house, "cardboardBoxClosed", Vector3(4.5, 0.15, 2.4), 0.6, "prop", "wood")
	_place_furniture(house, "trashcan", Vector3(3.5, 0.15, 1.5), 0.0, "prop", "metal")
	_add_lamp(house, Vector3(0, 0.15, 0.5), 0.15)
	# Paddock fence outside the front.
	_fence_run(house, Vector3(-5.0, 0.15, 5.0), Vector3(5.0, 0.15, 5.0), 0.15)
	_fence_run(house, Vector3(-5.0, 0.15, 5.0), Vector3(-5.0, 0.15, 9.0), 0.15)
	_fence_run(house, Vector3(5.0, 0.15, 5.0), Vector3(5.0, 0.15, 9.0), 0.15)


# H10 market hall (replaces the R4 religious building per user
# order): big open hall with pillars, market stalls, counters,
# crates, rugs, lamps; loot in the back storage annex.
func _arch_market(house: Node, w: float, d: float, wall_mat: Material, roof_mat: Material) -> void:
	_house_shell(house, w, d, 4.0, 0.15, wall_mat, roof_mat, "flat", true)
	# Pillars down the middle.
	for px in [-3.5, 0.0, 3.5]:
		for pz in [-2.0, 2.0]:
			_add_box(house, Vector3(0.5, 4.0, 0.5), Vector3(px, 2.15, pz), wall_mat)
	# Back storage annex behind a divider with a door gap.
	_add_room_divider(house, 0, -3.5, 14.4, true, 0.15, wall_mat, true)
	# Stalls: counters + shelves + crates + rugs.
	for sx in [-5.0, -1.5, 2.0, 5.0]:
		_place_furniture(house, "kitchenBar", Vector3(sx, 0.15, 0.5), 0.0, "shelf", "wood")
		_place_furniture(house, "cardboardBoxClosed", Vector3(sx + 0.8, 0.15, -0.6), _rng.randf_range(0.0, 1.0), "prop", "wood")
		_place_furniture(house, "rugRectangle", Vector3(sx, 0.15, 2.2), 0.0, "furniture", "fabric")
	_place_furniture(house, "bookcaseOpen", Vector3(-6.5, 0.15, -1.0), PI / 2.0, "shelf", "wood")
	_place_furniture(house, "bookcaseClosed", Vector3(6.5, 0.15, -1.0), -PI / 2.0, "shelf", "wood")
	_place_furniture(house, "bench", Vector3(-3.0, 0.15, 4.0), 0.0, "furniture", "wood")
	_place_furniture(house, "bench", Vector3(3.0, 0.15, 4.0), 0.0, "furniture", "wood")
	_add_lamp(house, Vector3(-5.0, 0.15, 3.5), 0.15)
	_add_lamp(house, Vector3(5.0, 0.15, 3.5), 0.15)
	_add_lamp(house, Vector3(0, 0.15, -1.5), 0.15, true)
	# Annex stock: crates + shelves.
	_place_furniture(house, "cardboardBoxClosed", Vector3(-5.5, 0.15, -4.8), 0.4, "prop", "wood")
	_place_furniture(house, "cardboardBoxClosed", Vector3(-4.2, 0.15, -4.8), -0.5, "prop", "wood")
	_place_furniture(house, "cardboardBoxOpen", Vector3(5.5, 0.15, -4.8), 0.1, "prop", "wood")
	_place_furniture(house, "bookcaseClosed", Vector3(0, 0.15, -5.2), 0.0, "shelf", "wood")


# H11 ruin: broken walls at varied heights, no roof, rubble
# inside, a fallen roof slab. Loot among the rubble.
func _arch_ruin(house: Node, w: float, d: float, wall_mat: Material, roof_mat: Material) -> void:
	_add_box(house, Vector3(w, 0.15, d), Vector3(0, 0.075, 0), _mat(Color(0.6, 0.55, 0.45)), true)
	var h: float = 0.15
	_add_wall_box(house, Vector3(w, 1.8, 0.3), Vector3(0, h + 0.9, d / 2.0), wall_mat)
	_add_wall_box(house, Vector3(w / 2.0, 2.4, 0.3), Vector3(w / 4.0, h + 1.2, -d / 2.0), wall_mat)
	_add_wall_box(house, Vector3(0.3, 0.9, d / 2.0), Vector3(-w / 2.0, h + 0.45, -d / 4.0), wall_mat)
	_add_wall_box(house, Vector3(0.3, 1.6, d), Vector3(w / 2.0, h + 0.8, 0), wall_mat)
	# Fallen roof slab, tilted, half-buried.
	var slab := _add_box(house, Vector3(4.0, 0.2, 3.0), Vector3(1.0, 0.5, 0.5), roof_mat, true)
	slab.rotation = Vector3(0.0, 0.4, 0.18)
	# Rubble: broken blocks + a toppled shelf + crates.
	for i in range(6):
		var rub := _add_box(house, Vector3(_rng.randf_range(0.4, 0.9), _rng.randf_range(0.2, 0.5), _rng.randf_range(0.4, 0.8)), Vector3(_rng.randf_range(-3.0, 3.0), 0.3, _rng.randf_range(-3.0, 3.0)), wall_mat, true)
		rub.rotation.y = _rng.randf_range(0.0, TAU)
	_place_furniture(house, "bookcaseOpen", Vector3(-2.5, 0.15, -2.0), 0.7, "shelf", "wood")
	_place_furniture(house, "cardboardBoxOpen", Vector3(2.5, 0.15, -1.5), -0.4, "prop", "wood")
	_place_furniture(house, "chair", Vector3(0.5, 0.15, 2.0), 1.2, "chair", "wood")


# H12 construction site: half-built walls, concrete pillars,
# crates, scaffolding planks, no roof.
func _arch_construction(house: Node, w: float, d: float, wall_mat: Material, roof_mat: Material) -> void:
	_add_box(house, Vector3(w, 0.15, d), Vector3(0, 0.075, 0), _mat(Color(0.6, 0.55, 0.45)), true)
	# Two full-height walls, two half-height.
	_add_wall_box(house, Vector3(w, 3.0, 0.3), Vector3(0, 1.65, -d / 2.0), wall_mat)
	_add_wall_box(house, Vector3(0.3, 3.0, d), Vector3(-w / 2.0, 1.65, 0), wall_mat)
	_add_wall_box(house, Vector3(w / 2.0, 1.4, 0.3), Vector3(-w / 4.0, 0.85, d / 2.0), wall_mat)
	_add_wall_box(house, Vector3(0.3, 1.4, d / 2.0), Vector3(w / 2.0, 0.85, d / 4.0), wall_mat)
	# Concrete pillars at the corners + mid-spans.
	var conc := _mat(Color(0.62, 0.6, 0.56))
	for px in [-w / 2.0 + 0.3, w / 2.0 - 0.3]:
		for pz in [-d / 2.0 + 0.3, d / 2.0 - 0.3]:
			_add_box(house, Vector3(0.4, 3.0, 0.4), Vector3(px, 1.65, pz), conc, true)
	# Scaffolding: poles + planks along the back wall.
	var scaf := _mat(Color(0.55, 0.45, 0.25))
	for px in [-3.0, 0.0, 3.0]:
		_add_box(house, Vector3(0.12, 3.0, 0.12), Vector3(px, 1.65, -d / 2.0 + 0.6), scaf)
	_add_box(house, Vector3(7.0, 0.08, 0.6), Vector3(0, 2.2, -d / 2.0 + 0.6), scaf)
	_add_box(house, Vector3(7.0, 0.08, 0.6), Vector3(0, 1.2, -d / 2.0 + 0.6), scaf)
	_place_furniture(house, "cardboardBoxClosed", Vector3(-2.5, 0.15, 1.5), 0.3, "prop", "wood")
	_place_furniture(house, "cardboardBoxClosed", Vector3(-1.2, 0.15, 1.8), -0.6, "prop", "wood")
	_place_furniture(house, "cardboardBoxOpen", Vector3(2.5, 0.15, 1.0), 0.8, "prop", "wood")
	_place_furniture(house, "bench", Vector3(0, 0.15, 2.0), 0.0, "furniture", "wood")
	_add_lamp(house, Vector3(0, 0.15, -1.0), 0.15)


func _build_ground_detail() -> void:
	# INT2: grass tufts via PropInstancing.scatter() (chunked +
	# LOD bands; see _build_trees) + the swamp (flat, unchanged).
	# The old flat patch discs are DELETED: on a displaced
	# heightfield a flat disc clips through dune slopes;
	# large-scale ground variety now comes from the terrain
	# vertex colours + sand shader.
	var counts: Dictionary = DesertTerrain.vegetation_counts()
	var target: int = int(counts.get("grass", 240))
	var tones: Array[Color] = [
		Color(0.3, 0.55, 0.25), Color(0.38, 0.58, 0.26), Color(0.5, 0.55, 0.28),
	]
	# INT2 + PERF1b: grass tufts via PropInstancing.scatter()
	# (chunked + LOD bands; see _build_trees for the decision).
	# Same rejection sampling, same tones, same lean — the
	# merged mesh bakes the 0.35 cone offset, so the instance
	# origin sits on the ground instead of y + 0.35 * s.
	var xf: Array = []
	var col: Array = []
	var placed: int = 0
	var tries: int = 0
	while placed < target and tries < 2000:
		tries += 1
		var x: float = _rng.randf_range(-240.0, 240.0)
		var z: float = _rng.randf_range(-240.0, 240.0)
		if not _is_clear(x, z, 0.5):
			continue
		var s: float = _rng.randf_range(0.5, 1.4)
		var y: float = DesertTerrain.height_at(x, z, HOUSE_SPOTS)
		var lean := Basis.from_euler(Vector3(_rng.randf_range(-0.12, 0.12), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.12, 0.12)))
		xf.append(Transform3D(lean.scaled(Vector3(s, s, s)), Vector3(x, y, z)))
		col.append(tones[_rng.randi_range(0, tones.size() - 1)])
		placed += 1
	var tier: String = SettingsManager.load_settings().quality
	PropInstancing.scatter(self, "grass", xf, col, tier)
	# Kenney rock scatter: 3 variants x 15 instances as
	# MultiMeshes (meshes extracted from the .glb files, their
	# own materials kept). Visual only — cover rocks with
	# colliders live in _build_cover.
	for variant in ["rock_largeA", "rock_tallA", "rock_smallA"]:
		var parts: Array = _glb_mesh_parts("res://assets/models/nature/%s.glb" % variant)
		if parts.is_empty():
			continue
		var rock_mesh := _merge_primitives(parts)
		var mat: Material = parts[0].get("material", null)
		if mat != null:
			rock_mesh.surface_set_material(0, mat)
		var rxf: Array = []
		var rcol := PackedColorArray()
		var rplaced: int = 0
		var rtries: int = 0
		while rplaced < 15 and rtries < 400:
			rtries += 1
			var rx: float = _rng.randf_range(-230.0, 230.0)
			var rz: float = _rng.randf_range(-230.0, 230.0)
			if not _is_clear(rx, rz, 1.0):
				continue
			var ry: float = DesertTerrain.height_at(rx, rz, HOUSE_SPOTS)
			var rs: float = float(NATURE_SCALE.get(variant, 3.0)) * _rng.randf_range(0.7, 1.3)
			var rbasis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(rs, rs, rs))
			rxf.append(Transform3D(rbasis, Vector3(rx, ry, rz)))
			rcol.append(Color(1, 1, 1))
			rplaced += 1
		_make_multimesh(rock_mesh, null, rxf, rcol).name = "Rocks_%s" % variant
	# Swamp: murky water plane; walking here is slow
	# (player.gd checks this rectangle — unchanged).
	var swamp_mat := StandardMaterial3D.new()
	swamp_mat.albedo_color = Color(0.25, 0.35, 0.2, 0.85)
	swamp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_box(self, Vector3(50, 0.08, 40), Vector3(-150, 0.05, 120), swamp_mat)
	# Swamp detail: mud patches, reeds and three dead trees.
	var mud_mat := _mat(Color(0.2, 0.18, 0.12))
	for spot in [Vector3(-160, 0.06, 110), Vector3(-140, 0.06, 130), Vector3(-150, 0.06, 105), Vector3(-135, 0.06, 115), Vector3(-165, 0.06, 130)]:
		var mud := MeshInstance3D.new()
		var mud_cyl := CylinderMesh.new()
		mud_cyl.top_radius = _rng.randf_range(3.0, 6.0)
		mud_cyl.bottom_radius = mud_cyl.top_radius
		mud_cyl.height = 0.04
		mud.mesh = mud_cyl
		mud.material_override = mud_mat
		mud.position = spot
		add_child(mud)
	# Swamp reeds via PropInstancing.scatter() ("reed" kind):
	# same 24 reeds, same area, heights 0.7-1.3 m. Accepted
	# difference (PERF1b §5): bases sit on the ground instead
	# of sunk up to 0.15 m as the old centred cones were.
	var reed_trs: Array = []
	var reed_cols: Array = []
	for i in range(24):
		var h: float = _rng.randf_range(0.7, 1.3)
		var rx: float = _rng.randf_range(-172.0, -128.0)
		var rz: float = _rng.randf_range(103.0, 137.0)
		var ry: float = DesertTerrain.height_at(rx, rz, HOUSE_SPOTS)
		reed_trs.append(Transform3D(Basis().scaled(Vector3(1, h, 1)), Vector3(rx, ry, rz)))
		reed_cols.append(Color(0.2, 0.4, 0.18))
	PropInstancing.scatter(self, "reed", reed_trs, reed_cols, tier)
	var dead_mat := _mat(Color(0.25, 0.2, 0.15))
	for spot in [Vector3(-160, 0, 125), Vector3(-138, 0, 108), Vector3(-152, 0, 135)]:
		var dead := Node3D.new()
		dead.position = spot
		var trunk := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.08
		cyl.bottom_radius = 0.16
		cyl.height = 2.6
		trunk.mesh = cyl
		trunk.material_override = dead_mat
		trunk.position = Vector3(0, 1.3, 0)
		trunk.rotation.z = _rng.randf_range(-0.12, 0.12)
		dead.add_child(trunk)
		for branch_rot in [0.6, -0.6]:
			var branch := MeshInstance3D.new()
			var b_cyl := CylinderMesh.new()
			b_cyl.top_radius = 0.03
			b_cyl.bottom_radius = 0.06
			b_cyl.height = 1.2
			branch.mesh = b_cyl
			branch.material_override = dead_mat
			branch.position = Vector3(0, 2.2, 0)
			branch.rotation.z = branch_rot
			dead.add_child(branch)
		add_child(dead)


# Displace a sphere mesh along its normals with ridged noise:
# craggy rock / mountain silhouettes instead of smooth domes.
# Normals stay the undisplaced sphere's (slightly soft shading
# on a craggy mesh — acceptable; true normal recompute is a
# SurfaceTool pass this pass does not need). The collider stays
# a smooth approximating ellipsoid (documented mismatch).
func _displaced_sphere_mesh(radius: float, detail: int, seed: int, amp: float) -> ArrayMesh:
	var base := _sphere_mesh(radius)
	base.radial_segments = detail
	base.rings = maxi(8, detail / 2)
	var arr: Array = base.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 3
	noise.frequency = 0.08
	noise.seed = seed
	for i in range(v.size()):
		var d: float = noise.get_noise_3d(v[i].x, v[i].y, v[i].z)
		v[i] = v[i] * (1.0 + d * amp)
	arr[Mesh.ARRAY_VERTEX] = v
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


func _add_boulder(pos: Vector3, radius: float, mat: Material, collide: bool) -> void:
	# INT2: noise-displaced boulder; sits on the terrain height
	# at its (x, z) instead of y = 0. Large ones get a matching
	# ellipsoid collider and are real cover. NOT converted to
	# PropInstancing's smooth "boulder" kind (coordinator
	# decision 2026-12-02): the displaced silhouette is the
	# design (varied craggy rocks, not smooth domes); the
	# primitive kind would regress it.
	var gy: float = DesertTerrain.height_at(pos.x, pos.z, HOUSE_SPOTS)
	var y_off: float = radius * 0.75 * 0.3
	var b_scale := Vector3(_rng.randf_range(0.85, 1.3), _rng.randf_range(0.6, 0.85), _rng.randf_range(0.85, 1.25))
	var rot_y: float = _rng.randf_range(0.0, TAU)
	var rock := MeshInstance3D.new()
	rock.mesh = _displaced_sphere_mesh(radius, 24, _rng.randi(), 0.22)
	rock.material_override = mat
	rock.scale = b_scale
	rock.rotation.y = rot_y
	rock.position = Vector3(pos.x, gy + y_off, pos.z)
	add_child(rock)
	if collide:
		_add_ellipsoid_collider(Vector3(pos.x, gy, pos.z), radius, b_scale, y_off, rot_y)


func _build_mountains() -> void:
	# INT2: displaced-ridged mountains (not smooth spheres) on
	# the terrain rim rise (base_height already bowls up toward
	# r 190-240, so the meshes sit ON the rim: base y comes from
	# height_at, sunk 2 m). Colliders match the visible mesh.
	var rock_mat := _mat(Color(0.5, 0.45, 0.38))
	var rock_mat2 := _mat(Color(0.45, 0.4, 0.36))
	var cap_mat := _mat(Color(0.38, 0.34, 0.32))
	for spot in MOUNTAIN_SPOTS:
		var gy: float = DesertTerrain.height_at(spot.x, spot.z, HOUSE_SPOTS)
		var mountain := MeshInstance3D.new()
		mountain.mesh = _displaced_sphere_mesh(38.0, 48, 20261202 + int(spot.x), 0.18)
		mountain.material_override = rock_mat
		mountain.scale = Vector3(1, 0.55, 1)
		mountain.position = Vector3(spot.x, gy - 2.0, spot.z)
		add_child(mountain)
		# Matching ellipsoid collider: the exact ellipsoid of the
		# visible mesh (38 m horizontal, 38 * 0.55 vertical), baked
		# into a convex shape — no body scale (Jolt: see
		# _add_ellipsoid_collider). The old code used a 26.6 m
		# sphere with a scaled body, which Jolt flattened to the
		# wrong shape AND was flatter (14.6 m) than the mesh
		# (20.9 m); this one matches the mesh exactly.
		_add_ellipsoid_collider(Vector3(spot.x, gy - 2.0, spot.z), 38.0, Vector3(1.0, 0.55, 1.0), 0.0)
		# Darker cap rock on the summit.
		var cap := MeshInstance3D.new()
		cap.mesh = _displaced_sphere_mesh(11.0, 24, 77 + int(spot.z), 0.2)
		cap.material_override = cap_mat
		cap.scale = Vector3(1, 0.35, 1)
		cap.position = Vector3(spot.x, gy + 10.5, spot.z)
		add_child(cap)
	# Occluders (INT2 perf): one box occluder per mountain.
	# They only take effect when the project enables
	# rendering/occlusion_culling/use_occlusion_culling
	# (project.godot — INT4/coordinator owns that flag).
	for spot in MOUNTAIN_SPOTS:
		var occ := OccluderInstance3D.new()
		var shape := BoxOccluder3D.new()
		shape.size = Vector3(76, 26, 76)
		occ.occluder = shape
		occ.position = Vector3(spot.x, DesertTerrain.height_at(spot.x, spot.z, HOUSE_SPOTS) + 8.0, spot.z)
		add_child(occ)
	# Satellite peaks: smaller flattened summits flanking the
	# mains, each with a matching collider — the silhouette is
	# now a ridge line, not two smooth domes.
	for peak in SATELLITE_PEAKS:
		var pos: Vector3 = peak[0]
		var r: float = float(peak[1])
		var flat: float = float(peak[2])
		var gy2: float = DesertTerrain.height_at(pos.x, pos.z, HOUSE_SPOTS)
		var y_off: float = -1.5
		var p_scale := Vector3(1, flat, 1)
		var sat := MeshInstance3D.new()
		sat.mesh = _displaced_sphere_mesh(r, 32, 900 + int(pos.x), 0.2)
		sat.material_override = rock_mat2
		sat.scale = p_scale
		sat.position = Vector3(pos.x, gy2 + y_off, pos.z)
		add_child(sat)
		_add_ellipsoid_collider(Vector3(pos.x, gy2, pos.z), r, p_scale, y_off)
	# Rock outcrops and scree around both mountain bases.
	var outcrop_mat := _mat(Color(0.52, 0.47, 0.4))
	for spot in MOUNTAIN_SPOTS:
		for i in range(6):
			var angle: float = TAU * float(i) / 6.0 + _rng.randf_range(-0.3, 0.3)
			var dist: float = _rng.randf_range(40.0, 48.0)
			var bpos := Vector3(spot.x + cos(angle) * dist, 0, spot.z + sin(angle) * dist)
			_add_boulder(bpos, _rng.randf_range(2.0, 4.5), outcrop_mat, true)
		for i in range(8):
			var angle2: float = TAU * float(i) / 8.0 + _rng.randf_range(-0.2, 0.2)
			var dist2: float = _rng.randf_range(38.0, 46.0)
			_add_boulder(Vector3(spot.x + cos(angle2) * dist2, 0, spot.z + sin(angle2) * dist2), _rng.randf_range(0.5, 1.0), outcrop_mat, false)




func _build_cover() -> void:
	# Rock formations: clusters of 3–5 boulders of varied size,
	# plus scattered singles — real solid cover with colliders.
	var rock_mats: Array[Material] = [
		_mat(Color(0.55, 0.52, 0.48)), _mat(Color(0.48, 0.44, 0.4)),
		_mat(Color(0.6, 0.55, 0.48)),
	]
	for cluster in ROCK_CLUSTERS:
		var count: int = _rng.randi_range(3, 5)
		for i in range(count):
			var bpos := cluster + Vector3(_rng.randf_range(-4.0, 4.0), 0, _rng.randf_range(-4.0, 4.0))
			if not _is_clear(bpos.x, bpos.z, 1.0):
				continue
			var r: float = _rng.randf_range(0.7, 2.2)
			_add_boulder(bpos, r, rock_mats[_rng.randi_range(0, rock_mats.size() - 1)], r >= 1.0)
	for i in range(12):
		var x: float = _rng.randf_range(-220.0, 220.0)
		var z: float = _rng.randf_range(-220.0, 220.0)
		if not _is_clear(x, z, 1.0):
			continue
		var r2: float = _rng.randf_range(0.8, 1.8)
		_add_boulder(Vector3(x, 0, z), r2, rock_mats[_rng.randi_range(0, rock_mats.size() - 1)], r2 >= 1.0)
	# Breakable crates (40 HP) and barrels (30 HP), 10 each,
	# kept clear of roads, houses, loot, vehicles and spawns.
	var crate_mat := _mat(Color(0.6, 0.45, 0.25))
	var barrel_mat := _mat(Color(0.25, 0.35, 0.55))
	var placed_crates: int = 0
	var tries: int = 0
	while placed_crates < 10 and tries < 300:
		tries += 1
		var x: float = _rng.randf_range(-220.0, 220.0)
		var z: float = _rng.randf_range(-220.0, 220.0)
		if not _is_clear(x, z, 2.0):
			continue
		var crate: StaticBody3D = load("res://scripts/breakable.gd").new()
		crate.position = Vector3(x, DesertTerrain.height_at(x, z, HOUSE_SPOTS) + 0.6, z)
		add_child(crate)
		var crate_mesh := MeshInstance3D.new()
		var crate_box := BoxMesh.new()
		crate_box.size = Vector3(1.2, 1.2, 1.2)
		crate_mesh.mesh = crate_box
		crate_mesh.material_override = crate_mat
		crate.add_child(crate_mesh)
		var crate_col := CollisionShape3D.new()
		var crate_shape := BoxShape3D.new()
		crate_shape.size = Vector3(1.2, 1.2, 1.2)
		crate_col.shape = crate_shape
		crate.add_child(crate_col)
		crate.setup(40.0)
		placed_crates += 1
	var placed_barrels: int = 0
	tries = 0
	while placed_barrels < 10 and tries < 300:
		tries += 1
		var x: float = _rng.randf_range(-220.0, 220.0)
		var z: float = _rng.randf_range(-220.0, 220.0)
		if not _is_clear(x, z, 2.0):
			continue
		var barrel: StaticBody3D = load("res://scripts/breakable.gd").new()
		barrel.position = Vector3(x, DesertTerrain.height_at(x, z, HOUSE_SPOTS) + 0.55, z)
		add_child(barrel)
		var barrel_mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.45
		cyl.bottom_radius = 0.45
		cyl.height = 1.1
		barrel_mesh.mesh = cyl
		barrel_mesh.material_override = barrel_mat
		barrel.add_child(barrel_mesh)
		var barrel_col := CollisionShape3D.new()
		var barrel_shape := CylinderShape3D.new()
		barrel_shape.radius = 0.45
		barrel_shape.height = 1.1
		barrel_col.shape = barrel_shape
		barrel.add_child(barrel_col)
		barrel.setup(30.0)
		placed_barrels += 1


func _build_bushes() -> void:
	# INT2 + PERF1b: bushes via PropInstancing.scatter()
	# ("bush" kind — chunked + LOD bands; see _build_trees).
	# Same rejection sampling, same tones, same big/small split
	# (big = count % 10 < 3, r 0.9-1.4, else r 0.4-0.8).
	# Instance scale follows PERF1b §5 exactly — the merged
	# mesh bakes the (1.2, 0.6, 1.2) squash and 0.27 offset, so
	# scale (r*bx/1.2, r*by/0.6, r*bz/1.2) reproduces the old
	# y_off = r * by * 0.45, with the origin on the ground.
	# Individual ellipsoid colliders for the big ones only
	# (crouch-height cover) — colliders are NOT instanced, they
	# stay exactly as built (now with the baked-ellipsoid Jolt
	# fix in _add_ellipsoid_collider).
	var counts: Dictionary = DesertTerrain.vegetation_counts()
	var target: int = int(counts.get("bushes", 80))
	var tones: Array[Color] = [
		Color(0.3, 0.5, 0.2), Color(0.4, 0.52, 0.22),
		Color(0.45, 0.48, 0.25), Color(0.35, 0.45, 0.2),
	]
	var xf: Array = []
	var col: Array = []
	var placed: Array[Vector2] = []
	var count: int = 0
	var tries: int = 0
	while count < target and tries < 2000:
		tries += 1
		var x: float = _rng.randf_range(-240.0, 240.0)
		var z: float = _rng.randf_range(-240.0, 240.0)
		if not _is_clear(x, z, 1.5):
			continue
		if not _far_enough(placed, x, z, 3.5):
			continue
		placed.append(Vector2(x, z))
		var big: bool = count % 10 < 3
		var r: float = _rng.randf_range(0.9, 1.4) if big else _rng.randf_range(0.4, 0.8)
		var sc := Vector3(_rng.randf_range(1.0, 1.4), _rng.randf_range(0.5, 0.7), _rng.randf_range(1.0, 1.4))
		var y_off: float = r * sc.y * 0.45
		var y: float = DesertTerrain.height_at(x, z, HOUSE_SPOTS)
		var rot_y: float = _rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, rot_y).scaled(Vector3(r * sc.x / 1.2, r * sc.y / 0.6, r * sc.z / 1.2))
		xf.append(Transform3D(basis, Vector3(x, y, z)))
		col.append(tones[_rng.randi_range(0, tones.size() - 1)])
		if big:
			_add_ellipsoid_collider(Vector3(x, y, z), r, sc, y_off, rot_y)
		count += 1
	var tier: String = SettingsManager.load_settings().quality
	PropInstancing.scatter(self, "bush", xf, col, tier)

func _build_cacti() -> void:
	# INT2: Kenney cactus GLBs (x3 scale -> ~2.2 m), hero
	# instances. Visual only, like before. NOT converted to
	# PropInstancing's primitive "cactus" kind (coordinator
	# decision 2026-12-02): the GLB models are the look; the
	# primitive kind is cylinders and would regress them. Same
	# carve-out as palms and displaced boulders — PropInstancing
	# covers the primitive vegetation kinds only.
	var counts: Dictionary = DesertTerrain.vegetation_counts()
	var target: int = int(counts.get("cacti", 16))
	var models: Array[String] = ["cactus_tall", "cactus_short"]
	var placed: int = 0
	var tries: int = 0
	while placed < target and tries < 600:
		tries += 1
		var x: float = _rng.randf_range(-230.0, 230.0)
		var z: float = _rng.randf_range(-230.0, 230.0)
		if not _is_clear(x, z, 2.0):
			continue
		var y: float = DesertTerrain.height_at(x, z, HOUSE_SPOTS)
		_place_glb_prop(self, "nature", models[placed % models.size()], Vector3(x, y, z), _rng.randf_range(0.0, TAU), "", "", null)
		placed += 1
func _build_loot() -> void:
	# INT2: house loot points (24) already carry their
	# HOUSE_LOOT_TYPES in loot_types (appended by _build_house);
	# field caches (10) use the default cycle and sit on the
	# terrain height. Total unchanged: 34.
	var field_types: Array[String] = [
		"weapon_rifle", "weapon_shotgun", "weapon_smg", "rifle_ammo",
		"pistol_ammo", "shotgun_ammo", "smg_ammo", "health", "armour", "grenade",
	]
	for i in range(FIELD_LOOT_SPOTS.size()):
		var spot: Vector3 = FIELD_LOOT_SPOTS[i]
		loot_points.append(Vector3(spot.x, DesertTerrain.height_at(spot.x, spot.z, HOUSE_SPOTS) + 0.6, spot.z))
		loot_types.append(field_types[i % field_types.size()])
	for i in range(loot_points.size()):
		var pickup: Node3D = PickupScript.new()
		var p_type: String = loot_types[i] if i < loot_types.size() else field_types[i % field_types.size()]
		var amount: int = 30
		if p_type == "health":
			amount = 50
		elif p_type == "armour":
			amount = 50
		elif p_type == "grenade":
			amount = 1
		add_child(pickup)
		pickup.position = loot_points[i]
		pickup.setup(p_type, amount)


func _build_spawn_points() -> void:
	# Spawn ring points are flattened by the terrain (height 0),
	# so height_at + 1.0 == 1.0 there; town spawns use the real
	# terrain height. Same 19 points as before.
	for i in range(16):
		var angle: float = TAU * float(i) / 16.0
		var r: float = 60.0 + float(i % 4) * 30.0
		var sx: float = cos(angle) * r
		var sz: float = sin(angle) * r
		spawn_points.append(Vector3(sx, DesertTerrain.height_at(sx, sz, HOUSE_SPOTS) + 1.0, sz))
	# A few spawns near the town for faster action.
	for town_sp in [Vector3(-55, 1.0, -42), Vector3(-12, 1.0, 55), Vector3(95, 1.0, 35)]:
		spawn_points.append(Vector3(town_sp.x, DesertTerrain.height_at(town_sp.x, town_sp.z, HOUSE_SPOTS) + 1.0, town_sp.z))
