class_name WorldForge
extends Node3D
## WorldForge — seeded procedural world generation for Battle
## Royale "Desert Storm" (Godot 4.7.2). Original design only:
## no PUBG / Free Fire / CoD / Battlefield maps, art or code.
##
## WHAT THIS IS
##   A generator + data system for a MUCH bigger map than Dust
##   Valley (400x400 m, play radius 180 m). WorldForge builds a
##   1600x1600 m world (play radius 720 m, 16x the area) from a
##   single integer seed: the same seed reproduces the exact same
##   layout (houses, roads, rivers, caves, loot, spawns) every
##   time, so matches are fair and shareable by seed.
##   generate(seed) produces the layout data + fills a LootAtlas;
##   build_into(parent, quality) instantiates the nodes.
##
## WHAT THIS IS NOT (honest scope)
##   This file does NOT wire itself into map.gd / world.gd /
##   minimap.gd. The integration specialist does that later
##   using the exact integration lines in the "INTEGRATION"
##   section at the bottom of this file. Until then the huge
##   world is NOT playable in-game. No live phone test ran.
##
## PERFORMANCE — THE HONEST BUDGET
##   A thousand individual nodes kill a mid-range phone, so:
##   * Repeated props (trees, bushes, rocks, grass, cacti) are
##     MultiMeshInstance3D, chunked into 4x4 sectors (400 m each)
##     so whole sectors are distance-culled by Godot's
##     visibility ranges. ~36,000 instances, ~90 MultiMesh nodes,
##     ~25-40 draw calls for ALL props in view.
##   * Trees have a NEAR mesh (full detail, 0..cull m) and a FAR
##     mesh (one low-poly blob, cull..900 m) — real per-instance
##     LOD via visibility_range_begin/end on the two MultiMesh
##     nodes. Grass exists only in the near band.
##   * Each house is ONE merged ArrayMesh (all walls/roof/floor/
##     windows baked into a single vertex-coloured surface = 1
##     draw call) + ONE StaticBody3D whose collision shapes share
##     a single unit BoxShape3D resource. Interior furniture is
##     separate small meshes hidden beyond 120-300 m (quality
##     dependent), so far houses cost 1 draw call each.
##   * Shared materials/meshes everywhere; no per-house textures.
##   * Quality tiers (Low/Medium/High) change RENDERING only —
##     never the layout. Same seed = same layout on every phone,
##     which is required for fair LAN play. Tiers lower
##     MultiMesh.visible_instance_count, cull distances and
##     detail ranges (see BUDGETS below).
##   * THE HOUSE NUMBER IS BUDGET-DRIVEN, NOT ASPIRATIONAL.
##     120 enterable houses is what the budget supports:
##     120 x ~8 live nodes = ~960 nodes, 120 draw calls. 500
##     houses would be ~4,000 nodes + ~500 draw calls for houses
##     alone and would not hold 30 fps on a Redmi 13C-class
##     phone next to everything else. The generator caps houses
##     at HOUSE_BUDGET_MAX = 150. The "thousands of objects"
##     vision is delivered as thousands of INSTANCED props
##     (36k instances) + 120 real houses + 8 caves + 12 ruins +
##     8 mountains — instanced counts and live nodes are counted
##     separately everywhere in this file, never conflated.
##   * Draw-call / node numbers below are COMPUTED from the
##     built tree by build_into() (counted surfaces + nodes),
##     not measured on a device. No profiler or phone test ran;
##     the numbers are an estimate to be confirmed by the
##     Android performance pass.
##
## LAYOUT (seeded, all original geography)
##   River north-south on the east edge (x 640..680, like Dust
##   Valley's river, scaled up), 2 lakes, 2 oases, 1 swamp,
##   ring road + 2 arterials + 2 spurs + 4 dirt tracks, 3
##   bridges over the river, 6 rim mountains + 2 interior
##   mesas + satellites, 6 towns (17 houses each) + 18
##   scattered houses, 8 enterable caves (grottoes with loot
##   inside), 12 ruins, 4 fast-travel / vehicle hubs.
##   Loot fairness: the map is split into 8x8 sectors (200 m);
##   after placement every sector is topped up to >= 6 loot
##   records, so there are no dead zones and no super-spot.
##
## MOVEMENT ACROSS THE HUGE WORLD (design, for integration)
##   On foot: walk ~6 m/s, sprint ~9 m/s (player.gd values) —
##   crossing 1600 m takes ~3 min sprinting, ~4.5 min walking.
##   That is too slow alone, so the map is traversable by:
##   * Vehicles: 12 car spawns, ~25 m/s on roads -> a full
##     crossing in ~65 s. 2 cars sit at each fast-travel hub.
##   * Fast travel: 4 hubs (see FAST_TRAVEL_HUBS). Design:
##     stand at a hub, hold interact 8 s (channel, broken by
##     damage), pick a destination hub, 60 s cooldown, disabled
##     in the last 2 zone phases. This is DESIGN ONLY — no
##     fast-travel code exists yet; the integration step builds
##     it from the hub data get_fast_travel_hubs() returns.
##   * Plane: longer flight (see PLANE_* constants) so the
##     drop covers the bigger map.
##   * Zone: scaled phases (see ZONE_PHASES_BIG etc.) with
##     longer waits so players can cross the map between
##     shrinks; match target ~12-15 min.
##
## MINIMAP (data contract, for integration — minimap.gd is NOT
## edited here): get_minimap_data() returns world bounds, house
## footprints, road polylines, river/lakes, bridges, caves,
## hubs and loot markers. Discovered stashes show as gold
## diamonds; undiscovered stashes are NEVER in the data;
## buried stashes are never shown to anyone but their owner.

