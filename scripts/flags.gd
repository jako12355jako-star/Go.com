extends Node3D
class_name DesertFlags
## INT3b — waving flags: team / country / race flags on poles.
##
## Cloth is a subdivided plane with a vertex-shader wave (wind +
## gusts), NOT a bone chain: a shader wave is cheaper on a phone
## than a skinned cloth sim and reads the same at game distance.
## The pole model is the 3DAssets.dev "Flag Pole" (CC0, 298 tris,
## 7.68 m — see docs/attribution-int3.md); if it is missing the
## pole is built procedurally (cylinder + finial ball) so flags
## never break the build.
##
## Wind: each flag has shader params wind_strength (ambient) and
## gust (impulse, decays in _process). Explosions call
## DesertFlags.apply_gust(center, radius, strength) — every flag
## in the "flags" group gets a gust scaled by distance, so a
## nearby blast visibly whips the cloth.
##
## MAP HOOK (for INT2 / map.gd — this file does NOT edit map.gd):
##   call DesertFlags.spawn_all(parent) once when the map is
##   built; it places poles from default_placements() below.
##   Positions are copied from map.gd HOUSE_SPOTS / VEHICLE_SPOTS
##   (read 2026-12-02) so poles sit beside real houses and at the
##   race/vehicle start, never inside a building or on a road.
##   INT2: if a house spot moves, move the matching entry here.

const FLAG_POLE_GLB := "res://assets/models/vehicles/flag_pole.glb"
const POLE_HEIGHT := 7.68

## [position, team colour, label] — house fronts + vehicle/race
## start + map centre POI. Colours: gold = race/start, teal =
## team A, crimson = team B, white = neutral/POI.
static func default_placements() -> Array:
	return [
		[Vector3(-60, 0, -50), Color(0.85, 0.65, 0.15), "race_start"],
		[Vector3(-20, 0, 60), Color(0.15, 0.55, 0.55), "team_a_house"],
		[Vector3(20, 0, -80), Color(0.65, 0.15, 0.18), "team_b_house"],
		[Vector3(90, 0, 40), Color(0.85, 0.65, 0.15), "gold_house"],
		[Vector3(-40, 0.5, 10), Color(0.85, 0.65, 0.15), "vehicle_spot_1"],
		[Vector3(70, 0.5, -20), Color(0.15, 0.55, 0.55), "vehicle_spot_2"],
		[Vector3(-10, 0.5, 30), Color(0.65, 0.15, 0.18), "vehicle_spot_3"],
		[Vector3(0, 0, -45), Color(0.92, 0.92, 0.92), "centre_poi"],
	]


## Spawn every default flag under parent. Returns the flags.
static func spawn_all(parent: Node) -> Array:
	var out: Array = []
	for entry in default_placements():
		var flag: DesertFlags = create_flag(entry[0], entry[1], String(entry[2]))
		parent.add_child(flag)
		out.append(flag)
	return out


## Build one flag (pole + waving cloth) at a position.
static func create_flag(pos: Vector3, team_color: Color, label: String = "flag") -> DesertFlags:
	var flag := DesertFlags.new()
	flag.name = "Flag_" + label
	flag.position = pos
	flag._team_color = team_color
	return flag


## Explosion gust: every flag in the group gets an impulse that
## falls off with distance. Called by explosion code / tests.
static func apply_gust(center: Vector3, radius: float, strength: float) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for node in tree.get_nodes_in_group("flags"):
		if node is DesertFlags:
			var d: float = (node as Node3D).global_position.distance_to(center)
			if d < radius:
				(node as DesertFlags).add_gust(strength * (1.0 - d / radius))


var _team_color: Color = Color(0.85, 0.65, 0.15)
var _gust: float = 0.0
var _wind_phase: float = 0.0
var _cloth_mat: ShaderMaterial = null
var _cloth: MeshInstance3D = null


func _ready() -> void:
	add_to_group("flags")
	_wind_phase = randf() * TAU
	_build_pole()
	_build_cloth()


