extends Node3D
## "Ember Coast" — original second map, built entirely from Godot
## primitives (no downloaded assets, no copied maps). Coast theme,
## clearly distinct from Dust Valley (desert): pale sand ground,
## an ocean along the east edge, a beach, palm trees (original
## primitive-built, leaning trunks + drooping fronds), a small
## coastal fishing village of enterable houses, rocky headlands /
## cliffs, a lighthouse, beached fishing boats, a tidal lagoon,
## coastal roads and dirt tracks, rocks, breakable crates/barrels
## and 32 loot spawns. Playable ground stays flat at y = 0 on
## purpose, exactly like Dust Valley: player, vehicle and bot
## movement, the plane-drop spawns and the swim / swamp rectangles
## in player.gd all assume flat ground.
##
## Gameplay contracts this map honours (same as map.gd):
## - MAP_SIZE 400, PLAY_RADIUS 180: world.gd zone phases
##   180 -> 120 -> 80 -> 45 -> 20 -> 8 m work unchanged.
## - `spawn_points` (19) and `loot_points` (30) arrays.
## - Swim area: the ocean strip sits on x in [162, 188], |z| < 200
##   — the exact rectangle player.gd is_in_river() checks (that
##   function is hardcoded and cannot be changed from here), so
##   walking into the sea makes the player swim. bot.gd avoids
##   the same rectangle unless chasing.
## - Lagoon: the tidal lagoon sits on x in [-175, -125],
##   z in [100, 140] — the exact rectangle player.gd
##   is_in_swamp_area() checks, so it slows movement there.
## - Houses are in group "house" with real door gaps; boulders /
##   large bushes use sphere colliders and crates / barrels are
##   direct children of the Map node, so bot.gd cover search
##   finds them exactly as it does on Dust Valley.
## - Vehicle spots match world.gd _spawn_vehicles() and are kept
##   clear: (-40, 10), (70, -20), (-10, 30).

const PickupScript := preload("res://scripts/pickup.gd")

const MAP_ID := "ember_coast"
const MAP_NAME := "Ember Coast"
const MAP_SIZE := 400.0
const PLAY_RADIUS := 180.0

# Swim / lagoon rectangles (mirror player.gd / bot.gd).
const SWIM_MIN_X := 162.0
const SWIM_MAX_X := 188.0
const LAGOON_MIN_X := -175.0
const LAGOON_MAX_X := -125.0
const LAGOON_MIN_Z := 100.0
const LAGOON_MAX_Z := 140.0

# Zone defaults for world.gd (centre 0,0, first phase 180 m).
const ZONE_CENTER := Vector3.ZERO
const ZONE_RADIUS_DEFAULT := 180.0

# House spots: [position, width, depth, wall colour, roof colour].
# Village A (6 houses) is the fishing village east of the coastal
# road, facing the sea; village B (4 houses) is inland west.
const HOUSE_SPOTS: Array = [
	[Vector3(105, 0, -32), 8.0, 7.0, Color(0.93, 0.9, 0.83), Color(0.75, 0.35, 0.2)],
	[Vector3(120, 0, -32), 7.0, 6.0, Color(0.9, 0.88, 0.8), Color(0.2, 0.4, 0.6)],
	[Vector3(105, 0, -14), 7.0, 6.0, Color(0.95, 0.92, 0.85), Color(0.7, 0.3, 0.18)],
	[Vector3(120, 0, 4), 8.0, 7.0, Color(0.92, 0.89, 0.82), Color(0.25, 0.45, 0.6)],
	[Vector3(102, 0, 24), 7.0, 6.0, Color(0.9, 0.87, 0.8), Color(0.75, 0.35, 0.2)],
	[Vector3(118, 0, 26), 7.0, 6.0, Color(0.94, 0.91, 0.84), Color(0.3, 0.5, 0.35)],
	[Vector3(-60, 0, -60), 8.0, 7.0, Color(0.93, 0.9, 0.83), Color(0.7, 0.3, 0.18)],
	[Vector3(-45, 0, -60), 7.0, 6.0, Color(0.9, 0.88, 0.8), Color(0.2, 0.4, 0.6)],
	[Vector3(-60, 0, -42), 7.0, 6.0, Color(0.95, 0.92, 0.85), Color(0.75, 0.35, 0.2)],
	[Vector3(-20, 0, 70), 9.0, 8.0, Color(0.92, 0.89, 0.82), Color(0.25, 0.45, 0.6)],
]

# Field loot caches (the other 20 loot points are inside houses).
const FIELD_LOOT_SPOTS: Array[Vector3] = [
	Vector3(-80, 0.6, -40), Vector3(0, 0.6, 40), Vector3(40, 0.6, -60),
	Vector3(-20, 0.6, 110), Vector3(80, 0.6, 60), Vector3(-120, 0.6, 20),
	Vector3(140, 0.6, -80), Vector3(150, 0.6, 90), Vector3(20, 0.6, -100),
	Vector3(-100, 0.6, -120),
]

# Vehicle spawn spots from world.gd — keep clear of cover.
const VEHICLE_SPOTS: Array[Vector3] = [
	Vector3(-40, 0.5, 10), Vector3(70, 0.5, -20), Vector3(-10, 0.5, 30),
]

# Lighthouse position (kept clear by _is_clear).
const LIGHTHOUSE_POS := Vector3(148, 0, -95)
# Beached fishing boats (visual only, no collision).
const BOAT_SPOTS: Array[Vector3] = [
	Vector3(150, 0, 45), Vector3(148, 0, -58),
]

# Hand-placed sand dunes: [position, radius, vertical flattening].
const DUNE_SPOTS: Array = [
	[Vector3(140, 0, -70), 12.0, 0.14],
	[Vector3(145, 0, 70), 12.0, 0.14],
	[Vector3(130, 0, 130), 11.0, 0.15],
	[Vector3(-120, 0, 30), 13.0, 0.15],
	[Vector3(60, 0, -140), 14.0, 0.15],
	[Vector3(-70, 0, 150), 12.0, 0.15],
	[Vector3(0, 0, 160), 13.0, 0.15],
	[Vector3(-150, 0, -60), 12.0, 0.15],
]

# Rock-cluster centres (each gets 3–5 boulders).
const ROCK_CLUSTERS: Array[Vector3] = [
	Vector3(150, 0, -40), Vector3(148, 0, 100), Vector3(152, 0, -120),
	Vector3(-100, 0, 80), Vector3(40, 0, 100), Vector3(-30, 0, -110),
	Vector3(90, 0, -100), Vector3(0, 0, 140),
]

# Rocky headlands (cliffs) flanking the coast, north-west and
# north-east, with satellite peaks beside them.
const CLIFF_SPOTS: Array[Vector3] = [
	Vector3(-140, 0, -130), Vector3(130, 0, -150),
]
const SATELLITE_PEAKS: Array = [
	[Vector3(-105, 0, -155), 16.0, 0.4],
	[Vector3(-168, 0, -98), 15.0, 0.4],
	[Vector3(102, 0, -158), 16.0, 0.4],
	[Vector3(152, 0, -152), 9.0, 0.4],
	[Vector3(104, 0, -98), 14.0, 0.4],
]