const LootAtlasScript := preload("res://scripts/loot_atlas.gd")

# ------------------------------------------------------------------
# World size
# ------------------------------------------------------------------
const WORLD_SIZE := 1600.0
const WORLD_HALF := 800.0
const PLAY_RADIUS := 720.0
const DEFAULT_SEED := 20261202

# ------------------------------------------------------------------
# Performance budgets (rendering only — layout is identical on
# every tier). instance counts are the MultiMesh
# visible_instance_count caps; cull distances are the
# visibility_range_end metres for prop chunks; detail_range is
# how far house interior furniture stays visible.
# ------------------------------------------------------------------
const BUDGETS := {
	"Low": {
		"trees": 2500, "bushes": 800, "rocks": 500, "grass": 4000, "cacti": 150,
		"prop_cull_m": 350.0, "grass_cull_m": 150.0, "detail_range_m": 120.0,
		"note": "Low: shadows off + MSAA off + viewport 0.75 (settings.gd).",
	},
	"Medium": {
		"trees": 4500, "bushes": 1500, "rocks": 900, "grass": 12000, "cacti": 300,
		"prop_cull_m": 500.0, "grass_cull_m": 250.0, "detail_range_m": 200.0,
		"note": "Medium: default tier.",
	},
	"High": {
		"trees": 6000, "bushes": 2500, "rocks": 1400, "grass": 20000, "cacti": 300,
		"prop_cull_m": 700.0, "grass_cull_m": 350.0, "detail_range_m": 300.0,
		"note": "High: full instance counts.",
	},
}

# Full generated counts (the High tier shows all of them).
const TREE_TARGET := 6000
const BUSH_TARGET := 2500
const ROCK_TARGET := 1400
const GRASS_TARGET := 20000
const CACTUS_TARGET := 300
const LARGE_BOULDER_COUNT := 120 # rocks >= 1.0 m radius: real nodes + colliders (cover)

# Houses: budget-capped (see header). 6 towns x 17 + 18 scattered.
const HOUSE_TARGET := 120
const HOUSE_BUDGET_MAX := 150
const TOWN_COUNT := 6
const TOWN_HOUSES := 17
const SCATTERED_HOUSES := 18
const CIVILIAN_HOUSE_COUNT := 24 # 4 per town, spread out