func _build_pole() -> void:
	var pole: Node3D = null
	if ResourceLoader.exists(FLAG_POLE_GLB):
		var res: Resource = load(FLAG_POLE_GLB)
		if res is PackedScene:
			pole = (res as PackedScene).instantiate() as Node3D
	if pole != null:
		add_child(pole)
	else:
		# Procedural fallback: grey pole + gold finial ball.
		var mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.06
		cyl.bottom_radius = 0.09
		cyl.height = POLE_HEIGHT
		mesh.mesh = cyl
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.6, 0.62, 0.65)
		mat.metallic = 0.7
		mat.roughness = 0.35
		mesh.material_override = mat
		mesh.position = Vector3(0, POLE_HEIGHT * 0.5, 0)
		add_child(mesh)
		var ball := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.12
		sph.height = 0.24
		ball.mesh = sph
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color(0.85, 0.65, 0.15)
		gold.metallic = 0.8
		gold.roughness = 0.3
		ball.material_override = gold
		ball.position = Vector3(0, POLE_HEIGHT + 0.1, 0)
		add_child(ball)


func _build_cloth() -> void:
	# Cloth hangs from the pole top, flying toward +X when calm.
	# PlaneMesh is XY; rotate to vertical (XZ -> XY) and offset
	# so its left edge sits on the pole.
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.7, 1.0)
	plane.subdivide_width = 12
	plane.subdivide_depth = 8
	_cloth = MeshInstance3D.new()
	_cloth.mesh = plane
	_cloth.rotation_degrees = Vector3(-90, 0, 0) # plane vertical: X stays horizontal (length), Z becomes height
	_cloth.position = Vector3(0.85, POLE_HEIGHT - 0.55, 0)
	_cloth_mat = ShaderMaterial.new()
	_cloth_mat.shader = _flag_shader()
	_cloth_mat.set_shader_parameter("team_color", Vector3(_team_color.r, _team_color.g, _team_color.b))
	_cloth_mat.set_shader_parameter("wind_strength", 1.0)
	_cloth_mat.set_shader_parameter("gust", 0.0)
	_cloth_mat.set_shader_parameter("time_phase", _wind_phase)
	_cloth.material_override = _cloth_mat
	add_child(_cloth)


## Vertex-shader wave: amplitude grows toward the free (far)
## edge (uv.x), two sine waves + a gust term. The cloth is
## double-sided and unshaded-bright so it reads at distance.
static func _flag_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode cull_disabled, unshaded;
uniform vec3 team_color : source_color = vec3(0.85, 0.65, 0.15);
uniform float wind_strength = 1.0;
uniform float gust = 0.0;
uniform float time_phase = 0.0;
void vertex() {
	float edge = UV.x; // 0 at pole, 1 at free edge
	float t = TIME * 3.0 + time_phase;
	float wave = sin(UV.x * 6.0 - t) * 0.5 + sin(UV.x * 11.0 - t * 1.7) * 0.3;
	float amp = (0.06 + edge * 0.22) * wind_strength * (1.0 + gust * 2.5);
	VERTEX.z += wave * amp;
	VERTEX.y += sin(UV.x * 4.0 - t * 0.8) * 0.05 * edge * (1.0 + gust);
}
void fragment() {
	// Team colour, white middle stripe, gold fly edge.
	vec3 col = team_color;
	if (UV.y > 0.36 && UV.y < 0.64) { col = vec3(0.93, 0.93, 0.90); }
	if (UV.x > 0.94) { col = vec3(0.85, 0.65, 0.15); }
	ALBEDO = col;
}
"""
	return s


func add_gust(strength: float) -> void:
	_gust = minf(2.0, _gust + strength)


func _process(delta: float) -> void:
	if _gust > 0.001:
		_gust = move_toward(_gust, 0.0, delta * 0.8)
		if _cloth_mat != null:
			_cloth_mat.set_shader_parameter("gust", _gust)