# Beach palm row (hand-placed along the sand, clear of the road).
const BEACH_PALMS: Array[Vector3] = [
	Vector3(142, 0, -130), Vector3(144, 0, -100), Vector3(141, 0, -70),
	Vector3(143, 0, -20), Vector3(142, 0, 10), Vector3(144, 0, 60),
	Vector3(141, 0, 95), Vector3(143, 0, 125), Vector3(142, 0, 155),
	Vector3(138, 0, -155), Vector3(140, 0, 175), Vector3(135, 0, -45),
	Vector3(136, 0, 30), Vector3(137, 0, 110),
]

var spawn_points: Array[Vector3] = []
var loot_points: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()

# Water ambience trigger state (same pattern as map.gd).
var _water_area: Area3D = null
var _water_ambience_player: AudioStreamPlayer3D = null
var _water_ambience_bodies: int = 0

# Original sea shader (written for this project — no copied
# shader code). Two scrolling layers of the project's own
# water.png, a depth tint, animated foam at the shore and sun
# glints; a gentle vertex ripple on the subdivided plane.
const WATER_SHADER := """
shader_type spatial;
render_mode specular_schlick_ggx, blend_mix, depth_draw_opaque, cull_disabled;

uniform sampler2D water_tex : source_color, repeat_enable;
uniform vec4 deep_color : source_color = vec4(0.04, 0.32, 0.48, 0.94);
uniform vec4 shallow_color : source_color = vec4(0.25, 0.62, 0.66, 0.88);
uniform vec4 foam_color : source_color = vec4(0.92, 0.96, 0.96, 0.9);
uniform float flow_speed : hint_range(0.0, 0.2) = 0.035;
uniform float foam_band : hint_range(0.0, 0.3) = 0.12;
uniform float sparkle : hint_range(0.0, 1.0) = 0.4;

void vertex() {
	VERTEX.y += sin(VERTEX.x * 0.6 + TIME * 1.0) * 0.015
		+ cos(VERTEX.z * 0.3 + TIME * 0.7) * 0.015;
}

void fragment() {
	vec2 uv = UV * vec2(2.0, 30.0);
	vec2 drift = vec2(0.0, TIME * flow_speed);
	vec3 layer_a = texture(water_tex, uv + drift).rgb;
	vec3 layer_b = texture(water_tex, uv * 1.7 - drift * 1.4 + 0.37).rgb;
	vec3 tex_col = mix(layer_a, layer_b, 0.5);
	float bank_dist = min(UV.x, 1.0 - UV.x) / 0.5;
	vec3 water_col = mix(deep_color.rgb, shallow_color.rgb, clamp(bank_dist, 0.0, 1.0) * 0.7);
	ALBEDO = mix(water_col, tex_col, 0.45);
	float foam_edge = smoothstep(foam_band, 0.0, min(UV.x, 1.0 - UV.x));
	float stripes = 0.5 + 0.5 * sin(UV.y * 220.0 + TIME * 2.2 + sin(UV.y * 47.0) * 2.0);
	float foam = foam_edge * (0.35 + 0.65 * stripes);
	ALBEDO = mix(ALBEDO, foam_color.rgb, clamp(foam, 0.0, 1.0) * 0.8);
	float glint = smoothstep(0.75, 0.95, layer_a.r * layer_b.r * 2.2);
	ALBEDO += vec3(glint * sparkle * 0.25);
	ALPHA = mix(deep_color.a, shallow_color.a, clamp(bank_dist, 0.0, 1.0));
	ROUGHNESS = 0.1 + 0.15 * (1.0 - layer_b.g);
	SPECULAR = 0.7;
}
"""


func _ready() -> void:
	_rng.seed = 20261202
	_build_environment()
	_build_ground()
	_build_roads_and_sea()
	_build_water_ambience()
	_build_hills()
	_build_dunes()
	_build_palms()
	_build_houses()
	_build_lighthouse()
	_build_boats()
	_build_ground_detail()
	_build_cliffs()
	_build_cover()
	_build_bushes()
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


# Ellipsoid collider matching a scaled sphere mesh (same
# construction as map.gd — the shape's local Y is divided by the
# Y scale so its centre lands on the mesh centre).
func _add_ellipsoid_collider(pos: Vector3, radius: float, mesh_scale: Vector3, y_off: float, rot_y: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.rotation.y = rot_y
	body.scale = mesh_scale
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = radius
	col.shape = shape
	col.position = Vector3(0, y_off / mesh_scale.y, 0)
	body.add_child(col)
	add_child(body)


func _on_road(x: float, z: float, margin: float) -> bool:
	# Coastal road north-south at x = 88, cross road east-west
	# at z = -20, and the beach spur at x = 130, z in [-60, 60].
	if absf(x - 88.0) < 4.0 + margin:
		return true
	if absf(z + 20.0) < 4.0 + margin:
		return true
	if absf(x - 130.0) < 3.0 + margin and z > -60.0 - margin and z < 60.0 + margin:
		return true
	return false


func _near_spawn(x: float, z: float, margin: float) -> bool:
	for i in range(16):
		var angle: float = TAU * float(i) / 16.0
		var r: float = 60.0 + float(i % 4) * 30.0
		if Vector2(x, z).distance_to(Vector2(cos(angle) * r, sin(angle) * r)) < 3.0 + margin:
			return true
	for spot in [Vector3(110, 0, -20), Vector3(-52, 0, -50), Vector3(0, 0, 60)]:
		if Vector2(x, z).distance_to(Vector2(spot.x, spot.z)) < 3.0 + margin:
			return true
	return false


func _is_clear(x: float, z: float, margin: float) -> bool:
	# True when a solid / cover object may be placed here:
	# inside the playable bounds, off roads, sea and lagoon,
	# clear of houses, dunes, loot, vehicles, spawns and the
	# lighthouse. The sea starts at x = 160 (swim rect 162–188).
	if Vector2(x, z).length() > 185.0:
		return false
	if Vector2(x, z).length() < 25.0 + margin:
		return false
	if _on_road(x, z, margin):
		return false
	if x > 158.0 - margin:
		return false
	if x > LAGOON_MIN_X - margin and x < LAGOON_MAX_X + margin and z > LAGOON_MIN_Z - margin and z < LAGOON_MAX_Z + margin:
		return false
	if Vector2(x, z).distance_to(Vector2(LIGHTHOUSE_POS.x, LIGHTHOUSE_POS.z)) < 5.0 + margin:
		return false
	for dune in DUNE_SPOTS:
		if Vector2(x, z).distance_to(Vector2(dune[0].x, dune[0].z)) < float(dune[1]) + margin:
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
	# Bright coastal light: higher, cooler sun than Dust Valley's
	# late afternoon, blue sky and sea haze on the horizon, light
	# fog so the ocean reads at distance. Quality system untouched:
	# settings.gd still controls MSAA / viewport scale and
	# world.gd still disables sun shadows on Low.
	var env_node := WorldEnvironment.new()
	env_node.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.2, 0.45, 0.85)
	sky_mat.sky_horizon_color = Color(0.75, 0.85, 0.95)
	sky_mat.ground_bottom_color = Color(0.35, 0.3, 0.24)
	sky_mat.ground_horizon_color = Color(0.8, 0.88, 0.95)
	sky_mat.sun_angle_max = 30.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.88, 0.95)
	env.fog_density = 0.0028
	env.fog_sun_scatter = 0.25
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_bloom = 0.12
	env.glow_intensity = 0.6
	env_node.environment = env
	add_child(env_node)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48, -30, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 220.0
	sun.shadow_bias = 0.05
	sun.light_energy = 1.2
	sun.light_color = Color(1.0, 0.95, 0.85)
	add_child(sun)