const CAVE_COUNT := 8
const RUIN_COUNT := 12
const MOUNTAIN_COUNT := 8 # 6 rim + 2 interior mesas
const BRIDGE_COUNT := 3
const FIELD_CACHE_TARGET := 80
const BURIED_STASH_COUNT := 24
const PLANE_CRASH_SITES := 3
const VEHICLE_SPAWN_COUNT := 12
const TANK_SPAWN_COUNT := 6
const SPAWN_POINT_COUNT := 24
const SECTOR_SIZE := 200.0
const MIN_LOOT_PER_SECTOR := 6
const SECTOR_GRID := 8

# ------------------------------------------------------------------
# Geography (static consts so pick_zone_center() can use them
# without an instance). All positions in metres, origin = map
# centre, +X east, +Z south.
# ------------------------------------------------------------------
const RIVER_MIN_X := 640.0
const RIVER_MAX_X := 680.0
const LAKES: Array = [
	[Vector3(-450, 0, 250), 55.0],
	[Vector3(350, 0, -500), 45.0],
]
const OASES: Array = [
	[Vector3(-200, 0, -450), 20.0],
	[Vector3(500, 0, 450), 18.0],
]
const SWAMPS: Array = [
	[Vector3(-620, 0, 150), 45.0],
]
# Roads as waypoint polylines: {"points": [...], "width": f}.
# Ring road (rectangle at +-520), N-S arterial x=-120, E-W
# arterial z=80, 2 spurs to the river bridges, 4 dirt tracks.
const ROADS: Array = [
	{"points": [Vector3(-520, 0, -520), Vector3(520, 0, -520), Vector3(520, 0, 520), Vector3(-520, 0, 520), Vector3(-520, 0, -520)], "width": 8.0},
	{"points": [Vector3(-120, 0, -780), Vector3(-120, 0, 780)], "width": 8.0},
	{"points": [Vector3(-780, 0, 80), Vector3(780, 0, 80)], "width": 8.0},
	{"points": [Vector3(520, 0, -350), Vector3(660, 0, -350)], "width": 8.0},
	{"points": [Vector3(520, 0, 450), Vector3(660, 0, 450)], "width": 8.0},
	{"points": [Vector3(-350, 0, -300), Vector3(-100, 0, -280), Vector3(100, 0, -260), Vector3(250, 0, -250)], "width": 4.5},
	{"points": [Vector3(-100, 0, 200), Vector3(0, 0, 350), Vector3(150, 0, 550)], "width": 4.5},
	{"points": [Vector3(450, 0, 150), Vector3(550, 0, 120), Vector3(660, 0, 80)], "width": 4.5},
	{"points": [Vector3(-500, 0, 500), Vector3(-300, 0, 350), Vector3(-100, 0, 200)], "width": 4.5},
]
const BRIDGES: Array = [
	[Vector3(660, 0, 80), 0.0],
	[Vector3(660, 0, -350), 0.0],
	[Vector3(660, 0, 450), 0.0],
]
const MOUNTAINS: Array = [
	[Vector3(-700, 0, -650), 70.0],
	[Vector3(650, 0, -700), 75.0],
	[Vector3(-750, 0, 300), 65.0],
	[Vector3(700, 0, 550), 70.0],
	[Vector3(-300, 0, 750), 60.0],
	[Vector3(250, 0, -750), 65.0],
	[Vector3(-550, 0, -100), 55.0], # interior mesas (climbable obstacles)
	[Vector3(550, 0, -450), 50.0],
]
const TOWNS: Array = [
	{"name": "Old Town", "centre": Vector3(-350, 0, -300)},
	{"name": "Central Wells", "centre": Vector3(-100, 0, 200)},
	{"name": "East Market", "centre": Vector3(250, 0, -250)},
	{"name": "North Gate", "centre": Vector3(450, 0, 150)},
	{"name": "South Dunes", "centre": Vector3(-500, 0, 500)},
	{"name": "South Oasis", "centre": Vector3(150, 0, 550)},
]
# Fast-travel / vehicle hubs: one per town for the first four
# towns (the other two towns are reached by road / vehicle).
const FAST_TRAVEL_HUBS: Array = [
	{"label": "Old Town Hub", "pos": Vector3(-350, 0, -300)},
	{"label": "Central Wells Hub", "pos": Vector3(-100, 0, 200)},
	{"label": "East Market Hub", "pos": Vector3(250, 0, -250)},
	{"label": "South Oasis Hub", "pos": Vector3(150, 0, 550)},
]

