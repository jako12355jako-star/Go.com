class_name VehicleForge
extends RefCounted
## Parametric vehicle builder for Desert Storm (WorldForge W1).
##
## HOW THE "HUNDREDS" ARE REAL (honest engineering):
##   8 bodies x 6 colours x 4 chassis x 4 engines x 3 liveries
##   = 288 variants per body = 2,304 total.
##   Functional core: 8 x 6 x 4 x 4 = 768 (colour/chassis/engine);
##   liveries are a 3x cosmetic multiplier on top. These are NOT
##   2,304 hand-modelled cars. They are parametric combinations of
##   a small set of real base models + swappable parts — exactly
##   how real games ship hundreds of vehicles. The registry
##   enumerates every combination, so the count is verifiable:
##   run scripts/forge_test.gd.
##
## STAT FORMULA (documented, deterministic):
##   Each body has a BASE stat block. The SUV base copies
##   scripts/vehicle.gd exactly (top speed 22, accel 12,
##   turn 1.6, brake 18, health 100, seats 4, wheel 0.36,
##   reverse 8); other bodies are tuned to the same scale.
##   Engine and chassis options carry multipliers, applied in
##   order engine -> chassis. Colour and livery are COSMETIC ONLY.
##     top_speed    = base * eng_speed * ch_speed, clamped 8..50
##     acceleration = base * eng_accel, clamped 5..25
##     handling     = base * ch_handling, clamped 0.5..2.5
##     health       = base * eng_health * ch_health, clamped 30..600
##     brake / seats / wheel_radius / reverse_max_speed: base values
##   FAIRNESS: the slowest body (tank) is the toughest, the
##   fastest (bike) is the frailest; no variant is fast AND
##   armoured AND nimble at once — the multipliers trade off.
##
## ROLES:
##   drivable        — SUV / sedan / pickup / truck / buggy / bike.
##                     Drivable through the existing vehicle.gd
##                     CharacterBody3D controller by overriding its
##                     constants with the variant's stats.
##   drivable_heavy  — tank. Drivable the same way (slow, high
##                     armour, 3 seats: driver + gunner + passenger).
##                     A working turret / gunner seat is FUTURE work
##                     and is NOT claimed here.
##   ai_event        — plane. NOT player-flyable in this phase.
##                     The plane is the match-start drop plane and
##                     the loot-drop carrier, flown on a scripted
##                     path by world.gd (_build_plane). A variant
##                     only changes its look / health / speed on
##                     that scripted path. Player flight would need
##                     a flight controller that does not exist yet.
##
## MODEL-PARTS SPEC + FALLBACK (read this before integrating):
##   * Real base .glb files on disk TODAY: vehicle_suv,
##     vehicle_pickup (assets/models/). NO sedan / truck /
##     buggy / bike / tank / plane .glb exists yet. Loading
##     API: scripts/model_loader.gd (ModelLoader, added by the
##     models specialist) — ModelLoader.load_vehicle(body)
##     returns the instanced .glb or null, and falls back to
##     the SUV for unknown keys; ModelLoader.has_model(file)
##     checks existence. Use it with the primitive builder as
##     fallback, per its contract. It exposes WheelFL/FR/RL/RR
##     pivots, NOT chassis/engine/livery part submeshes — so
##     the part_meshes note below still stands.
##   * sedan / truck / buggy fall back to vehicle_suv.glb
##     (nearest real 4-wheel body, documented in model).
##   * bike / tank / plane have NO fallback .glb: until the
##     models specialist ships them, the loader must build the
##     body procedurally (box-built, like vehicle.gd _build_car)
##     tinted with the variant colour.
##   * The .glb files on disk are single-mesh exports with NO
##     named part submeshes. `model.part_meshes` lists the
##     INTENDED slots (e.g. "Chassis/armoured"); until parted
##     .glb files exist the loader must apply `model.colour` as
##     a material override on the whole base model and ignore
##     part_meshes (model.has_part_meshes == false).
##
## ICONS: plane has assets/icons/plane.png; every other body
##   falls back to assets/icons/car.png until the icon set adds
##   per-body icons.
##
## STATUS: data + API only. Variants are NOT drivable in-game
##   yet — the integration specialist wires them into
##   vehicle.gd / world.gd (exact lines in the handoff report).
##   No live phone test was run.
##
## Original designs only. No branded / real-world cars, no logos,
## no copied art, assets or code from any commercial game.