func _build_ground() -> void:
	# Playable ground: a large flat plane with a static collision
	# body. Flat on purpose — see the header note.
	var ground_body := StaticBody3D.new()
	ground_body.name = "Ground"
	ground_body.collision_layer = 1
	ground_body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(MAP_SIZE, 1.0, MAP_SIZE)
	col.shape = shape
	col.position = Vector3(0, -0.5, 0)
	ground_body.add_child(col)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(MAP_SIZE, MAP_SIZE)
	mesh.mesh = plane
	var ground_mat := _mat(Color(0.85, 0.76, 0.55))
	if FileAccess.file_exists("res://assets/textures/dirt.png"):
		ground_mat.albedo_texture = load("res://assets/textures/dirt.png")
		ground_mat.uv1_scale = Vector3(40, 40, 1)
	mesh.material_override = ground_mat
	ground_body.add_child(mesh)
	add_child(ground_body)
	# Large-scale ground tint: pale sand east (beach side),
	# greener grass tones inland west, so the base is not one
	# flat colour.
	var tints: Array = [
		[Vector3(120, 0.01, 0), 55.0, Color(0.9, 0.82, 0.62)],
		[Vector3(-90, 0.01, -80), 60.0, Color(0.55, 0.62, 0.35)],
		[Vector3(-60, 0.01, 90), 55.0, Color(0.6, 0.65, 0.38)],
		[Vector3(40, 0.01, 100), 58.0, Color(0.8, 0.72, 0.5)],
		[Vector3(0, 0.01, -140), 48.0, Color(0.58, 0.63, 0.36)],
		[Vector3(-140, 0.01, 0), 45.0, Color(0.62, 0.66, 0.4)],
	]
	for tint in tints:
		var disc := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = float(tint[1])
		cyl.bottom_radius = float(tint[1])
		cyl.height = 0.02
		disc.mesh = cyl
		disc.material_override = _mat(tint[2])
		disc.position = tint[0]
		add_child(disc)


func _build_track(points: Array, width: float, mat: Material) -> void:
	for i in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var mid: Vector3 = (a + b) * 0.5
		var length: float = a.distance_to(b) + 1.5
		var angle: float = atan2(b.x - a.x, b.z - a.z)
		_add_box(self, Vector3(width, 0.05, length), Vector3(mid.x, 0.03, mid.z), mat, false, Vector3(0, angle, 0))


func _build_roads_and_sea() -> void:
	# Coastal road (north-south at x = 88) and cross road
	# (east-west at z = -20), plus a beach spur at x = 130.
	var road_mat := _mat(Color(0.25, 0.25, 0.27))
	if FileAccess.file_exists("res://assets/textures/road.png"):
		road_mat.albedo_texture = load("res://assets/textures/road.png")
		road_mat.uv1_scale = Vector3(20, 1, 1)
	_add_box(self, Vector3(8, 0.06, MAP_SIZE), Vector3(88, 0.04, 0), road_mat)
	_add_box(self, Vector3(MAP_SIZE, 0.06, 8), Vector3(0, 0.04, -20), road_mat)
	_add_box(self, Vector3(6, 0.06, 120), Vector3(130, 0.04, 0), road_mat)
	# Pale shoulders alongside the coastal road.
	var shoulder_mat := _mat(Color(0.9, 0.82, 0.62))
	_add_box(self, Vector3(1.6, 0.04, MAP_SIZE), Vector3(82.2, 0.025, 0), shoulder_mat)
	_add_box(self, Vector3(1.6, 0.04, MAP_SIZE), Vector3(93.8, 0.025, 0), shoulder_mat)
	# Centre line dashes on the coastal road.
	var dash_mat := _mat(Color(0.9, 0.85, 0.5))
	for z in range(-180, 181, 12):
		_add_box(self, Vector3(0.4, 0.02, 3), Vector3(88, 0.09, float(z)), dash_mat)
	# Winding dirt tracks: village to the beach, village to the
	# lighthouse, and the inland loop past the west village.
	var track_mat := _mat(Color(0.68, 0.55, 0.35))
	if FileAccess.file_exists("res://assets/textures/dirt.png"):
		track_mat.albedo_texture = load("res://assets/textures/dirt.png")
		track_mat.uv1_scale = Vector3(6, 1, 1)
	_build_track([Vector3(96, 0, -20), Vector3(115, 0, -5), Vector3(128, 0, 10), Vector3(140, 0, 30)], 5.0, track_mat)
	_build_track([Vector3(96, 0, -28), Vector3(115, 0, -55), Vector3(132, 0, -80), Vector3(146, 0, -92)], 4.5, track_mat)
	_build_track([Vector3(-40, 0, -20), Vector3(-55, 0, -40), Vector3(-52, 0, -58)], 4.5, track_mat)
	_build_track([Vector3(-40, 0, 30), Vector3(-30, 0, 55), Vector3(-20, 0, 68)], 4.5, track_mat)
	# Beach: a wide pale-sand strip between the dunes and the sea.
	var beach_mat := _mat(Color(0.92, 0.84, 0.62))
	_add_box(self, Vector3(24, 0.04, MAP_SIZE), Vector3(150, 0.03, 0), beach_mat)
	# Shells and pebbles scattered on the beach (visual only).
	var shell_mat := _mat(Color(0.95, 0.9, 0.82))
	var pebble_mat := _mat(Color(0.6, 0.58, 0.55))
	for i in range(36):
		var pebble := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		var r: float = _rng.randf_range(0.12, 0.3)
		sphere.radius = r
		sphere.height = r * 1.2
		pebble.mesh = sphere
		pebble.material_override = shell_mat if i % 3 == 0 else pebble_mat
		pebble.position = Vector3(_rng.randf_range(140.0, 160.0), r * 0.3, _rng.randf_range(-190.0, 190.0))
		pebble.scale = Vector3(1, 0.6, 1)
		add_child(pebble)
	# Driftwood logs on the beach (visual only).
	var wood_mat := _mat(Color(0.55, 0.42, 0.28))
	for i in range(6):
		var log_mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.18
		cyl.bottom_radius = 0.24
		cyl.height = _rng.randf_range(2.0, 3.5)
		log_mesh.mesh = cyl
		log_mesh.material_override = wood_mat
		log_mesh.position = Vector3(_rng.randf_range(142.0, 158.0), 0.2, _rng.randf_range(-170.0, 170.0))
		log_mesh.rotation = Vector3(PI / 2.0, 0, _rng.randf_range(0.0, TAU))
		add_child(log_mesh)
	# Ocean: animated sea plane along the east edge, x 160–200
	# (surface y = 0.09). It covers the whole swim rect
	# x in [162, 188] that player.gd checks, so entering the sea
	# swims; the strip x in [188, 200] is shallow water at the
	# map edge. Subdivided so the shader can ripple it.
	var water_mesh := MeshInstance3D.new()
	var water_plane := PlaneMesh.new()
	water_plane.size = Vector2(40, MAP_SIZE)
	water_plane.subdivide_width = 8
	water_plane.subdivide_depth = 64
	water_mesh.mesh = water_plane
	water_mesh.position = Vector3(180, 0.09, 0)
	if FileAccess.file_exists("res://assets/textures/water.png"):
		var water_shader := Shader.new()
		water_shader.code = WATER_SHADER
		var water_mat := ShaderMaterial.new()
		water_mat.shader = water_shader
		water_mat.set_shader_parameter("water_tex", load("res://assets/textures/water.png"))
		water_mesh.material_override = water_mat
	else:
		var water_mat := StandardMaterial3D.new()
		water_mat.albedo_color = Color(0.15, 0.45, 0.6, 0.9)
		water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		water_mat.roughness = 0.15
		water_mesh.material_override = water_mat
	add_child(water_mesh)
	# Wet sand at the waterline and three low rocky islets in
	# the sea (visual only, no collision — the sea stays
	# swimmable all along the coast).
	_add_box(self, Vector3(4, 0.04, MAP_SIZE), Vector3(160, 0.03, 0), _mat(Color(0.78, 0.68, 0.48)))
	var islet_mat := _mat(Color(0.45, 0.42, 0.38))
	for islet in [Vector3(192, 0, -80), Vector3(194, 0, 60), Vector3(190, 0, 150)]:
		var rock := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = _rng.randf_range(3.0, 5.0)
		sphere.height = sphere.radius * 1.2
		rock.mesh = sphere
		rock.material_override = islet_mat
		rock.scale = Vector3(1, 0.5, 1)
		rock.position = islet + Vector3(0, 0.4, 0)
		add_child(rock)


