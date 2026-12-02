class_name LootAtlas
extends RefCounted
## Loot + Stash Atlas for Battle Royale "Desert Storm" (WorldForge).
##
## A pure data system: it registers EVERYTHING placed in the world
## that a player can find, pick up, dig up or drive to — weapons,
## ammo, armour, medkits, water bottles, money, buried-weapon
## stashes, vehicle / tank spawn points, plane-crash loot sites and
## civilian houses with loot. It holds NO scene nodes: the
## integration step (map/world) spawns the visible pickups from
## these records, so the atlas stays cheap no matter how big the
## world gets (a few hundred Dictionary records, not nodes).
##
## Contract notes (honest boundaries, 2026-12-02):
## - "water_bottle" and "money" are atlas kinds only. pickup.gd
##   today knows weapon_*/ *_ammo / health / armour / grenade;
##   the integration step must add the water-bottle and money
##   pickup visuals + the drink / collect effects. The atlas
##   records the effect data (restore_health / restore_stamina /
##   amount) so the integration has something to read.
## - "buried_stash" records are the DIG / BURY contract: a stash
##   has position + contents + buried flag + owner-only
##   visibility. NO dig/bury interaction exists in the project
##   yet (no dig/bury code was found in scripts/ on 2026-12-02),
##   so the atlas defines the record and the API; the dig/bury
##   gameplay step consumes it. Until then buried stashes are
##   invisible to everyone except their owner (owner_id >= 0)
##   and are never drawn on the minimap.
## - "tank_spawn" records are SPAWN POINTS, not drivable tanks.
##   There is no drivable tank in this build (see
##   scripts/treasure_map.gd: TANK DECISION). get_treasure_markers
##   therefore returns drivable == false for tanks, exactly like
##   TreasureMap does.
## - Treasure-map contract: get_treasure_markers() returns
##   markers in the SAME dict shape TreasureMap uses
##   ({"kind", "pos", "label", "drivable", "found"}), kinds
##   "weapon" / "car" / "tank" / "character", max 5 markers.
##   civilian houses map to kind "character" (a civilian who can
##   hand over a reward lives there).
##
## IDs are stable per generated world: "WF-0001", "WF-0002", ...
## in registration order. A fixed world seed therefore produces
## the same IDs for the same records.

# --- Loot kinds (what a record IS) ---
const KIND_WEAPON := "weapon"
const KIND_AMMO := "ammo"
const KIND_HEALTH := "health"
const KIND_ARMOUR := "armour"
const KIND_GRENADE := "grenade"
const KIND_WATER := "water_bottle"
const KIND_MONEY := "money"
const KIND_FIELD_CACHE := "field_cache"
const KIND_BURIED_STASH := "buried_stash"
const KIND_VEHICLE_SPAWN := "vehicle_spawn"
const KIND_TANK_SPAWN := "tank_spawn"
const KIND_PLANE_CRASH := "plane_crash"
const KIND_CAVE_LOOT := "cave_loot"
const KIND_CIVILIAN_HOUSE := "civilian_house"
const KIND_RUIN_LOOT := "ruin_loot"

const ALL_KINDS: Array[String] = [
	KIND_WEAPON, KIND_AMMO, KIND_HEALTH, KIND_ARMOUR, KIND_GRENADE,
	KIND_WATER, KIND_MONEY, KIND_FIELD_CACHE, KIND_BURIED_STASH,
	KIND_VEHICLE_SPAWN, KIND_TANK_SPAWN, KIND_PLANE_CRASH,
	KIND_CAVE_LOOT, KIND_CIVILIAN_HOUSE, KIND_RUIN_LOOT,
]

# --- Treasure-map kinds (what a marker MEANS, treasure_map.gd) ---
const TREASURE_WEAPON := "weapon"
const TREASURE_CAR := "car"
const TREASURE_TANK := "tank"
const TREASURE_CHARACTER := "character"
const MAX_TREASURE_MARKERS := 5

# Owner id meaning "anyone may find / take this".
const OWNER_ANY := -1

var _records: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _by_kind: Dictionary = {}
var _next_id: int = 1