# ------------------------------------------------------------------
# Zone scaling for the bigger map (data for world.gd — see
# INTEGRATION at the bottom). 8 phases, starting circle 780 m
# (covers the 720 m play radius with margin), ending at 12 m.
# Waits/shrinks are per-phase arrays; world.gd must index them
# by zone_phase instead of its single PHASE_WAIT / PHASE_SHRINK.
# ------------------------------------------------------------------
const ZONE_PHASES_BIG: Array[float] = [780.0, 560.0, 380.0, 240.0, 140.0, 70.0, 30.0, 12.0]
const PHASE_WAIT_BIG: Array[float] = [60.0, 50.0, 45.0, 40.0, 35.0, 30.0, 25.0, 20.0]
const PHASE_SHRINK_BIG: Array[float] = [35.0, 30.0, 25.0, 20.0, 15.0, 12.0, 10.0, 8.0]
const ZONE_START_RADIUS := 790.0
const ZONE_DPS_BASE := 5.0 # + 2 per phase, same formula as world.gd

# Plane for the bigger map: diagonal flight across the whole
# 1600 m map at 45 m/s for 40 s (1800 m of travel).
const PLANE_START_BIG := Vector3(-850, 140, -850)
const PLANE_DIR_BIG := Vector3(0.7071, 0, 0.7071)
const PLANE_SPEED_BIG := 45.0
const PLANE_DURATION_BIG := 40.0

# House palettes (wall / roof colour pairs, original desert palette).
const WALL_COLORS: Array[Color] = [
	Color(0.85, 0.75, 0.6), Color(0.8, 0.7, 0.55), Color(0.9, 0.8, 0.65),
	Color(0.75, 0.65, 0.5), Color(0.85, 0.8, 0.7),
]
const ROOF_COLORS: Array[Color] = [
	Color(0.6, 0.25, 0.2), Color(0.25, 0.35, 0.55), Color(0.55, 0.4, 0.2),
	Color(0.3, 0.45, 0.3),
]
const LEAF_COLORS: Array[Color] = [
	Color(0.25, 0.5, 0.2), Color(0.35, 0.55, 0.22),
	Color(0.3, 0.48, 0.18), Color(0.45, 0.52, 0.22),
]
const BUSH_COLORS: Array[Color] = [
	Color(0.3, 0.5, 0.2), Color(0.4, 0.52, 0.22),
	Color(0.45, 0.48, 0.25), Color(0.35, 0.45, 0.2),
]

# Loot type cycle used for house / cache contents (matches
# pickup.gd types, plus the two atlas-only kinds the
# integration step must add visuals for: water_bottle, money).
const LOOT_TYPES: Array[String] = [
	"weapon_rifle", "weapon_shotgun", "weapon_smg", "rifle_ammo",
	"pistol_ammo", "shotgun_ammo", "smg_ammo", "health", "armour",
	"grenade", "water_bottle", "money",
]

var seed_value: int = DEFAULT_SEED
var quality: String = "Medium"
var atlas: LootAtlas = null

# Generated layout data (filled by generate()).
var houses: Array = []
var caves: Array = []
var ruins: Array = []
var tree_transforms: Array = [] # {xform, color, variant}
var bush_transforms: Array = []
var rock_transforms: Array = []
var grass_transforms: Array = []
var cactus_transforms: Array = []
var large_boulders: Array = []
var spawn_points: Array[Vector3] = []
var vehicle_spawns: Array[Vector3] = []
var tank_spawns: Array[Vector3] = []
var plane_crash_sites: Array[Vector3] = []
var summary: Dictionary = {}