func _build_water_ambience() -> void:
	# Water ambience trigger: an Area3D over the sea (x 158–192,
	# a little wider than the swim rect 162–188 so the sound
	# fades in as the player reaches the beach, z +/-200,
	# y -1.5..4.5). Same wiring as map.gd: starts the
	# "water_ambience" loop for the LOCAL player only.
	_water_area = Area3D.new()
	_water_area.name = "WaterAmbienceArea"
	_water_area.position = Vector3(175, 1.5, 0)
	_water_area.collision_layer = 0
	_water_area.collision_mask = 2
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


func _build_hills() -> void:
	# Decor hills ringing the land sides of the playable area
	# (west, north and south — the east side is open sea).
	var hill_mats: Array[Material] = [_mat(Color(0.55, 0.6, 0.32)), _mat(Color(0.5, 0.55, 0.3)), _mat(Color(0.6, 0.64, 0.36))]
	for i in range(14):
		var angle: float = PI * 0.55 + TAU * 0.45 * float(i) / 13.0 + _rng.randf_range(-0.08, 0.08)
		var dist: float = _rng.randf_range(205.0, 225.0)
		var pos := Vector3(cos(angle) * dist, 0, sin(angle) * dist)
		var hill := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = _rng.randf_range(16.0, 30.0)
		sphere.height = sphere.radius * 1.2
		hill.mesh = sphere
		hill.material_override = hill_mats[i % hill_mats.size()]
		hill.scale = Vector3(_rng.randf_range(0.9, 1.3), _rng.randf_range(0.35, 0.55), _rng.randf_range(0.9, 1.3))
		hill.position = pos + Vector3(0, -1.5, 0)
		add_child(hill)


func _build_dunes() -> void:
	# Low rolling sand dunes: gentle, climbable height variation
	# with a matching collider each.
	var dune_mats: Array[Material] = [
		_mat(Color(0.88, 0.76, 0.52)), _mat(Color(0.84, 0.72, 0.48)),
		_mat(Color(0.9, 0.8, 0.56)),
	]
	for i in range(DUNE_SPOTS.size()):
		var spot: Array = DUNE_SPOTS[i]
		var pos: Vector3 = spot[0]
		var r: float = float(spot[1])
		var flat: float = float(spot[2])
		var y_off: float = -r * flat * 0.45
		var mesh_scale := Vector3(_rng.randf_range(1.0, 1.25), flat, _rng.randf_range(0.85, 1.0))
		var rot_y: float = _rng.randf_range(0.0, TAU)
		var dune := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = r
		sphere.height = r * 2.0
		dune.mesh = sphere
		dune.material_override = dune_mats[i % dune_mats.size()]
		dune.scale = mesh_scale
		dune.rotation.y = rot_y
		dune.position = pos + Vector3(0, y_off, 0)
		add_child(dune)
		_add_ellipsoid_collider(pos, r, mesh_scale, y_off, rot_y)