## Register one record. `contents` is a free Dictionary, e.g.
## {"type": "weapon_rifle", "amount": 1} or
## {"type": "water_bottle", "restore_health": 15,
##  "restore_stamina": 40}. `opts` may carry:
##   buried (bool), owner_id (int, default OWNER_ANY),
##   label (String), house_id (String), sector (Vector2i).
## Returns the new record id ("WF-0001" ...).
func register_stash(kind: String, pos: Vector3, contents: Dictionary, opts: Dictionary = {}) -> String:
	var id: String = "WF-%04d" % _next_id
	_next_id += 1
	var rec: Dictionary = {
		"id": id,
		"kind": kind,
		"pos": pos,
		"contents": contents.duplicate(),
		"discovered": false,
		"buried": bool(opts.get("buried", false)),
		"owner_id": int(opts.get("owner_id", OWNER_ANY)),
		"label": String(opts.get("label", kind)),
		"house_id": String(opts.get("house_id", "")),
		"sector": opts.get("sector", Vector2i.ZERO),
		"taken": false,
	}
	_records.append(rec)
	_by_id[id] = rec
	if not _by_kind.has(kind):
		_by_kind[kind] = []
	(_by_kind[kind] as Array).append(id)
	return id


## Convenience alias with the same signature (some callers read
## better as "register a loot record" than "register a stash").
func register_record(kind: String, pos: Vector3, contents: Dictionary, opts: Dictionary = {}) -> String:
	return register_stash(kind, pos, contents, opts)


## All records of one kind, in registration order.
func list_by_kind(kind: String) -> Array:
	var out: Array = []
	for id in (_by_kind.get(kind, []) as Array):
		out.append(_by_id[id])
	return out


## One record by id, or {} when the id does not exist.
func get_by_id(id: String) -> Dictionary:
	if _by_id.has(id):
		return _by_id[id]
	return {}


## Records within `radius` metres of `pos`, nearest first.
## `kind` == "" means every kind. Buried stashes owned by
## someone else are NEVER returned (owner-only visibility):
## pass the searching player's peer id as `viewer_id` to see
## your own buried stashes; OWNER_ANY stashes are visible to
## everyone (they are unowned caches, not a player's secret).
func find_nearby(pos: Vector3, radius: float, kind: String = "", viewer_id: int = OWNER_ANY) -> Array:
	var out: Array = []
	for rec in _records:
		if kind != "" and String(rec["kind"]) != kind:
			continue
		if bool(rec["buried"]) and int(rec["owner_id"]) != OWNER_ANY and int(rec["owner_id"]) != viewer_id:
			continue
		var d: float = (rec["pos"] as Vector3).distance_to(pos)
		if d <= radius:
			var copy: Dictionary = rec.duplicate()
			copy["distance"] = d
			out.append(copy)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["distance"]) < float(b["distance"]))
	return out


## Mark a record found / looted. Returns false when the id is
## unknown. Discovered stashes become minimap-visible (see
## WorldForge.get_minimap_data); undiscovered ones stay hidden.
func mark_discovered(id: String) -> bool:
	if not _by_id.has(id):
		return false
	(_by_id[id] as Dictionary)["discovered"] = true
	return true


## Mark a record taken (picked up / dug up). Taken records stay
## registered (history + minimap "cleared" state) but are
## excluded from find_nearby results.
func mark_taken(id: String) -> bool:
	if not _by_id.has(id):
		return false
	(_by_id[id] as Dictionary)["taken"] = true
	(_by_id[id] as Dictionary)["discovered"] = true
	return true