var _rng := RandomNumberGenerator.new()
var _block_hash: Dictionary = {}
var _sep_hash: Dictionary = {}
var _house_circles: Array = [] # {pos: Vector2, r: float}
var _built_multimeshes: Array = [] # {node, kind}
var _built_detail_meshes: Array = [] # furniture meshes (LOD range)
var _vertex_mat: StandardMaterial3D = null
var _unit_box_shape: BoxShape3D = null

# ------------------------------------------------------------------
# Spatial hash helpers (placement only — never shipped as nodes)
# ------------------------------------------------------------------
const _HASH_CELL := 20.0


func _hash_key(x: float, z: float, cell: float) -> Vector2i:
	return Vector2i(int(floor(x / cell)), int(floor(z / cell)))


func _hash_insert(hash: Dictionary, cell: float, x: float, z: float, radius: float) -> void:
	var k: Vector2i = _hash_key(x, z, cell)
	if not hash.has(k):
		hash[k] = []
	(hash[k] as Array).append(Vector3(x, z, radius))


func _hash_has_near(hash: Dictionary, cell: float, x: float, z: float, dist: float) -> bool:
	var r: int = int(ceil(dist / cell)) + 1
	var cx: int = int(floor(x / cell))
	var cz: int = int(floor(z / cell))
	for gx in range(cx - r, cx + r + 1):
		for gz in range(cz - r, cz + r + 1):
			var arr: Array = hash.get(Vector2i(gx, gz), [])
			for b in arr:
				var bv: Vector3 = b
				if Vector2(x - bv.x, z - bv.z).length() < dist + bv.z:
					return true
	return false


func _point_segment_dist_2d(px: float, pz: float, ax: float, az: float, bx: float, bz: float) -> float:
	var dx: float = bx - ax
	var dz: float = bz - az
	var len2: float = dx * dx + dz * dz
	if len2 <= 0.0001:
		return Vector2(px - ax, pz - az).length()
	var t: float = clampf(((px - ax) * dx + (pz - az) * dz) / len2, 0.0, 1.0)
	return Vector2(px - (ax + t * dx), pz - (az + t * dz)).length()


func _on_road(x: float, z: float, margin: float) -> bool:
	for road in ROADS:
		var pts: Array = road["points"]
		var w: float = float(road["width"])
		for i in range(pts.size() - 1):
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			if _point_segment_dist_2d(x, z, a.x, a.z, b.x, b.z) < w * 0.5 + margin:
				return true
	return false


func _in_water(x: float, z: float, margin: float) -> bool:
	if x > RIVER_MIN_X - margin and x < RIVER_MAX_X + margin:
		return true
	for water in LAKES:
		if Vector2(x - (water[0] as Vector3).x, z - (water[0] as Vector3).z).length() < float(water[1]) + margin:
			return true
	for water in OASES:
		if Vector2(x - (water[0] as Vector3).x, z - (water[0] as Vector3).z).length() < float(water[1]) + margin:
			return true
	for water in SWAMPS:
		if Vector2(x - (water[0] as Vector3).x, z - (water[0] as Vector3).z).length() < float(water[1]) + margin:
			return true
	return false


func _is_clear(x: float, z: float, margin: float) -> bool:
	# Inside the playable disc, off water / roads / mountains /
	# houses / caves / ruins (all of which live in _block_hash).
	if Vector2(x, z).length() > PLAY_RADIUS:
		return false
	if _in_water(x, z, margin):
		return false
	if _on_road(x, z, margin):
		return false
	if _hash_has_near(_block_hash, _HASH_CELL, x, z, margin):
		return false
	return true


func _register_blocker(x: float, z: float, radius: float) -> void:
	_hash_insert(_block_hash, _HASH_CELL, x, z, radius)