func _build_palm(pos: Vector3, palm_scale: float, lean: float, lean_dir: float) -> void:
	# One original palm: a leaning trunk of two segments and five
	# drooping fronds (flattened boxes) around the crown. Visual
	# only — solid cover comes from rocks, bushes and crates, so
	# bots and vehicles are not blocked by 80 extra colliders.
	var palm := Node3D.new()
	palm.position = pos
	palm.rotation.y = _rng.randf_range(0.0, TAU)
	palm.scale = Vector3(palm_scale, palm_scale, palm_scale)
	var trunk_mat := _mat(Color(0.5, 0.38, 0.22))
	var trunk_mat2 := _mat(Color(0.45, 0.33, 0.2))
	var frond_mats: Array[Material] = [
		_mat(Color(0.25, 0.55, 0.25)), _mat(Color(0.32, 0.6, 0.28)),
		_mat(Color(0.4, 0.58, 0.25)),
	]
	var frond_mat: Material = frond_mats[_rng.randi_range(0, frond_mats.size() - 1)]
	var lean_vec := Vector3(cos(lean_dir), 0, sin(lean_dir)) * lean
	var h1: float = 2.6
	var seg1 := MeshInstance3D.new()
	var cyl1 := CylinderMesh.new()
	cyl1.top_radius = 0.16
	cyl1.bottom_radius = 0.26
	cyl1.height = h1
	seg1.mesh = cyl1
	seg1.material_override = trunk_mat
	seg1.position = Vector3(lean_vec.x * 0.25, h1 / 2.0, lean_vec.z * 0.25)
	seg1.rotation = Vector3(lean_vec.z * 0.12, 0, -lean_vec.x * 0.12)
	palm.add_child(seg1)
	var seg2 := MeshInstance3D.new()
	var cyl2 := CylinderMesh.new()
	cyl2.top_radius = 0.12
	cyl2.bottom_radius = 0.16
	cyl2.height = 2.2
	seg2.mesh = cyl2
	seg2.material_override = trunk_mat2
	seg2.position = Vector3(lean_vec.x * 0.75, h1 + 0.9, lean_vec.z * 0.75)
	seg2.rotation = Vector3(lean_vec.z * 0.22, 0, -lean_vec.x * 0.22)
	palm.add_child(seg2)
	var crown := Vector3(lean_vec.x, h1 + 1.9, lean_vec.z)
	# Coconut cluster under the crown.
	var nut := MeshInstance3D.new()
	var nut_sphere := SphereMesh.new()
	nut_sphere.radius = 0.28
	nut_sphere.height = 0.56
	nut.mesh = nut_sphere
	nut.material_override = _mat(Color(0.4, 0.28, 0.15))
	nut.position = crown + Vector3(0, -0.35, 0)
	palm.add_child(nut)
	for f in range(5):
		var frond := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.5, 0.06, 2.6)
		frond.mesh = box
		frond.material_override = frond_mat
		var fa: float = TAU * float(f) / 5.0 + _rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(fa), 0, sin(fa))
		frond.position = crown + dir * 1.1 + Vector3(0, -0.25, 0)
		frond.rotation = Vector3(-0.55, fa, 0)
		palm.add_child(frond)
	add_child(palm)


func _build_palms() -> void:
	# 80 palms: 14 hand-placed along the beach, the rest
	# rejection-sampled inland (none on roads, sea, houses,
	# loot, dunes or spawn points).
	for pos in BEACH_PALMS:
		_build_palm(pos, _rng.randf_range(0.9, 1.3), _rng.randf_range(0.1, 0.35), _rng.randf_range(0.0, TAU))
	var placed: Array[Vector2] = []
	for pos in BEACH_PALMS:
		placed.append(Vector2(pos.x, pos.z))
	var count: int = 0
	var tries: int = 0
	while count < 66 and tries < 2500:
		tries += 1
		var x: float = _rng.randf_range(-180.0, 155.0)
		var z: float = _rng.randf_range(-180.0, 180.0)
		if not _is_clear(x, z, 2.0):
			continue
		if not _far_enough(placed, x, z, 5.0):
			continue
		placed.append(Vector2(x, z))
		_build_palm(Vector3(x, 0, z), _rng.randf_range(0.8, 1.5), _rng.randf_range(0.0, 0.35), _rng.randf_range(0.0, TAU))
		count += 1


func _build_house(pos: Vector3, width: float, depth: float, wall_color: Color, roof_color: Color) -> void:
	# Same enterable-house pattern as map.gd (real 1.2 m door gap,
	# windows, roof variants, interior rug / table / loot), with
	# a whitewashed coastal palette and a small awning over the
	# door. Houses join group "house" for bot.gd cover search.
	var house := Node3D.new()
	house.name = "House"
	house.position = pos
	house.add_to_group("house")
	add_child(house)
	var jitter := _rng.randf_range(-0.03, 0.03)
	var wall_mat := _mat(Color(clampf(wall_color.r + jitter, 0.0, 1.0), clampf(wall_color.g + jitter, 0.0, 1.0), clampf(wall_color.b + jitter, 0.0, 1.0)))
	var roof_mat := _mat(Color(clampf(roof_color.r + jitter, 0.0, 1.0), clampf(roof_color.g + jitter, 0.0, 1.0), clampf(roof_color.b + jitter, 0.0, 1.0)))
	var floor_mat := _mat(Color(0.65, 0.6, 0.5))
	var wall_h: float = 3.0
	var thick: float = 0.3
	_add_box(house, Vector3(width, 0.15, depth), Vector3(0, 0.08, 0), floor_mat, true)
	var half_w: float = width / 2.0
	var door_w: float = 1.2
	var seg: float = (width - door_w) / 2.0
	_add_box(house, Vector3(seg, wall_h, thick), Vector3(-(door_w / 2.0 + seg / 2.0), wall_h / 2.0, depth / 2.0), wall_mat, true)
	_add_box(house, Vector3(seg, wall_h, thick), Vector3(door_w / 2.0 + seg / 2.0, wall_h / 2.0, depth / 2.0), wall_mat, true)
	_add_box(house, Vector3(door_w, wall_h - 2.2, thick), Vector3(0, 2.2 + (wall_h - 2.2) / 2.0, depth / 2.0), wall_mat, true)
	_add_box(house, Vector3(width, wall_h, thick), Vector3(0, wall_h / 2.0, -depth / 2.0), wall_mat, true)
	_add_box(house, Vector3(thick, wall_h, depth), Vector3(-half_w, wall_h / 2.0, 0), wall_mat, true)
	_add_box(house, Vector3(thick, wall_h, depth), Vector3(half_w, wall_h / 2.0, 0), wall_mat, true)
	var wood_mat := _mat(Color(0.4, 0.27, 0.15))
	_add_box(house, Vector3(0.15, 2.3, 0.1), Vector3(-0.68, 1.15, depth / 2.0 + 0.16), wood_mat)
	_add_box(house, Vector3(0.15, 2.3, 0.1), Vector3(0.68, 1.15, depth / 2.0 + 0.16), wood_mat)
	_add_box(house, Vector3(1.5, 0.15, 0.1), Vector3(0, 2.28, depth / 2.0 + 0.16), wood_mat)
	_add_box(house, Vector3(2.0, 0.12, 0.8), Vector3(0, 0.06, depth / 2.0 + 0.55), _mat(Color(0.62, 0.6, 0.55)))
	# Awning over the door (striped canvas look, two tones).
	_add_box(house, Vector3(2.2, 0.08, 1.0), Vector3(0, 2.5, depth / 2.0 + 0.6), _mat(Color(0.85, 0.8, 0.65)), false, Vector3(0.25, 0, 0))
	var frame_mat := _mat(Color(0.92, 0.88, 0.78))
	var glass_mat := _mat(Color(0.12, 0.18, 0.28), 0.2)
	for sx in [-1.0, 1.0]:
		var wx: float = sx * (door_w / 2.0 + seg / 2.0)
		_add_box(house, Vector3(1.3, 1.2, 0.05), Vector3(wx, 1.7, depth / 2.0 + 0.14), frame_mat)
		_add_box(house, Vector3(1.1, 1.0, 0.06), Vector3(wx, 1.7, depth / 2.0 + 0.16), glass_mat)
		_add_box(house, Vector3(1.3, 1.2, 0.05), Vector3(sx * width / 4.0, 1.7, -depth / 2.0 - 0.14), frame_mat)
		_add_box(house, Vector3(1.1, 1.0, 0.06), Vector3(sx * width / 4.0, 1.7, -depth / 2.0 - 0.16), glass_mat)
	_add_box(house, Vector3(0.06, 1.0, 1.1), Vector3(-half_w - 0.16, 1.7, 0), glass_mat)
	_add_box(house, Vector3(0.06, 1.0, 1.1), Vector3(half_w + 0.16, 1.7, 0), glass_mat)
	if _rng.randf() < 0.45:
		var slope: float = _rng.randf_range(0.18, 0.26) * (1.0 if _rng.randf() < 0.5 else -1.0)
		_add_box(house, Vector3(width + 0.6, 0.18, depth + 0.8), Vector3(0, wall_h + 0.55, 0), roof_mat, false, Vector3(slope, 0, 0))
		_add_box(house, Vector3(0.6, 1.2, 0.6), Vector3(width / 4.0, wall_h + 1.0, -depth / 4.0), _mat(Color(0.55, 0.3, 0.22)))
	else:
		_add_box(house, Vector3(width + 0.6, 0.25, depth + 0.6), Vector3(0, wall_h + 0.12, 0), roof_mat, false)
		_add_box(house, Vector3(width + 0.6, 0.35, 0.15), Vector3(0, wall_h + 0.4, depth / 2.0 + 0.22), wall_mat)
		_add_box(house, Vector3(width + 0.6, 0.35, 0.15), Vector3(0, wall_h + 0.4, -depth / 2.0 - 0.22), wall_mat)
		_add_box(house, Vector3(0.15, 0.35, depth + 0.6), Vector3(-half_w - 0.22, wall_h + 0.4, 0), wall_mat)
		_add_box(house, Vector3(0.15, 0.35, depth + 0.6), Vector3(half_w + 0.22, wall_h + 0.4, 0), wall_mat)
	var rug_colors: Array[Color] = [Color(0.6, 0.25, 0.2), Color(0.25, 0.35, 0.55), Color(0.55, 0.4, 0.2)]
	_add_box(house, Vector3(width * 0.5, 0.02, depth * 0.4), Vector3(0, 0.17, 0), _mat(rug_colors[_rng.randi_range(0, 2)]))
	_add_box(house, Vector3(1.6, 0.1, 0.9), Vector3(-width / 4.0, 0.85, -depth / 4.0), _mat(Color(0.45, 0.3, 0.18)), true)
	if _rng.randf() < 0.5:
		_add_box(house, Vector3(1.8, 0.45, 0.5), Vector3(0, 0.38, -depth / 2.0 + 0.55), wood_mat, true)
	loot_points.append(pos + Vector3(width / 4.0, 0.6, depth / 4.0))
	loot_points.append(pos + Vector3(-width / 4.0, 0.6, depth / 4.0))