const BODIES: Array[String] = ["suv", "sedan", "pickup", "truck", "buggy", "bike", "tank", "plane"]

const BODY_NAMES: Dictionary = {
	"suv": "Desert SUV", "sedan": "Dune Sedan", "pickup": "Sand Pickup",
	"truck": "Haul Truck", "buggy": "Dust Buggy", "bike": "Trail Bike",
	"tank": "Siege Tank", "plane": "Supply Plane",
}

## Roles: drivable / drivable_heavy / ai_event (see header).
const BODY_ROLES: Dictionary = {
	"suv": "drivable", "sedan": "drivable", "pickup": "drivable",
	"truck": "drivable", "buggy": "drivable", "bike": "drivable",
	"tank": "drivable_heavy", "plane": "ai_event",
}

## Base stats per body. SUV copies vehicle.gd's constants.
## Keys: top, acc, turn, brake, hp, seats, wheel, rev.
const BODY_BASE: Dictionary = {
	"suv": {"top": 22.0, "acc": 12.0, "turn": 1.6, "brake": 18.0, "hp": 100.0, "seats": 4, "wheel": 0.36, "rev": 8.0},
	"sedan": {"top": 26.0, "acc": 14.0, "turn": 1.8, "brake": 20.0, "hp": 80.0, "seats": 4, "wheel": 0.33, "rev": 9.0},
	"pickup": {"top": 24.0, "acc": 12.0, "turn": 1.5, "brake": 18.0, "hp": 110.0, "seats": 4, "wheel": 0.38, "rev": 8.0},
	"truck": {"top": 18.0, "acc": 9.0, "turn": 1.1, "brake": 16.0, "hp": 160.0, "seats": 2, "wheel": 0.45, "rev": 7.0},
	"buggy": {"top": 28.0, "acc": 16.0, "turn": 2.0, "brake": 20.0, "hp": 60.0, "seats": 2, "wheel": 0.40, "rev": 10.0},
	"bike": {"top": 30.0, "acc": 18.0, "turn": 2.2, "brake": 22.0, "hp": 40.0, "seats": 2, "wheel": 0.34, "rev": 5.0},
	"tank": {"top": 12.0, "acc": 7.0, "turn": 0.8, "brake": 12.0, "hp": 400.0, "seats": 3, "wheel": 0.50, "rev": 6.0},
	"plane": {"top": 45.0, "acc": 10.0, "turn": 1.0, "brake": 10.0, "hp": 150.0, "seats": 0, "wheel": 0.40, "rev": 0.0},
}

## Chassis option modifier keys (all optional):
##   spd: top-speed multiplier   hnd: handling multiplier
##   hp: health multiplier       tier: rarity weight only
## Names are per body (wheels / tracks / landing gear); the
## modifiers are the same set, so the trade-offs are uniform.
const CHASSIS_MODS: Array = [
	{"id": "std", "spd": 1.00, "hnd": 1.00, "hp": 1.00, "tier": 0},
	{"id": "offroad", "spd": 0.95, "hnd": 1.15, "hp": 1.00, "tier": 1},
	{"id": "armoured", "spd": 0.88, "hnd": 0.90, "hp": 1.50, "tier": 1},
	{"id": "sport", "spd": 1.10, "hnd": 1.10, "hp": 0.85, "tier": 2},
]
const CHASSIS_NAMES: Dictionary = {
	"std": {"suv": "Standard Wheels", "sedan": "Standard Wheels", "pickup": "Standard Wheels", "truck": "Standard Wheels", "buggy": "Standard Wheels", "bike": "Standard Wheels", "tank": "Standard Tracks", "plane": "Standard Gear"},
	"offroad": {"suv": "Trail Wheels", "sedan": "Trail Wheels", "pickup": "Trail Wheels", "truck": "Trail Wheels", "buggy": "Trail Wheels", "bike": "Trail Wheels", "tank": "Trail Tracks", "plane": "Rough-Field Gear"},
	"armoured": {"suv": "Armoured Wheels", "sedan": "Armoured Wheels", "pickup": "Armoured Wheels", "truck": "Armoured Wheels", "buggy": "Armoured Wheels", "bike": "Armoured Wheels", "tank": "Reinforced Tracks", "plane": "Armoured Gear"},
	"sport": {"suv": "Sport Wheels", "sedan": "Sport Wheels", "pickup": "Sport Wheels", "truck": "Sport Wheels", "buggy": "Sport Wheels", "bike": "Sport Wheels", "tank": "Rapid Tracks", "plane": "Light Gear"},
}