# ------------------------------------------------------------------
# Generation
# ------------------------------------------------------------------
func generate(p_seed: int = DEFAULT_SEED, p_quality: String = "Medium") -> Dictionary:
	var t0: int = Time.get_ticks_msec()
	seed_value = p_seed
	quality = p_quality
	_rng.seed = p_seed
	atlas = LootAtlas.new()
	houses.clear()
	caves.clear()
	ruins.clear()
	tree_transforms.clear()
	bush_transforms.clear()
	rock_transforms.clear()
	grass_transforms.clear()
	cactus_transforms.clear()
	large_boulders.clear()
	spawn_points.clear()
	vehicle_spawns.clear()
	tank_spawns.clear()
	plane_crash_sites.clear()
	_block_hash.clear()
	_sep_hash.clear()
	_house_circles.clear()
	_built_multimeshes.clear()
	_built_detail_meshes.clear()
	# Static blockers first: mountains, lakes/oases/swamp edges.
	for m in MOUNTAINS:
		_register_blocker((m[0] as Vector3).x, (m[0] as Vector3).z, float(m[1]) + 6.0)
	for water in LAKES:
		_register_blocker((water[0] as Vector3).x, (water[0] as Vector3).z, float(water[1]) + 4.0)
	for water in OASES:
		_register_blocker((water[0] as Vector3).x, (water[0] as Vector3).z, float(water[1]) + 2.0)
	for water in SWAMPS:
		_register_blocker((water[0] as Vector3).x, (water[0] as Vector3).z, float(water[1]) + 2.0)
	_place_houses()
	_place_caves_and_ruins()
	_place_props()
	_place_loot_and_spawns()
	_enforce_loot_fairness()
	summary = _build_summary(Time.get_ticks_msec() - t0)
	return summary


func _build_summary(gen_ms: int) -> Dictionary:
	var counts: Dictionary = atlas.count_by_kind()
	var loot_total: int = 0
	for k in counts:
		if String(k) != LootAtlas.KIND_VEHICLE_SPAWN and String(k) != LootAtlas.KIND_TANK_SPAWN:
			loot_total += int(counts[k])
	var sector: Dictionary = atlas.sector_stats(SECTOR_SIZE, WORLD_HALF)
	return {
		"seed": seed_value,
		"world_size": WORLD_SIZE,
		"half_size": WORLD_HALF,
		"play_radius": PLAY_RADIUS,
		"generation_ms": gen_ms,
		"counts": {
			"houses": houses.size(),
			"trees": tree_transforms.size(),
			"bushes": bush_transforms.size(),
			"rocks": rock_transforms.size(),
			"large_boulders": large_boulders.size(),
			"grass": grass_transforms.size(),
			"cacti": cactus_transforms.size(),
			"water_bodies": 1 + LAKES.size() + OASES.size() + SWAMPS.size(),
			"roads": ROADS.size(),
			"bridges": BRIDGES.size(),
			"caves": caves.size(),
			"ruins": ruins.size(),
			"mountains": MOUNTAINS.size(),
			"spawn_points": spawn_points.size(),
			"vehicle_spawns": vehicle_spawns.size(),
			"tank_spawns": tank_spawns.size(),
			"plane_crash_sites": plane_crash_sites.size(),
			"fast_travel_hubs": FAST_TRAVEL_HUBS.size(),
			"civilian_houses": CIVILIAN_HOUSE_COUNT,
			"loot_total": loot_total,
			"loot_by_kind": counts,
			"buried_stashes": int(counts.get(LootAtlas.KIND_BURIED_STASH, 0)),
		},
		"sector_loot": {"min": sector["min"], "max": sector["max"], "mean": sector["mean"]},
		"checksum": _checksum(),
		"budget": BUDGETS[quality] if BUDGETS.has(quality) else BUDGETS["Medium"],
	}