func _build_lighthouse() -> void:
	# Original lighthouse on the north beach: a tapered white
	# tower with red bands, a gallery, a lamp room with an
	# emissive lamp, and a small keeper's hut beside it. The
	# tower has a real collider (bots treat it as cover); the
	# lamp is visual only.
	var tower := Node3D.new()
	tower.name = "Lighthouse"
	tower.position = LIGHTHOUSE_POS
	add_child(tower)
	var white_mat := _mat(Color(0.92, 0.9, 0.85))
	var red_mat := _mat(Color(0.7, 0.2, 0.15))
	var dark_mat := _mat(Color(0.15, 0.15, 0.18))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var cyl_shape := CylinderShape3D.new()
	cyl_shape.radius = 1.8
	cyl_shape.height = 13.0
	col.shape = cyl_shape
	col.position = Vector3(0, 6.5, 0)
	body.add_child(col)
	tower.add_child(body)
	for i in range(4):
		var band := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.7 - float(i) * 0.15
		cyl.bottom_radius = 1.85 - float(i) * 0.15
		cyl.height = 3.25
		band.mesh = cyl
		band.material_override = red_mat if i % 2 == 1 else white_mat
		band.position = Vector3(0, 1.65 + float(i) * 3.25, 0)
		tower.add_child(band)
	# Gallery platform + railing posts + lamp room + lamp.
	_add_box(tower, Vector3(4.6, 0.25, 4.6), Vector3(0, 13.1, 0), dark_mat)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_box(tower, Vector3(0.12, 1.0, 0.12), Vector3(sx * 2.1, 13.7, sz * 2.1), dark_mat)
	_add_box(tower, Vector3(2.2, 2.0, 2.2), Vector3(0, 14.2, 0), dark_mat)
	var lamp := MeshInstance3D.new()
	var lamp_sphere := SphereMesh.new()
	lamp_sphere.radius = 0.7
	lamp_sphere.height = 1.4
	lamp.mesh = lamp_sphere
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.9, 0.5)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.85, 0.4)
	lamp_mat.emission_energy_multiplier = 2.0
	lamp.material_override = lamp_mat
	lamp.position = Vector3(0, 14.2, 0)
	tower.add_child(lamp)
	_add_box(tower, Vector3(2.6, 0.2, 2.6), Vector3(0, 15.3, 0), red_mat)
	# Keeper's hut (small, enterable like the houses).
	_build_house(LIGHTHOUSE_POS + Vector3(7, 0, 4), 6.0, 5.0, Color(0.93, 0.9, 0.83), Color(0.7, 0.3, 0.18))


func _build_boats() -> void:
	# Two beached fishing boats: hull from a squashed box with
	# raised bow/stern blocks, a mast and a rolled sail. Visual
	# only — they sit on open beach and must not block swimming
	# or the beach spur.
	var hull_mat := _mat(Color(0.35, 0.5, 0.6))
	var hull_mat2 := _mat(Color(0.7, 0.35, 0.2))
	var wood_mat := _mat(Color(0.5, 0.36, 0.2))
	var sail_mat := _mat(Color(0.92, 0.88, 0.78))
	for i in range(BOAT_SPOTS.size()):
		var boat := Node3D.new()
		boat.position = BOAT_SPOTS[i]
		boat.rotation.y = _rng.randf_range(0.0, TAU)
		_add_box(boat, Vector3(2.2, 0.9, 6.0), Vector3(0, 0.45, 0), hull_mat if i % 2 == 0 else hull_mat2)
		_add_box(boat, Vector3(2.0, 0.7, 1.0), Vector3(0, 1.1, 2.8), wood_mat)
		_add_box(boat, Vector3(2.0, 0.7, 1.0), Vector3(0, 1.1, -2.8), wood_mat)
		var mast := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.08
		cyl.bottom_radius = 0.12
		cyl.height = 4.5
		mast.mesh = cyl
		mast.material_override = wood_mat
		mast.position = Vector3(0, 2.8, 0)
		boat.add_child(mast)
		_add_box(boat, Vector3(0.15, 2.2, 1.4), Vector3(0, 3.0, 0.6), sail_mat, false, Vector3(0, 0, 0.35))
		add_child(boat)


