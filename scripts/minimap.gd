extends Control
## Minimap: draws the Dust Valley outline, roads, river, houses,
## the safe zone + next zone, and dots for the local player
## (white arrow), teammates (green) and enemies/bots (red).
## Redrawn every frame from world data supplied by world.gd.
## Road / river / house / dirt-track geometry matches
## scripts/map.gd so the minimap reads like the real map: N-S
## road x=-40, E-W road z=30, N-S road x=70 (z -150..70),
## river x=162..188, 12 houses, 3 winding dirt tracks.

var _zone_center: Vector3 = Vector3.ZERO
var _zone_radius: float = 190.0
var _next_radius: float = 180.0
var _local_player: Node = null
const MAP_EXTENT := 200.0 # world units from centre to map edge

# House footprints from map.gd _build_houses() (position + size).
const HOUSE_SPOTS: Array = [
	[Vector3(-60, 0, -50), 8.0, 7.0],
	[Vector3(-45, 0, -50), 7.0, 6.0],
	[Vector3(-60, 0, -35), 7.0, 6.0],
	[Vector3(-20, 0, 60), 9.0, 7.0],
	[Vector3(-5, 0, 60), 7.0, 6.0],
	[Vector3(20, 0, -80), 8.0, 7.0],
	[Vector3(35, 0, -80), 7.0, 6.0],
	[Vector3(90, 0, 40), 8.0, 7.0],
	[Vector3(105, 0, 40), 7.0, 6.0],
	[Vector3(-110, 0, 90), 8.0, 7.0],
	[Vector3(-95, 0, 90), 7.0, 6.0],
	[Vector3(60, 0, -140), 9.0, 8.0],
]

const ROAD_COLOR := Color(0.20, 0.20, 0.23)
const ROAD_DASH_COLOR := Color(0.9, 0.85, 0.6, 0.85)
const TRACK_COLOR := Color(0.55, 0.40, 0.24) # dirt tracks (map.gd: 0.62, 0.48, 0.3), darkened to read on sand

# Winding dirt tracks from map.gd _build_roads_and_river()
# (waypoints + width): town -> east houses, E-W road -> swamp,
# N-S road -> north-west mountain base.
const DIRT_TRACKS: Array = [
	[[Vector3(-48, 0, -38), Vector3(-20, 0, -10), Vector3(10, 0, 5), Vector3(45, 0, 15), Vector3(75, 0, 30)], 5.0],
	[[Vector3(-100, 0, 30), Vector3(-115, 0, 55), Vector3(-110, 0, 80), Vector3(-122, 0, 98)], 4.5],
	[[Vector3(-40, 0, -140), Vector3(-65, 0, -150), Vector3(-88, 0, -142), Vector3(-100, 0, -125)], 4.5],
]
const RIVER_COLOR := Color(0.22, 0.52, 0.82)
const GROUND_COLOR := Color(0.74, 0.60, 0.38, 0.95)
const HOUSE_COLOR := Color(0.35, 0.28, 0.20)
const ZONE_COLOR := Color(0.35, 0.65, 1.0)
const NEXT_ZONE_COLOR := Color(1, 1, 1)


func set_world_data(center: Vector3, radius: float, next_radius: float, local_player: Node) -> void:
	_zone_center = center
	_zone_radius = radius
	_next_radius = next_radius
	_local_player = local_player
	queue_redraw()


func _to_map(world_pos: Vector3) -> Vector2:
	var s: float = size.x / (MAP_EXTENT * 2.0)
	return Vector2(size.x / 2.0 + world_pos.x * s, size.y / 2.0 + world_pos.z * s)


func _scale() -> float:
	return size.x / (MAP_EXTENT * 2.0)


func _draw_road(from_world: Vector3, to_world: Vector3, width_world: float) -> void:
	var a: Vector2 = _to_map(from_world)
	var b: Vector2 = _to_map(to_world)
	draw_line(a, b, ROAD_COLOR, maxf(2.0, width_world * _scale()))
	# Centre dashes so roads read at small size.
	var length: float = a.distance_to(b)
	var dir: Vector2 = (b - a).normalized()
	var dash: float = maxf(6.0, 10.0 * _scale())
	var gap: float = maxf(5.0, 8.0 * _scale())
	var t: float = dash * 0.5
	while t < length:
		var p0: Vector2 = a + dir * t
		var p1: Vector2 = a + dir * minf(t + dash, length)
		draw_line(p0, p1, ROAD_DASH_COLOR, 1.5)
		t += dash + gap


func _draw_dashed_arc(center: Vector2, radius: float, color: Color, width: float) -> void:
	var circumference: float = TAU * radius
	var dash: float = clampf(circumference / 36.0, 4.0, 14.0)
	var gap: float = dash * 0.7
	var angle: float = 0.0
	var step: float = (dash + gap) / radius
	while angle < TAU:
		var a0: float = angle
		var a1: float = minf(angle + dash / radius, TAU)
		draw_arc(center, radius, a0, a1, 24, color, width, true)
		angle += step