## Deterministic checksum over the layout: two runs with the
## same seed must produce the identical checksum.
func _checksum() -> int:
	var s: int = 0
	for h in houses:
		var p: Vector3 = h["pos"]
		s = (s + int(p.x * 100.0) * 31 + int(p.z * 100.0) * 17 + int(h["template"]) * 7) % 1000000007
	for i in range(mini(500, tree_transforms.size())):
		var t: Transform3D = tree_transforms[i]["xform"]
		s = (s + int(t.origin.x * 10.0) + int(t.origin.z * 10.0)) % 1000000007
	s = (s + atlas.total_count() * 13 + spawn_points.size() * 29) % 1000000007
	return s


# ------------------------------------------------------------------
# Houses — 5 layout templates, never one house copied 500 times
# ------------------------------------------------------------------
func _place_houses() -> void:
	var idx: int = 0
	for town in TOWNS:
		var centre: Vector3 = town["centre"]
		var town_rot: float = _rng.randf_range(0.0, TAU)
		for i in range(TOWN_HOUSES):
			# Ring-ish cluster around the town centre: radius
			# grows with i so houses do not stack on each other.
			var placed: bool = false
			for attempt in range(24):
				var ang: float = town_rot + TAU * float(i) / float(TOWN_HOUSES) + _rng.randf_range(-0.35, 0.35)
				var rad: float = _rng.randf_range(12.0, 42.0)
				var x: float = centre.x + cos(ang) * rad
				var z: float = centre.z + sin(ang) * rad
				if _try_place_house(x, z, idx, String(town["name"])):
					idx += 1
					placed = true
					break
			if not placed:
				push_warning("WorldForge: could not place town house %d in %s" % [i, String(town["name"])])
	# Scattered lone houses across the map.
	var scattered: int = 0
	var tries: int = 0
	while scattered < SCATTERED_HOUSES and tries < 800:
		tries += 1
		var x: float = _rng.randf_range(-PLAY_RADIUS, PLAY_RADIUS)
		var z: float = _rng.randf_range(-PLAY_RADIUS, PLAY_RADIUS)
		if _try_place_house(x, z, idx, "wild"):
			idx += 1
			scattered += 1
	# Mark civilian houses: 4 per town, spread across towns.
	var per_town: Dictionary = {}
	for h in houses:
		var t: String = String(h["town"])
		per_town[t] = int(per_town.get(t, 0))
	var civ_left: int = CIVILIAN_HOUSE_COUNT
	for h in houses:
		if civ_left <= 0:
			break
		var t: String = String(h["town"])
		if t != "wild" and int(per_town.get(t, 0)) < 4:
			h["civilian"] = true
			per_town[t] = int(per_town[t]) + 1
			civ_left -= 1
			atlas.register_stash(LootAtlas.KIND_CIVILIAN_HOUSE, h["door_pos"],
				{"type": "civilian_house", "loot": "random"},
				{"label": "Civilian house (%s)" % t, "house_id": String(h["id"])})
	if civ_left > 0:
		push_warning("WorldForge: only placed %d civilian houses" % (CIVILIAN_HOUSE_COUNT - civ_left))