func _build_ground_detail() -> void:
	# Grass tufts (denser inland west), ground patches and the
	# tidal lagoon on the exact swamp rectangle.
	var grass_mats: Array[Material] = [_mat(Color(0.35, 0.58, 0.28)), _mat(Color(0.42, 0.6, 0.3)), _mat(Color(0.5, 0.58, 0.3))]
	if FileAccess.file_exists("res://assets/textures/grass.png"):
		grass_mats[0].albedo_texture = load("res://assets/textures/grass.png")
	var placed: int = 0
	var tries: int = 0
	while placed < 180 and tries < 2000:
		tries += 1
		var x: float = _rng.randf_range(-180.0, 155.0)
		var z: float = _rng.randf_range(-180.0, 180.0)
		if not _is_clear(x, z, 0.5):
			continue
		var tuft := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.02
		cone.bottom_radius = 0.28
		cone.height = 0.7
		tuft.mesh = cone
		tuft.material_override = grass_mats[_rng.randi_range(0, grass_mats.size() - 1)]
		var s: float = _rng.randf_range(0.5, 1.4)
		tuft.scale = Vector3(s, s, s)
		tuft.rotation = Vector3(_rng.randf_range(-0.12, 0.12), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.12, 0.12))
		tuft.position = Vector3(x, 0.35 * s, z)
		add_child(tuft)
		placed += 1
	# Blended ground patches: grass, dirt, dry scrub and sand.
	var dirt_mat := _mat(Color(0.55, 0.42, 0.28))
	var grass_patch_mat := _mat(Color(0.4, 0.55, 0.26))
	if FileAccess.file_exists("res://assets/textures/dirt.png"):
		dirt_mat.albedo_texture = load("res://assets/textures/dirt.png")
	if FileAccess.file_exists("res://assets/textures/grass.png"):
		grass_patch_mat.albedo_texture = load("res://assets/textures/grass.png")
	var patch_defs: Array = [
		[Vector3(-15, 0.02, -60), 9.0, dirt_mat], [Vector3(-90, 0.02, 45), 11.0, dirt_mat],
		[Vector3(110, 0.02, -20), 8.0, dirt_mat], [Vector3(20, 0.02, 120), 10.0, dirt_mat],
		[Vector3(-55, 0.02, 130), 7.0, dirt_mat], [Vector3(60, 0.02, -50), 6.0, dirt_mat],
		[Vector3(-130, 0.02, -90), 9.0, grass_patch_mat], [Vector3(60, 0.02, 60), 8.0, grass_patch_mat],
		[Vector3(140, 0.02, -110), 10.0, grass_patch_mat], [Vector3(-160, 0.02, 80), 9.0, grass_patch_mat],
		[Vector3(120, 0.02, 120), 8.0, grass_patch_mat], [Vector3(-20, 0.02, -130), 8.0, grass_patch_mat],
		[Vector3(40, 0.02, 60), 7.0, grass_patch_mat], [Vector3(-70, 0.02, -120), 9.0, grass_patch_mat],
		[Vector3(90, 0.02, -110), 7.0, _mat(Color(0.6, 0.55, 0.3))],
		[Vector3(-110, 0.02, -20), 8.0, _mat(Color(0.6, 0.55, 0.3))],
		[Vector3(10, 0.02, 150), 9.0, _mat(Color(0.6, 0.55, 0.3))],
		[Vector3(-150, 0.02, -140), 10.0, _mat(Color(0.6, 0.55, 0.3))],
		[Vector3(0, 0.02, 0), 12.0, _mat(Color(0.45, 0.35, 0.25))],
		[Vector3(-60, 0.02, 100), 8.0, _mat(Color(0.45, 0.35, 0.25))],
		[Vector3(70, 0.02, 130), 7.0, _mat(Color(0.45, 0.35, 0.25))],
		[Vector3(-15, 0.02, -75), 6.0, _mat(Color(0.88, 0.78, 0.58))],
		[Vector3(100, 0.02, 10), 8.0, _mat(Color(0.4, 0.55, 0.26))],
		[Vector3(-170, 0.02, -30), 7.0, _mat(Color(0.4, 0.55, 0.26))],
		[Vector3(30, 0.02, -160), 9.0, _mat(Color(0.55, 0.42, 0.28))],
	]
	for patch in patch_defs:
		var disc := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = float(patch[1])
		cyl.bottom_radius = float(patch[1]) * _rng.randf_range(0.85, 1.1)
		cyl.height = 0.04
		disc.mesh = cyl
		var pmat: Material = patch[2]
		disc.material_override = pmat
		disc.position = patch[0]
		disc.rotation.y = _rng.randf_range(0.0, TAU)
		add_child(disc)
	# Tidal lagoon: murky green shallow water on the exact swamp
	# rectangle player.gd checks (x -175..-125, z 100..140).
	var lagoon_mat := StandardMaterial3D.new()
	lagoon_mat.albedo_color = Color(0.25, 0.38, 0.28, 0.85)
	lagoon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_box(self, Vector3(50, 0.08, 40), Vector3(-150, 0.05, 120), lagoon_mat)
	var mud_mat := _mat(Color(0.25, 0.22, 0.16))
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
	var reed_mat := _mat(Color(0.2, 0.45, 0.2))
	for i in range(24):
		var reed := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.02
		cone.bottom_radius = 0.08
		cone.height = _rng.randf_range(0.7, 1.3)
		reed.mesh = cone
		reed.material_override = reed_mat
		reed.position = Vector3(_rng.randf_range(-172.0, -128.0), 0.55, _rng.randf_range(103.0, 137.0))
		add_child(reed)


func _add_boulder(pos: Vector3, radius: float, mat: Material, collide: bool) -> void:
	var y_off: float = radius * 0.75 * 0.3
	var b_scale := Vector3(_rng.randf_range(0.85, 1.3), _rng.randf_range(0.6, 0.85), _rng.randf_range(0.85, 1.25))
	var rot_y: float = _rng.randf_range(0.0, TAU)
	var rock := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	rock.mesh = sphere
	rock.material_override = mat
	rock.scale = b_scale
	rock.rotation.y = rot_y
	rock.position = pos + Vector3(0, y_off, 0)
	add_child(rock)
	if collide:
		_add_ellipsoid_collider(pos, radius, b_scale, y_off, rot_y)