## Engine option modifier keys:
##   spd: top-speed multiplier   acc: acceleration multiplier
##   hp: health multiplier       tier: rarity weight only
const ENGINE_MODS: Array = [
	{"id": "std", "spd": 1.00, "acc": 1.00, "hp": 1.00, "tier": 0},
	{"id": "turbo", "spd": 1.20, "acc": 1.15, "hp": 0.95, "tier": 1},
	{"id": "diesel", "spd": 0.90, "acc": 1.10, "hp": 1.25, "tier": 1},
	{"id": "heavy", "spd": 0.85, "acc": 0.90, "hp": 1.40, "tier": 2},
]
const ENGINE_NAMES: Dictionary = {
	"std": {"plane": "Prop Engine"},
	"turbo": {"plane": "Turboprop Engine"},
	"diesel": {"plane": "Heavy Diesel Engine"},
	"heavy": {"plane": "Twin Engine"},
}
const ENGINE_NAMES_DEFAULT: Dictionary = {
	"std": "Standard Engine", "turbo": "Turbo Engine",
	"diesel": "Diesel Engine", "heavy": "Heavy-Duty Engine",
}

## Colours + liveries: cosmetic ONLY — no stat modifiers.
const COLOURS: Array = [
	{"id": "tan", "name": "Desert Tan", "tier": 0, "color": Color(0.76, 0.66, 0.45)},
	{"id": "olive", "name": "Olive Drab", "tier": 0, "color": Color(0.35, 0.38, 0.22)},
	{"id": "gunmetal", "name": "Gunmetal", "tier": 0, "color": Color(0.25, 0.26, 0.29)},
	{"id": "crimson", "name": "Crimson", "tier": 1, "color": Color(0.55, 0.12, 0.14)},
	{"id": "arctic", "name": "Arctic White", "tier": 1, "color": Color(0.88, 0.89, 0.90)},
	{"id": "sand", "name": "Sandstorm Yellow", "tier": 1, "color": Color(0.85, 0.70, 0.25)},
]
const LIVERIES: Array = [
	{"id": "plain", "name": "Plain", "tier": 0},
	{"id": "camo", "name": "Camo", "tier": 1},
	{"id": "stripes", "name": "Racing Stripes", "tier": 1},
]

const MODEL_BASE: Dictionary = {
	"suv": "res://assets/models/vehicle_suv.glb",
	"pickup": "res://assets/models/vehicle_pickup.glb",
	"sedan": "", "truck": "", "buggy": "", "bike": "", "tank": "", "plane": "",
}
## Documented fallback base until the models specialist ships the
## missing .glb files. "" = no fallback: build procedurally.
const MODEL_FALLBACK: Dictionary = {
	"sedan": "res://assets/models/vehicle_suv.glb",
	"truck": "res://assets/models/vehicle_suv.glb",
	"buggy": "res://assets/models/vehicle_suv.glb",
}

const SLOT_COUNT: int = 4 # colour, chassis, engine, livery
const ID_KEYS: Array = ["c", "ch", "e", "l"]

static var _registry: Dictionary = {}
static var _registry_built: bool = false


static func option_counts(body: String) -> Array:
	return [COLOURS.size(), CHASSIS_MODS.size(), ENGINE_MODS.size(), LIVERIES.size()]


static func count_variants(body: String) -> int:
	return ForgeRegistry.combo_count(option_counts(body))


static func total_count() -> int:
	var total: int = 0
	for b in BODIES:
		total += count_variants(b)
	return total


## Functional variants only (colour x chassis x engine, no livery).
static func functional_count() -> int:
	return BODIES.size() * COLOURS.size() * CHASSIS_MODS.size() * ENGINE_MODS.size()


## ----------------------------------------------------------------
## Building a variant
## ----------------------------------------------------------------

## Deterministic variant from a seed: same (body, seed) always
## yields the same parts, so a match seed reproduces its vehicles.
static func build_variant(body: String, seed: int) -> Dictionary:
	if not BODIES.has(body):
		return {}
	var rng: RandomNumberGenerator = ForgeRegistry.variant_rng(seed)
	var counts: Array = option_counts(body)
	var indices: Array = []
	for c in counts:
		indices.append(rng.randi_range(0, int(c) - 1))
	return build_variant_from_indices(body, indices)


