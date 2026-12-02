extends Node
class_name CaveSystem
## Small enterable caves in the mountains, with loot inside — P5
## (Wave 3, 2026-12-02). Original system, no copied assets.
##
## PLACEMENT (data only — INT2 wires it into the terrain):
## caves sit at the BASE of the two Dust Valley mountains
## (map.gd MOUNTAIN_SPOTS (-140,0,-130) and (130,0,-130)) and at
## two satellite peaks, one cave mouth per site, facing outward
## (away from the mountain centre) so the entrance is reachable
## on foot. The cave itself is a hollow rock shell + dark
## interior the integration step builds (mesh insert — map.gd
## header already notes heightfields cannot do caves, so this is
## a mesh insert, not a terrain carve). This file owns the
## placement data, the enter/exit detection, and the loot list.
## No cave geometry is built here: until INT2 places the meshes,
## enter/exit is testable against the data (positions/radii) and
## the loot registers into LootAtlas as kind "cave_loot" (a kind
## LootAtlas already defines — see loot_atlas.gd KIND_CAVE_LOOT).
##
## No children anywhere in this system (standing rule).

# [id, mouth position, interior centre, interior radius, loot tier]
# Mouths face outward from their mountain (see _facing()).
const CAVE_SPOTS: Array = [
	["cave_nw", Vector3(-140, 2.0, -96), Vector3(-140, 2.0, -108), 6.0, 2],
	["cave_ne", Vector3(130, 2.0, -96), Vector3(130, 2.0, -108), 6.0, 2],
	["cave_sat_w", Vector3(-105, 1.5, -137), Vector3(-105, 1.5, -146), 4.5, 1],
	["cave_sat_e", Vector3(102, 1.5, -140), Vector3(102, 1.5, -149), 4.5, 1],
]
const ENTER_RADIUS := 2.5   # within this of the mouth -> can enter
const EXIT_RADIUS := 2.5    # within this of the mouth from inside -> can exit
const LOOT_PER_CAVE_TIER1 := 2
const LOOT_PER_CAVE_TIER2 := 3

var inside_cave_id: String = ""
var loot_taken: Dictionary = {}  # cave id -> Array of taken loot indices


static func cave_spots() -> Array:
	return CAVE_SPOTS.duplicate(true)


static func cave_by_id(cave_id: String) -> Dictionary:
	for c in CAVE_SPOTS:
		if String(c[0]) == cave_id:
			return {"id": String(c[0]), "mouth": c[1], "interior": c[2], "radius": float(c[3]), "tier": int(c[4])}
	return {}


## Loot table per tier (deterministic — same cave, same loot).
## Tier 1: health + ammo. Tier 2: + weapon + armour.
static func loot_for_cave(cave_id: String) -> Array:
	var c: Dictionary = cave_by_id(cave_id)
	if c.is_empty():
		return []
	var tier: int = int(c.get("tier", 1))
	var loot: Array = [
		{"type": "health", "amount": 25},
		{"type": "rifle_ammo", "amount": 30},
	]
	if tier >= 2:
		loot.append({"type": "weapon_shotgun", "amount": 1})
		loot.append({"type": "armour", "amount": 50})
		loot.append({"type": "grenade", "amount": 1})
	return loot


## Nearest cave mouth within ENTER_RADIUS of `pos`, or "".
static func nearest_mouth(pos: Vector3) -> String:
	var best: String = ""
	var best_d: float = ENTER_RADIUS
	for c in CAVE_SPOTS:
		var d: float = pos.distance_to(c[1])
		if d < best_d:
			best_d = d
			best = String(c[0])
	return best


## Is `pos` inside a cave interior? Returns the cave id or "".
static func cave_containing(pos: Vector3) -> String:
	for c in CAVE_SPOTS:
		if pos.distance_to(c[2]) <= float(c[3]):
			return String(c[0])
	return ""


## Enter/exit state machine. Call every physics frame with the
## player position. Returns "entered:<id>", "exited:<id>" or "".
func update_player(pos: Vector3) -> String:
	var inside_now: String = cave_containing(pos)
	if inside_cave_id == "" and inside_now != "":
		inside_cave_id = inside_now
		return "entered:" + inside_now
	if inside_cave_id != "" and inside_now == "":
		var left: String = inside_cave_id
		inside_cave_id = ""
		return "exited:" + left
	return ""


func is_inside() -> bool:
	return inside_cave_id != ""


## Loot positions inside the cave (spread across the floor, so
## the integration step can spawn real pickups there).
static func loot_positions(cave_id: String) -> Array:
	var c: Dictionary = cave_by_id(cave_id)
	if c.is_empty():
		return []
	var centre: Vector3 = c["interior"]
	var radius: float = float(c["radius"])
	var loot: Array = loot_for_cave(cave_id)
	var out: Array = []
	for i in range(loot.size()):
		var angle: float = TAU * float(i) / float(maxi(loot.size(), 1))
		out.append(centre + Vector3(cos(angle) * radius * 0.45, 0.1, sin(angle) * radius * 0.45))
	return out


## Register every cave's loot into a LootAtlas (duck-typed `atlas`
## so this file never depends on the atlas class at parse time).
## Returns the record ids. INT2 calls this once at world build.
func register_loot_into_atlas(atlas: Object) -> Array:
	var ids: Array = []
	if atlas == null or not atlas.has_method("register_stash"):
		return ids
	for c in CAVE_SPOTS:
		var cave_id: String = String(c[0])
		var loot: Array = loot_for_cave(cave_id)
		var positions: Array = loot_positions(cave_id)
		for i in range(loot.size()):
			var item: Dictionary = loot[i]
			var id: String = String(atlas.call("register_stash", "cave_loot",
				positions[i], {"type": String(item["type"]), "amount": int(item["amount"])},
				{"label": cave_id}))
			ids.append(id)
	return ids


func get_state() -> Dictionary:
	return {"inside_cave_id": inside_cave_id, "cave_count": CAVE_SPOTS.size()}