func _build_cliffs() -> void:
	# Two large rocky headlands with a gentle (climbable) slope,
	# matching ellipsoid colliders, darker cap rock on the
	# summits, satellite peaks and scree at their bases.
	var rock_mat := _mat(Color(0.5, 0.46, 0.4))
	var rock_mat2 := _mat(Color(0.45, 0.41, 0.37))
	var cap_mat := _mat(Color(0.38, 0.35, 0.33))
	for spot in CLIFF_SPOTS:
		var cliff := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 38.0
		sphere.height = 38.0 * 1.4
		cliff.mesh = sphere
		cliff.material_override = rock_mat
		cliff.scale = Vector3(1, 0.55, 1)
		cliff.position = spot + Vector3(0, -2, 0)
		add_child(cliff)
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = spot
		body.scale = Vector3(38.0 / 26.6, 0.55, 38.0 / 26.6)
		var col := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 26.6
		col.shape = shape
		col.position = Vector3(0, -2.0 / 0.55, 0)
		body.add_child(col)
		add_child(body)
		var cap := MeshInstance3D.new()
		var cap_sphere := SphereMesh.new()
		cap_sphere.radius = 11.0
		cap_sphere.height = 22.0
		cap.mesh = cap_sphere
		cap.material_override = cap_mat
		cap.scale = Vector3(1, 0.35, 1)
		cap.position = spot + Vector3(0, 10.5, 0)
		add_child(cap)
	for peak in SATELLITE_PEAKS:
		var pos: Vector3 = peak[0]
		var r: float = float(peak[1])
		var flat: float = float(peak[2])
		var y_off: float = -1.5
		var p_scale := Vector3(1, flat, 1)
		var sat := MeshInstance3D.new()
		var s_sphere := SphereMesh.new()
		s_sphere.radius = r
		s_sphere.height = r * 1.4
		sat.mesh = s_sphere
		sat.material_override = rock_mat2
		sat.scale = p_scale
		sat.position = pos + Vector3(0, y_off, 0)
		add_child(sat)
		_add_ellipsoid_collider(pos, r, p_scale, y_off)
	var outcrop_mat := _mat(Color(0.52, 0.48, 0.42))
	for spot in CLIFF_SPOTS:
		for i in range(6):
			var angle: float = TAU * float(i) / 6.0 + _rng.randf_range(-0.3, 0.3)
			var dist: float = _rng.randf_range(40.0, 48.0)
			var bpos := Vector3(spot.x + cos(angle) * dist, 0, spot.z + sin(angle) * dist)
			_add_boulder(bpos, _rng.randf_range(2.0, 4.5), outcrop_mat, true)
		for i in range(8):
			var angle2: float = TAU * float(i) / 8.0 + _rng.randf_range(-0.2, 0.2)
			var dist2: float = _rng.randf_range(38.0, 46.0)
			_add_boulder(Vector3(spot.x + cos(angle2) * dist2, 0, spot.z + sin(angle2) * dist2), _rng.randf_range(0.5, 1.0), outcrop_mat, false)


func _build_houses() -> void:
	for spot in HOUSE_SPOTS:
		_build_house(spot[0], spot[1], spot[2], spot[3], spot[4])


func _build_cover() -> void:
	# Rock formations: clusters of 3–5 boulders plus scattered
	# singles — real solid cover with colliders.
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
		var x: float = _rng.randf_range(-160.0, 160.0)
		var z: float = _rng.randf_range(-160.0, 160.0)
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
		var x: float = _rng.randf_range(-160.0, 160.0)
		var z: float = _rng.randf_range(-160.0, 160.0)
		if not _is_clear(x, z, 2.0):
			continue
		var crate: StaticBody3D = load("res://scripts/breakable.gd").new()
		crate.position = Vector3(x, 0.6, z)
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
		var x: float = _rng.randf_range(-160.0, 160.0)
		var z: float = _rng.randf_range(-160.0, 160.0)
		if not _is_clear(x, z, 2.0):
			continue
		var barrel: StaticBody3D = load("res://scripts/breakable.gd").new()
		barrel.position = Vector3(x, 0.55, z)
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
	# 60 coastal shrubs: 42 low visual shrubs and 18 large ones
	# with a real collider (crouch-height cover), varied tone /
	# scale / squash, rejection-sampled like the palms.
	var bush_mats: Array[Material] = [
		_mat(Color(0.3, 0.52, 0.22)), _mat(Color(0.4, 0.55, 0.24)),
		_mat(Color(0.45, 0.5, 0.28)), _mat(Color(0.35, 0.48, 0.22)),
	]
	var placed: Array[Vector2] = []
	var count: int = 0
	var tries: int = 0
	while count < 60 and tries < 2000:
		tries += 1
		var x: float = _rng.randf_range(-180.0, 155.0)
		var z: float = _rng.randf_range(-180.0, 180.0)
		if not _is_clear(x, z, 1.5):
			continue
		if not _far_enough(placed, x, z, 3.5):
			continue
		placed.append(Vector2(x, z))
		var big: bool = count % 10 < 3
		var r: float = _rng.randf_range(0.9, 1.4) if big else _rng.randf_range(0.4, 0.8)
		var b_scale := Vector3(_rng.randf_range(1.0, 1.4), _rng.randf_range(0.5, 0.7), _rng.randf_range(1.0, 1.4))
		var y_off: float = r * b_scale.y * 0.45
		var bush := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = r
		sphere.height = r * 2.0
		bush.mesh = sphere
		bush.material_override = bush_mats[_rng.randi_range(0, bush_mats.size() - 1)]
		bush.scale = b_scale
		bush.rotation.y = _rng.randf_range(0.0, TAU)
		bush.position = Vector3(x, y_off, z)
		add_child(bush)
		if big:
			_add_ellipsoid_collider(Vector3(x, 0, z), r, b_scale, y_off, bush.rotation.y)
		count += 1


func _build_loot() -> void:
	# Total loot points: 22 inside houses (2 each: 10 village
	# houses + the lighthouse keeper's hut) + 10 field caches = 32.
	for spot in FIELD_LOOT_SPOTS:
		loot_points.append(spot)
	var types: Array[String] = [
		"weapon_rifle", "weapon_shotgun", "weapon_smg", "rifle_ammo",
		"pistol_ammo", "shotgun_ammo", "smg_ammo", "health", "armour", "grenade",
	]
	for i in range(loot_points.size()):
		var pickup: Node3D = PickupScript.new()
		var p_type: String = types[i % types.size()]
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
	for i in range(16):
		var angle: float = TAU * float(i) / 16.0
		var r: float = 60.0 + float(i % 4) * 30.0
		spawn_points.append(Vector3(cos(angle) * r, 1.0, sin(angle) * r))
	# A few spawns near the fishing village for faster action.
	spawn_points.append(Vector3(110, 1.0, -20))
	spawn_points.append(Vector3(-52, 1.0, -50))
	spawn_points.append(Vector3(0, 1.0, 60))