## Treasure-map hook: markers for the treasure-map reward
## system, in the exact dict shape TreasureMap uses:
## {"kind", "pos", "label", "drivable", "found"}.
## `kind` filters to one treasure kind ("weapon" / "car" /
## "tank" / "character") or "" for a mixed set. Only
## undiscovered records are returned (a found marker is not
## treasure any more), at most MAX_TREASURE_MARKERS, spread
## across the map (never two markers within 120 m of each
## other, so the map always points somewhere worth going).
## Mapping: weapon caches -> "weapon" (drivable false);
## vehicle spawns -> "car" (drivable true); tank spawns ->
## "tank" (drivable FALSE — no drivable tank exists yet);
## civilian houses -> "character" (drivable false).
func get_treasure_markers(kind: String = "") -> Array:
	var out: Array = []
	var used_pos: Array[Vector3] = []
	var candidates: Array = []
	if kind == "" or kind == TREASURE_WEAPON:
		for rec in list_by_kind(KIND_FIELD_CACHE):
			if not bool(rec["discovered"]):
				candidates.append({"kind": TREASURE_WEAPON, "pos": rec["pos"], "label": "Weapon cache", "drivable": false, "found": false})
		for rec in list_by_kind(KIND_CAVE_LOOT):
			if not bool(rec["discovered"]):
				candidates.append({"kind": TREASURE_WEAPON, "pos": rec["pos"], "label": "Cave cache", "drivable": false, "found": false})
	if kind == "" or kind == TREASURE_CAR:
		for rec in list_by_kind(KIND_VEHICLE_SPAWN):
			if not bool(rec["discovered"]):
				candidates.append({"kind": TREASURE_CAR, "pos": rec["pos"], "label": "Car", "drivable": true, "found": false})
	if kind == "" or kind == TREASURE_TANK:
		for rec in list_by_kind(KIND_TANK_SPAWN):
			if not bool(rec["discovered"]):
				candidates.append({"kind": TREASURE_TANK, "pos": rec["pos"], "label": "Heavy vehicle point (tank spawns here — not drivable yet)", "drivable": false, "found": false})
	if kind == "" or kind == TREASURE_CHARACTER:
		for rec in list_by_kind(KIND_CIVILIAN_HOUSE):
			if not bool(rec["discovered"]):
				candidates.append({"kind": TREASURE_CHARACTER, "pos": rec["pos"], "label": "Civilian house", "drivable": false, "found": false})
	# Spread the markers out: walk the candidates in order and
	# keep a marker only when it is >= 120 m from every marker
	# already kept. (Candidates are in registration order, which
	# is already spatially mixed by the generator.)
	for cand in candidates:
		if out.size() >= MAX_TREASURE_MARKERS:
			break
		var far_enough: bool = true
		for p in used_pos:
			if (cand["pos"] as Vector3).distance_to(p) < 120.0:
				far_enough = false
				break
		if far_enough:
			out.append(cand)
			used_pos.append(cand["pos"])
	return out


## How many records exist per kind.
func count_by_kind() -> Dictionary:
	var out: Dictionary = {}
	for kind in ALL_KINDS:
		out[kind] = (_by_kind.get(kind, []) as Array).size()
	return out


## Total registered records.
func total_count() -> int:
	return _records.size()


## All records (duplicated, read-only use).
func all_records() -> Array:
	return _records.duplicate()


## Loot-density fairness check: how many loot records (all
## findable kinds, excluding vehicle/tank spawn points) sit in
## each map sector. `sector_size` is the sector edge in metres
## (WorldForge uses 200). Returns {"min", "max", "mean",
## "sectors": {Vector2i: count}} so the generator can prove
## there are no dead zones and no single super-spot.
func sector_stats(sector_size: float = 200.0, half_size: float = 800.0) -> Dictionary:
	var per_sector: Dictionary = {}
	var loot_kinds: Array[String] = [
		KIND_WEAPON, KIND_AMMO, KIND_HEALTH, KIND_ARMOUR, KIND_GRENADE,
		KIND_WATER, KIND_MONEY, KIND_FIELD_CACHE, KIND_BURIED_STASH,
		KIND_PLANE_CRASH, KIND_CAVE_LOOT, KIND_CIVILIAN_HOUSE, KIND_RUIN_LOOT,
	]
	for rec in _records:
		if not loot_kinds.has(String(rec["kind"])):
			continue
		var p: Vector3 = rec["pos"]
		var sx: int = clampi(int(floor((p.x + half_size) / sector_size)), 0, int(half_size * 2.0 / sector_size) - 1)
		var sz: int = clampi(int(floor((p.z + half_size) / sector_size)), 0, int(half_size * 2.0 / sector_size) - 1)
		var key := Vector2i(sx, sz)
		per_sector[key] = int(per_sector.get(key, 0)) + 1
	var grid: int = int(half_size * 2.0 / sector_size)
	var min_c: int = 1 << 30
	var max_c: int = 0
	var total: int = 0
	for gx in range(grid):
		for gz in range(grid):
			var c: int = int(per_sector.get(Vector2i(gx, gz), 0))
			min_c = mini(min_c, c)
			max_c = maxi(max_c, c)
			total += c
	if min_c == 1 << 30:
		min_c = 0
	return {
		"min": min_c,
		"max": max_c,
		"mean": float(total) / float(grid * grid),
		"sectors": per_sector,
		"grid": grid,
	}


func clear() -> void:
	_records.clear()
	_by_id.clear()
	_by_kind.clear()
	_next_id = 1