## Deterministic variant from explicit part indices
## [colour, chassis, engine, livery]. This is what get_variant()
## parses back out of an id, so id <-> variant is a pure function.
static func build_variant_from_indices(body: String, indices: Array) -> Dictionary:
	if not BODIES.has(body) or indices.size() != SLOT_COUNT:
		return {}
	var counts: Array = option_counts(body)
	for i in range(SLOT_COUNT):
		if int(indices[i]) < 0 or int(indices[i]) >= int(counts[i]):
			return {}
	var colour: Dictionary = COLOURS[int(indices[0])]
	var chassis: Dictionary = CHASSIS_MODS[int(indices[1])]
	var engine: Dictionary = ENGINE_MODS[int(indices[2])]
	var livery: Dictionary = LIVERIES[int(indices[3])]
	var base: Dictionary = BODY_BASE[body]

	var top: float = ForgeRegistry.clamp_stat(float(base["top"]) * float(engine["spd"]) * float(chassis["spd"]), 8.0, 50.0)
	var acc: float = ForgeRegistry.clamp_stat(float(base["acc"]) * float(engine["acc"]), 5.0, 25.0)
	var turn: float = ForgeRegistry.clamp_stat(float(base["turn"]) * float(chassis["hnd"]), 0.5, 2.5)
	var hp: float = ForgeRegistry.clamp_stat(float(base["hp"]) * float(engine["hp"]) * float(chassis["hp"]), 30.0, 600.0)

	var score: int = int(colour.get("tier", 0)) + int(chassis.get("tier", 0)) + int(engine.get("tier", 0)) + int(livery.get("tier", 0))
	var variant_id: String = ForgeRegistry.build_id(body, indices, ID_KEYS)
	var role: String = String(BODY_ROLES[body])

	var v: Dictionary = {
		"id": variant_id,
		"name": _variant_name(body, colour, chassis, engine, livery),
		"body": body,
		"role": role,
		"drivable": role == "drivable" or role == "drivable_heavy",
		"parts": {"colour": colour["id"], "chassis": chassis["id"], "engine": engine["id"], "livery": livery["id"]},
		"part_names": {
			"colour": colour["name"],
			"chassis": String(CHASSIS_NAMES[chassis["id"]][body]),
			"engine": String(ENGINE_NAMES.get(engine["id"], {}).get(body, ENGINE_NAMES_DEFAULT[engine["id"]])),
			"livery": livery["name"],
		},
		"top_speed": top,
		"acceleration": acc,
		"handling": turn,
		"brake": float(base["brake"]),
		"health": hp,
		"seats": int(base["seats"]),
		"wheel_radius": float(base["wheel"]),
		"reverse_max_speed": float(base["rev"]),
		"icon": "res://assets/icons/plane.png" if body == "plane" else "res://assets/icons/car.png",
		"model": _model_spec(body, colour, chassis, engine, livery),
		"rarity": ForgeRegistry.rarity_for(score),
	}
	return v


static func _variant_name(body: String, colour: Dictionary, chassis: Dictionary, engine: Dictionary, livery: Dictionary) -> String:
	var display: String = String(BODY_NAMES[body])
	var chassis_name: String = String(CHASSIS_NAMES[chassis["id"]][body])
	var engine_name: String = String(ENGINE_NAMES.get(engine["id"], {}).get(body, ENGINE_NAMES_DEFAULT[engine["id"]]))
	var extras: Array[String] = []
	if String(chassis["id"]) != "std":
		extras.append(chassis_name)
	if String(engine["id"]) != "std":
		extras.append(engine_name)
	extras.append(String(colour["name"]))
	if String(livery["id"]) != "plain":
		extras.append(String(livery["name"]))
	return "%s — %s" % [display, ", ".join(extras)]