func _try_place_house(x: float, z: float, idx: int, town: String) -> bool:
	if not _is_clear(x, z, 9.0):
		return false
	if _hash_has_near(_sep_hash, 10.0, x, z, 14.0):
		return false
	var template: int = _rng.randi_range(0, 4)
	var dims: Vector2 = _house_dims(template)
	var rot_y: float = _rng.randf_range(0.0, TAU)
	var wall_col: Color = WALL_COLORS[_rng.randi_range(0, WALL_COLORS.size() - 1)]
	var roof_col: Color = ROOF_COLORS[_rng.randi_range(0, ROOF_COLORS.size() - 1)]
	var jitter: float = _rng.randf_range(-0.04, 0.04)
	wall_col = Color(clampf(wall_col.r + jitter, 0.0, 1.0), clampf(wall_col.g + jitter, 0.0, 1.0), clampf(wall_col.b + jitter, 0.0, 1.0))
	var pos := Vector3(x, 0, z)
	var door_local: Vector3 = _house_door_local(template)
	var door_world: Vector3 = pos + Vector3(door_local.x, 0, door_local.z).rotated(Vector3.UP, rot_y)
	var loot_local: Array = _house_loot_local(template)
	var loot_world: Array[Vector3] = []
	for lp in loot_local:
		var l: Vector3 = lp
		loot_world.append(pos + Vector3(l.x, l.y, l.z).rotated(Vector3.UP, rot_y))
	var rec: Dictionary = {
		"id": "H-%03d" % idx,
		"template": template,
		"pos": pos,
		"rot_y": rot_y,
		"w": dims.x,
		"d": dims.y,
		"wall_color": wall_col,
		"roof_color": roof_col,
		"door_pos": door_world,
		"door_yaw": rot_y,
		"loot_points": loot_world,
		"civilian": false,
		"town": town,
	}
	houses.append(rec)
	_hash_insert(_sep_hash, 10.0, x, z, 7.0)
	_register_blocker(x, z, maxf(dims.x, dims.y) * 0.5 + 3.0)
	_house_circles.append({"pos": Vector2(x, z), "r": maxf(dims.x, dims.y) * 0.5 + 1.0})
	# Interior loot (2 per house on average, 1-3 by template).
	for i in range(loot_world.size()):
		var ltype: String = LOOT_TYPES[_rng.randi_range(0, LOOT_TYPES.size() - 1)]
		atlas.register_stash(_loot_kind_for(ltype), loot_world[i],
			_loot_contents(ltype),
			{"label": "House loot", "house_id": String(rec["id"])})
	return true


func _house_dims(template: int) -> Vector2:
	match template:
		0:
			return Vector2(10, 8) # courtyard
		1:
			return Vector2(12, 6) # longhouse
		2:
			return Vector2(7, 7) # tower
		3:
			return Vector2(13, 10) # compound
		_:
			return Vector2(6, 5) # hut


func _house_door_local(template: int) -> Vector3:
	match template:
		1:
			return Vector3(6.6, 0, 0) # longhouse: door on +X end
		_:
			var d: Vector2 = _house_dims(template)
			return Vector3(0, 0, d.y * 0.5 + 0.6) # door on +Z face


func _house_loot_local(template: int) -> Array:
	match template:
		0:
			return [Vector3(2.5, 0.6, 2), Vector3(-2.5, 0.6, 2)]
		1:
			return [Vector3(-3, 0.6, 0), Vector3(3, 0.6, 0)]
		2:
			return [Vector3(1.5, 0.6, 1.5), Vector3(-1.5, 0.6, -1.5)]
		3:
			return [Vector3(-4, 0.6, 2), Vector3(-4, 0.6, -2), Vector3(4, 0.6, 0)]
		_:
			return [Vector3(1, 0.6, 1)]


func _loot_kind_for(loot_type: String) -> String:
	if loot_type.begins_with("weapon"):
		return LootAtlas.KIND_WEAPON
	if loot_type.ends_with("_ammo"):
		return LootAtlas.KIND_AMMO
	if loot_type == "health":
		return LootAtlas.KIND_HEALTH
	if loot_type == "armour":
		return LootAtlas.KIND_ARMOUR
	if loot_type == "grenade":
		return LootAtlas.KIND_GRENADE
	if loot_type == "water_bottle":
		return LootAtlas.KIND_WATER
	return LootAtlas.KIND_MONEY


func _loot_contents(loot_type: String) -> Dictionary:
	match loot_type:
		"health":
			return {"type": loot_type, "amount": 50}
		"armour":
			return {"type": loot_type, "amount": 50}
		"grenade":
			return {"type": loot_type, "amount": 1}
		"water_bottle":
			return {"type": loot_type, "amount": 1, "restore_health": 15, "restore_stamina": 40}
		"money":
			return {"type": loot_type, "amount": _rng.randi_range(50, 500)}
		"rifle_ammo", "pistol_ammo", "shotgun_ammo", "smg_ammo":
			return {"type": loot_type, "amount": 30}
		_:
			return {"type": loot_type, "amount": 1}
