extends Node
class_name TreasureMap
## Treasure map — the "map" help reward. Holds the markers a
## helped civilian reveals: weapon caches, car locations and
## HEAVY-VEHICLE (tank) spawn points.
##
## TANK DECISION (honest): there is NO drivable tank in this
## build. vehicle.gd is a read-only car controller, no tank .glb
## exists, and faking a tank with a car mesh would break the
## quality bar. Tank entries here are therefore marked
## kind == "tank" with drivable == false: they are heavy-vehicle
## spawn points the integration / vehicle step can spawn a real
## tank at later. The minimap hook must draw them as a distinct
## "heavy vehicle here" marker, never as a drivable tank.
##
## Marker dict (the contract minimap.gd / integration reads via
## get_markers()): {"kind": String, "pos": Vector3,
## "label": String, "drivable": bool, "found": bool}
## kind is one of "weapon" / "car" / "tank" / "character".

const MAX_MARKERS := 5

var markers: Array = []
var revealed: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20261202


## Build the marker set from the live map (never hardcoded
## coordinates): weapon caches from the map's loot_points, cars
## from the live vehicles in group "vehicle", heavy-vehicle
## points derived from the vehicle spots, pushed clear of houses
## and the river. Called once, the first time a map reward is
## granted; later rewards reuse the same revealed map.
func generate_markers(map_node: Node) -> Array:
	if revealed and not markers.is_empty():
		return markers
	markers.clear()
	var loot_points: Array = []
	if map_node != null and map_node.get("loot_points") != null:
		loot_points = map_node.get("loot_points")
	# Weapon caches: 2 loot points, spread apart.
	var used: Array[int] = []
	for i in range(2):
		if loot_points.is_empty():
			break
		var idx: int = _rng.randi_range(0, loot_points.size() - 1)
		var guard: int = 0
		while used.has(idx) and guard < 20:
			idx = _rng.randi_range(0, loot_points.size() - 1)
			guard += 1
		used.append(idx)
		markers.append({
			"kind": "weapon", "pos": loot_points[idx],
			"label": "Weapon cache", "drivable": false, "found": false,
		})
	# Cars: the live vehicles on the map right now.
	for vehicle in get_tree().get_nodes_in_group("vehicle"):
		if vehicle is Node3D and markers.size() < MAX_MARKERS:
			markers.append({
				"kind": "car", "pos": (vehicle as Node3D).global_position,
				"label": "Car", "drivable": true, "found": false,
			})
	# Heavy-vehicle (tank) spawn points: derived from the car
	# positions, offset onto open ground clear of houses/river.
	# These are SPAWN POINTS, not drivable tanks (see header).
	var house_nodes: Array = get_tree().get_nodes_in_group("house")
	for vehicle in get_tree().get_nodes_in_group("vehicle"):
		if not (vehicle is Node3D):
			continue
		if markers.size() >= MAX_MARKERS:
			break
		var base: Vector3 = (vehicle as Node3D).global_position
		var tank_pos := Vector3(base.x + 14.0, 0, base.z + 10.0)
		if tank_pos.x > 150.0 or tank_pos.x < -170.0:
			tank_pos.x = base.x - 14.0
		var clear: bool = true
		for house in house_nodes:
			if house is Node3D and Vector2(tank_pos.x - (house as Node3D).global_position.x, tank_pos.z - (house as Node3D).global_position.z).length() < 8.0:
				clear = false
		if tank_pos.x > 155.0:
			clear = false # river strip
		if clear:
			markers.append({
				"kind": "tank", "pos": tank_pos,
				"label": "Heavy vehicle point (tank spawns here — not drivable yet)",
				"drivable": false, "found": false,
			})
	# Fallback: if there are no vehicles at all, still mark one
	# heavy-vehicle point on open ground near the map centre.
	if markers.is_empty():
		markers.append({
			"kind": "tank", "pos": Vector3(30, 0, -40),
			"label": "Heavy vehicle point (tank spawns here — not drivable yet)",
			"drivable": false, "found": false,
		})
	revealed = true
	return markers


## A helped civilian hands the player this map.
func reveal_for(_civ: Node, map_node: Node) -> Array:
	return generate_markers(map_node)


func get_markers() -> Array:
	return markers.duplicate()


func get_unfound_markers() -> Array:
	var out: Array = []
	for m in markers:
		if not bool(m.get("found", false)):
			out.append(m)
	return out


## Call when the player reaches a marker: it counts as found.
func mark_found_near(pos: Vector3, radius: float = 5.0) -> Dictionary:
	for m in markers:
		if not bool(m.get("found", false)):
			var mpos: Vector3 = m.get("pos", Vector3.ZERO)
			if pos.distance_to(mpos) <= radius:
				m.set("found", true)
				return m
	return {}