## Model-parts spec. `has_part_meshes` is false TODAY for every
## body: the .glb files on disk are single-mesh exports with no
## named part submeshes. part_meshes lists the INTENDED slots the
## models specialist should build to; the loader must currently
## tint the whole base model with `colour` and ignore part_meshes.
static func _model_spec(body: String, colour: Dictionary, chassis: Dictionary, engine: Dictionary, livery: Dictionary) -> Dictionary:
	var base_glb: String = String(MODEL_BASE.get(body, ""))
	var fallback_glb: String = String(MODEL_FALLBACK.get(body, ""))
	var has_real_base: bool = base_glb != ""
	return {
		"base_glb": base_glb,
		"fallback_glb": fallback_glb,
		"effective_glb": base_glb if has_real_base else fallback_glb,
		"part_meshes": [
			"Chassis/%s" % chassis["id"],
			"Engine/%s" % engine["id"],
			"Livery/%s" % livery["id"],
		],
		"has_real_base": has_real_base,
		"has_part_meshes": false,
		"colour": colour["color"],
		"colour_name": colour["name"],
		"fallback_note": "No .glb for this body yet; use fallback_glb, or a procedural box-built body (vehicle.gd _build_car style) when there is no fallback." if not has_real_base else "",
	}


## ----------------------------------------------------------------
## Registry API
## ----------------------------------------------------------------

static func get_variant(variant_id: String) -> Dictionary:
	var parsed: Dictionary = ForgeRegistry.parse_id(variant_id)
	if parsed.is_empty():
		return {}
	var body: String = String(parsed["prefix"])
	return build_variant_from_indices(body, parsed["indices"])


static func _ensure_registry() -> void:
	if _registry_built:
		return
	for body in BODIES:
		var counts: Array = option_counts(body)
		for c in range(int(counts[0])):
			for ch in range(int(counts[1])):
				for e in range(int(counts[2])):
					for l in range(int(counts[3])):
						var v: Dictionary = build_variant_from_indices(body, [c, ch, e, l])
						_registry[v["id"]] = v
	_registry_built = true


static func list_variants(body: String) -> Array:
	_ensure_registry()
	var out: Array = []
	for key in _registry.keys():
		if String(_registry[key]["body"]) == body:
			out.append(_registry[key])
	return out


static func enumerate_all() -> Array:
	_ensure_registry()
	return _registry.values()


static func random_variant(rng: RandomNumberGenerator) -> Dictionary:
	var body: String = BODIES[rng.randi_range(0, BODIES.size() - 1)]
	var counts: Array = option_counts(body)
	var indices: Array = []
	for c in counts:
		indices.append(rng.randi_range(0, int(c) - 1))
	return build_variant_from_indices(body, indices)


## Exact counts from the parts, for the README.
static func registry_report() -> String:
	var lines: Array[String] = []
	for b in BODIES:
		var counts: Array = option_counts(b)
		lines.append("  %s: %d colours x %d chassis x %d engines x %d liveries = %d" % [b, counts[0], counts[1], counts[2], counts[3], count_variants(b)])
	lines.append(ForgeRegistry.count_line("VEHICLES", BODIES.size(), count_variants("suv"), total_count()))
	lines.append("  functional core (no livery): %d variants" % functional_count())
	lines.append("  (parametric: base models + parts, NOT %d hand-made models)" % total_count())
	lines.append("  roles: 6 drivable bodies, tank = drivable_heavy, plane = ai_event (NOT player-flyable this phase)")
	return ForgeRegistry.report_block("VEHICLE FORGE", lines)


## ----------------------------------------------------------------
## How the game consumes a variant (integration contract — the
## integration specialist wires these in; this file only defines
## the data + the lookup).
##
## SPAWN (world.gd _spawn_vehicles, ~line 208):
##   today it does VehicleScript.new() x3 with default stats.
##   Integration: pick variants with
##   VehicleForge.random_variant(match_rng), then apply the
##   variant to the instance before adding it to the scene:
##   the vehicle.gd constants MAX_SPEED / ACCEL / TURN_RATE /
##   WHEEL_RADIUS are consts, so integration must convert them
##   to per-instance vars (or add an apply_variant(v) method)
##   and set max_speed/accel/turn_rate/wheel_radius/health/
##   max_health/seats from the variant dict. The model is
##   swapped in _build_car() via model.effective_glb when it is
##   non-empty, else the procedural box build tinted with
##   model.colour.
##
## DRIVE / DAMAGE: unchanged interfaces — enter()/exit_vehicle(),
##   take_damage(), crashed signal, _seat_offsets (4 seats; tank
##   uses 3, bike 2 — integration clamps seat_count() to the
##   variant's seats). Plane variants are never spawned as a
##   VehicleScript: they only restyle world.gd's scripted
##   _build_plane() drop plane / loot-drop carrier.
## ----------------------------------------------------------------