func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var s: float = _scale()
	# Frame: dark backing + thin gold border.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.06, 0.85))
	draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color(0.95, 0.8, 0.4, 0.8), false, 2.0)
	# Ground.
	var inner := Rect2(Vector2(3, 3), size - Vector2(6, 6))
	draw_rect(inner, GROUND_COLOR)
	# Faint grid every 50 world units, for distance sense.
	var grid_color := Color(0, 0, 0, 0.07)
	for g in range(-150, 151, 50):
		var gx: float = size.x / 2.0 + float(g) * s
		var gy: float = size.y / 2.0 + float(g) * s
		draw_line(Vector2(gx, 3), Vector2(gx, size.y - 3), grid_color, 1.0)
		draw_line(Vector2(3, gy), Vector2(size.x - 3, gy), grid_color, 1.0)
	# River (east edge, x 162..188) — drawn before roads/zones.
	var river := Rect2(Vector2(size.x / 2.0 + 162.0 * s, 3), Vector2(26.0 * s, size.y - 6))
	draw_rect(river, RIVER_COLOR)
	draw_line(river.position + Vector2(river.size.x * 0.5, 0), river.position + Vector2(river.size.x * 0.5, river.size.y), Color(0.6, 0.8, 1.0, 0.6), 1.5)
	# Roads (match map.gd): N-S x=-40 full, E-W z=30 full,
	# N-S x=70 from z=-150 to z=70.
	_draw_road(Vector3(-40, 0, -200), Vector3(-40, 0, 200), 8.0)
	_draw_road(Vector3(-200, 0, 30), Vector3(200, 0, 30), 8.0)
	_draw_road(Vector3(70, 0, -150), Vector3(70, 0, 70), 8.0)
	# Winding dirt tracks: thin polylines along the real waypoints.
	for track in DIRT_TRACKS:
		var pts := PackedVector2Array()
		for wp in track[0]:
			pts.append(_to_map(wp))
		draw_polyline(pts, TRACK_COLOR, maxf(1.5, float(track[1]) * s))
	# Houses: small dark squares at their real spots.
	for spot in HOUSE_SPOTS:
		var pos: Vector2 = _to_map(spot[0])
		var w: float = maxf(4.0, float(spot[1]) * s)
		var h: float = maxf(4.0, float(spot[2]) * s)
		draw_rect(Rect2(pos - Vector2(w, h) * 0.5, Vector2(w, h)), HOUSE_COLOR)
	# Current safe zone: translucent fill + strong ring.
	var center: Vector2 = _to_map(_zone_center)
	var radius_px: float = _zone_radius * s
	draw_circle(center, radius_px, Color(0.3, 0.6, 1.0, 0.10))
	draw_arc(center, radius_px, 0, TAU, 64, ZONE_COLOR, 3.5, true)
	# Next zone: dashed white ring.
	_draw_dashed_arc(center, _next_radius * s, NEXT_ZONE_COLOR, 2.0)
	# North marker.
	var font: Font = ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(size.x / 2.0 - 5.0, 16.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, Color.WHITE)
	# Player dots.
	var dot: float = clampf(size.x * 0.022, 3.0, 6.0)
	for node in get_tree().get_nodes_in_group("player"):
		if node is Node3D and bool(node.get("alive")):
			var n3d: Node3D = node as Node3D
			var pos: Vector2 = _to_map(n3d.global_position)
			if node == _local_player:
				_draw_player_arrow(pos, n3d.rotation.y, dot * 2.4)
			else:
				var color: Color = Color(0.95, 0.25, 0.2) # enemy / bot
				if _local_player != null and int(node.get("team_id")) != 0 and int(node.get("team_id")) == int(_local_player.get("team_id")):
					color = Color(0.3, 0.9, 0.4) # teammate
				draw_circle(pos, dot, color)
				draw_arc(pos, dot, 0, TAU, 16, Color.WHITE, 1.2, true)


func _draw_player_arrow(pos: Vector2, yaw: float, r: float) -> void:
	# Forward on the map: world -Z rotated by yaw -> (sin, cos) in
	# map space (map +y is world +z, i.e. south).
	var dir := Vector2(-sin(yaw), -cos(yaw))
	var side := Vector2(-dir.y, dir.x)
	var points := PackedVector2Array([
		pos + dir * r,
		pos - dir * r * 0.8 + side * r * 0.7,
		pos - dir * r * 0.4,
		pos - dir * r * 0.8 - side * r * 0.7,
	])
	draw_colored_polygon(points, Color.WHITE)
	draw_polyline(points + PackedVector2Array([points[0]]), Color(0.1, 0.1, 0.1), 1.5)
