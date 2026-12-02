class_name WeaponForge
extends RefCounted
## Parametric weapon builder for Desert Storm (WorldForge W1).
##
## HOW THE "HUNDREDS" ARE REAL (honest engineering):
##   8 families x 3 barrels x 3 stocks x 3 magazines x 4 scopes
##   x 5 colours = 540 variants per family = 4,320 total.
##   These are NOT 4,320 hand-sculpted models. They are parametric
##   combinations of a small set of real base models + swappable
##   parts — exactly how real games ship hundreds of guns. The
##   registry enumerates every combination, so the count is
##   verifiable: run scripts/forge_test.gd.
##
## STAT FORMULA (documented, deterministic):
##   Each family has a BASE stat block (the 5 existing families copy
##   scripts/weapons.gd exactly; sniper / LMG / grenade are new but
##   tuned to the same scale). Each part option carries multipliers
##   / deltas that are applied in slot order barrel -> stock ->
##   magazine -> scope. Colour is COSMETIC ONLY (no stat change).
##     damage    = base * dmg_muls, clamped 5..120 (shotgun pellets
##                 4..12 each, 6 pellets)
##     range     = base * rng_muls, clamped 20..300 m
##     fire_rate = base * fr_muls (seconds between shots),
##                 clamped 0.05..2.0
##     recoil    = base * rec_muls, clamped 0.004..0.08 rad
##     spread    = base + spr_adds, clamped 0.001..0.09 rad
##     mag       = round(base * (1 + mag_pct)) + mag_add,
##                 clamped 1..150
##     reload    = base + rld_adds, clamped 0.8..4.0 s
##   FAIRNESS GUARD: after parts are applied, DPS
##   (damage * pellets / fire_rate) is capped at 125% of the
##   family's base DPS by scaling damage back down. No variant is
##   wildly overpowered. Archetypes hold: sniper = high damage /
##   low fire-rate, SMG = low damage / high fire-rate, etc.
##
## MODEL-PARTS SPEC + FALLBACK (read this before integrating):
##   * Real base .glb files on disk TODAY: weapon_rifle,
##     weapon_pistol, weapon_shotgun, weapon_smg, weapon_rocket
##     (assets/models/). NO sniper / LMG / grenade weapon .glb
##     exists yet. Loading API: scripts/model_loader.gd
##     (ModelLoader, added by the models specialist) —
##     ModelLoader.load_weapon(family) returns the instanced
##     .glb or null, and falls back to the rifle for unknown
##     keys; ModelLoader.has_model(file) checks existence.
##     Use it with the primitive builder as fallback, per its
##     contract. It exposes Muzzle / GunMount empties, NOT
##     barrel/stock/magazine/scope part submeshes — so the
##     part_meshes note below still stands.
##   * sniper + LMG variants point at weapon_rifle.glb as a
##     documented FALLBACK base until the models specialist ships
##     weapon_sniper.glb / weapon_lmg.glb (see model.fallback_glb).
##   * Grenade variants have NO base .glb on purpose: grenade.gd
##     already builds its grenade procedurally (green sphere).
##   * The .glb files on disk are single-mesh exports with NO named
##     part submeshes yet. `model.part_meshes` therefore lists the
##     INTENDED part slots (e.g. "Barrel/long") for the models
##     specialist to build to; until parted .glb files exist the
##     loader must apply `model.colour` as a material override on
##     the whole base model and ignore part_meshes
##     (model.has_part_meshes == false). Nothing here pretends
##     otherwise.
##
## ICONS: rifle/pistol/shotgun/smg/rocket/grenade have real icons in
##   assets/icons/. sniper + LMG fall back to assets/icons/weapon.png
##   until the icon set adds sniper.png / lmg.png.
##
## STATUS: data + API only. Variants are NOT playable in-game yet —
##   the integration specialist wires them into weapons.gd /
##   pickup.gd / player.gd (exact lines are in the header of
##   scripts/forge_test.gd's report and in my handoff). No live
##   phone test was run.
##
## Original designs only. No branded / real-world weapons, no
## logos, no copied art, assets or code from any commercial game.

const FAMILIES: Array[String] = ["rifle", "pistol", "shotgun", "smg", "rocket", "grenade", "sniper", "lmg"]

const FAMILY_NAMES: Dictionary = {
	"rifle": "Desert Rifle", "pistol": "Sidearm Pistol",
	"shotgun": "Scatter Shotgun", "smg": "Storm SMG",
	"rocket": "Rocket Launcher", "grenade": "Frag Grenade",
	"sniper": "Dune Sniper", "lmg": "Sandstorm LMG",
}

## Base stats per family. The 5 existing families copy
## scripts/weapons.gd exactly (same keys, same values) so a
## "standard / standard / standard / none / gunmetal" variant of
## e.g. rifle IS the current Desert Rifle.
## Keys: dmg, rng, fr, mag, rld, spr, pellets, auto, pitch, loud,
## kick, yaw, recov, bloom, bloom_max, bloom_rec, muzzle, tw, tl,
## plus grenade-only: radius, fuse. (For grenade, "rng" is the
## THROW range in metres — 30 m — not the blast radius; the blast
## radius is the separate "radius" key, 7 m, matching grenade.gd.)
const FAMILY_BASE: Dictionary = {
	"rifle": {"dmg": 25.0, "rng": 120.0, "fr": 0.12, "mag": 30, "rld": 1.8, "spr": 0.015, "pellets": 1, "auto": true, "pitch": 1.0, "loud": 0.9, "kick": 0.016, "yaw": 0.004, "recov": 5.0, "bloom": 0.0035, "bloom_max": 0.030, "bloom_rec": 0.055, "muzzle": 1.0, "tw": 0.03, "tl": 0.08},
	"pistol": {"dmg": 15.0, "rng": 60.0, "fr": 0.30, "mag": 12, "rld": 1.2, "spr": 0.02, "pellets": 1, "auto": false, "pitch": 1.4, "loud": 0.6, "kick": 0.011, "yaw": 0.003, "recov": 7.0, "bloom": 0.002, "bloom_max": 0.012, "bloom_rec": 0.07, "muzzle": 0.8, "tw": 0.025, "tl": 0.07},
	"shotgun": {"dmg": 8.0, "rng": 35.0, "fr": 0.90, "mag": 6, "rld": 2.4, "spr": 0.06, "pellets": 6, "auto": false, "pitch": 0.7, "loud": 1.0, "kick": 0.050, "yaw": 0.012, "recov": 3.0, "bloom": 0.012, "bloom_max": 0.050, "bloom_rec": 0.04, "muzzle": 1.6, "tw": 0.04, "tl": 0.07},
	"smg": {"dmg": 16.0, "rng": 70.0, "fr": 0.08, "mag": 32, "rld": 1.5, "spr": 0.03, "pellets": 1, "auto": true, "pitch": 1.7, "loud": 0.7, "kick": 0.008, "yaw": 0.003, "recov": 7.5, "bloom": 0.0025, "bloom_max": 0.025, "bloom_rec": 0.08, "muzzle": 0.7, "tw": 0.025, "tl": 0.06},
	"rocket": {"dmg": 80.0, "rng": 150.0, "fr": 1.6, "mag": 1, "rld": 2.5, "spr": 0.01, "pellets": 1, "auto": false, "pitch": 0.5, "loud": 1.0, "kick": 0.065, "yaw": 0.008, "recov": 2.0, "bloom": 0.020, "bloom_max": 0.020, "bloom_rec": 0.02, "muzzle": 2.2, "tw": 0.06, "tl": 0.14},
	"grenade": {"dmg": 70.0, "rng": 30.0, "fr": 1.0, "mag": 1, "rld": 1.0, "spr": 0.0, "pellets": 1, "auto": false, "pitch": 1.0, "loud": 0.8, "kick": 0.0, "yaw": 0.0, "recov": 5.0, "bloom": 0.0, "bloom_max": 0.0, "bloom_rec": 0.05, "muzzle": 0.5, "tw": 0.0, "tl": 0.0, "radius": 7.0, "fuse": 2.0},
	"sniper": {"dmg": 90.0, "rng": 260.0, "fr": 1.4, "mag": 5, "rld": 2.8, "spr": 0.002, "pellets": 1, "auto": false, "pitch": 0.8, "loud": 1.0, "kick": 0.060, "yaw": 0.010, "recov": 2.5, "bloom": 0.020, "bloom_max": 0.020, "bloom_rec": 0.02, "muzzle": 1.8, "tw": 0.05, "tl": 0.12},
	"lmg": {"dmg": 22.0, "rng": 110.0, "fr": 0.10, "mag": 75, "rld": 3.4, "spr": 0.025, "pellets": 1, "auto": true, "pitch": 0.9, "loud": 0.95, "kick": 0.020, "yaw": 0.005, "recov": 4.5, "bloom": 0.004, "bloom_max": 0.035, "bloom_rec": 0.05, "muzzle": 1.1, "tw": 0.03, "tl": 0.08},
}

## Part option modifier keys (all optional, defaults in _apply_mods):
##   dmg: damage multiplier        rng: range multiplier
##   fr: fire-rate interval mult   rec: recoil multiplier
##   spr: spread delta (radians)   mag_pct: magazine +fraction
##   mag_add: magazine +absolute   rld: reload delta (seconds)
##   fuse: fuse delta (seconds, grenade only)
##   radius: blast radius multiplier (grenade only)
##   tier: 0 standard / 1 tuned / 2 exotic (rarity weight only)

const BARRELS_RIFLE: Array = [
	{"id": "std", "name": "Standard Barrel", "tier": 0},
	{"id": "long", "name": "Long Barrel", "tier": 1, "dmg": 1.10, "rng": 1.15, "rec": 1.10, "rld": 0.10},
	{"id": "short", "name": "Short Barrel", "tier": 1, "dmg": 0.95, "rng": 0.90, "rec": 0.85, "rld": -0.15},
]
const BARRELS_PISTOL: Array = [
	{"id": "std", "name": "Standard Barrel", "tier": 0},
	{"id": "long", "name": "Long Barrel", "tier": 1, "dmg": 1.08, "rng": 1.12, "rec": 1.08, "rld": 0.05},
	{"id": "compact", "name": "Compact Barrel", "tier": 1, "rng": 0.92, "rec": 0.90, "rld": -0.10},
]
const BARRELS_SHOTGUN: Array = [
	{"id": "std", "name": "Standard Barrel", "tier": 0},
	{"id": "long", "name": "Long Barrel", "tier": 1, "dmg": 1.05, "rng": 1.12, "rec": 1.15, "rld": 0.10},
	{"id": "sawn", "name": "Sawn Barrel", "tier": 1, "spr": 0.015, "rng": 0.80, "rec": 1.10, "rld": -0.20},
]
const BARRELS_ROCKET: Array = [
	{"id": "single", "name": "Single Tube", "tier": 0},
	{"id": "long", "name": "Long Tube", "tier": 1, "dmg": 1.05, "rng": 1.15, "rld": 0.20},
	{"id": "short", "name": "Short Tube", "tier": 1, "rng": 0.90, "rld": -0.20},
]
const FUSES_GRENADE: Array = [
	{"id": "timed2", "name": "Timed Fuse 2s", "tier": 0},
	{"id": "timed3", "name": "Timed Fuse 3s", "tier": 1, "fuse": 1.0},
	{"id": "impact", "name": "Impact Fuse", "tier": 2, "fuse": -1.85},
]

const STOCKS_GUN: Array = [
	{"id": "std", "name": "Standard Stock", "tier": 0},
	{"id": "tactical", "name": "Tactical Stock", "tier": 1, "rec": 0.85},
	{"id": "folding", "name": "Folding Stock", "tier": 1, "rec": 0.90, "rld": -0.10},
]
const STOCKS_ROCKET: Array = [
	{"id": "std", "name": "Standard Brace", "tier": 0},
	{"id": "padded", "name": "Padded Brace", "tier": 1, "rec": 0.85},
	{"id": "folding", "name": "Folding Brace", "tier": 1, "rec": 0.90, "rld": -0.10},
]
const SHELLS_GRENADE: Array = [
	{"id": "frag", "name": "Frag Shell", "tier": 0},
	{"id": "heavy", "name": "Heavy Frag Shell", "tier": 1, "dmg": 1.15, "radius": 0.90},
	{"id": "cluster", "name": "Cluster Shell", "tier": 2, "radius": 1.25, "dmg": 0.90},
]

const MAGS_GUN: Array = [
	{"id": "std", "name": "Standard Mag", "tier": 0},
	{"id": "extended", "name": "Extended Mag", "tier": 1, "mag_pct": 0.50, "rld": 0.20},
	{"id": "drum", "name": "Drum Mag", "tier": 2, "mag_pct": 1.00, "rld": 0.50, "rec": 1.05},
]
const MAGS_ROCKET: Array = [
	{"id": "single", "name": "Single Shot", "tier": 0},
	{"id": "dual", "name": "Dual Tube", "tier": 1, "mag_add": 1, "rld": 0.30},
	{"id": "triple", "name": "Triple Tube", "tier": 2, "mag_add": 2, "rld": 0.60},
]
const CHARGES_GRENADE: Array = [
	{"id": "std", "name": "Standard Charge", "tier": 0},
	{"id": "heavy", "name": "Heavy Charge", "tier": 1, "dmg": 1.20, "fuse": 0.5},
	{"id": "light", "name": "Light Charge", "tier": 1, "dmg": 0.85, "fuse": -0.5, "fr": 0.85},
]

const SCOPES_GUN: Array = [
	{"id": "none", "name": "No Sight", "tier": 0},
	{"id": "reddot", "name": "Red Dot", "tier": 1, "spr": -0.004},
	{"id": "scope4x", "name": "4x Scope", "tier": 1, "spr": -0.006, "rng": 1.20, "rld": 0.15},
	{"id": "scope8x", "name": "8x Scope", "tier": 2, "spr": -0.008, "rng": 1.35, "rld": 0.25},
]
const AIDS_GRENADE: Array = [
	{"id": "none", "name": "No Throw Aid", "tier": 0},
	{"id": "grip", "name": "Grip Tape", "tier": 1, "fr": 0.85},
	{"id": "band", "name": "Range Band", "tier": 1, "radius": 1.10},
	{"id": "weighted", "name": "Weighted Core", "tier": 2, "dmg": 1.10, "fuse": 0.20},
]

## Colours: cosmetic ONLY — no stat modifiers, by design.
const COLOURS: Array = [
	{"id": "tan", "name": "Desert Tan", "tier": 0, "color": Color(0.76, 0.66, 0.45)},
	{"id": "olive", "name": "Olive Drab", "tier": 0, "color": Color(0.35, 0.38, 0.22)},
	{"id": "gunmetal", "name": "Gunmetal", "tier": 0, "color": Color(0.25, 0.26, 0.29)},
	{"id": "arctic", "name": "Arctic White", "tier": 1, "color": Color(0.88, 0.89, 0.90)},
	{"id": "crimson", "name": "Crimson", "tier": 1, "color": Color(0.55, 0.12, 0.14)},
]

## Slot labels per family (the grenade family re-labels the same
## four slots to fuse / shell / charge / throw aid).
const SLOT_LABELS: Dictionary = {
	"grenade": ["Fuse", "Shell", "Charge", "Throw Aid"],
}
const SLOT_LABELS_DEFAULT: Array[String] = ["Barrel", "Stock", "Magazine", "Scope"]

## Real base models on disk today (res://assets/models/). Empty
## string = no .glb for this family yet.
const MODEL_BASE: Dictionary = {
	"rifle": "res://assets/models/weapon_rifle.glb",
	"pistol": "res://assets/models/weapon_pistol.glb",
	"shotgun": "res://assets/models/weapon_shotgun.glb",
	"smg": "res://assets/models/weapon_smg.glb",
	"rocket": "res://assets/models/weapon_rocket.glb",
	"grenade": "",
	"sniper": "",
	"lmg": "",
}
## Documented fallback base until the models specialist ships the
## missing .glb files. "" = no fallback either (grenade is
## procedural in grenade.gd, so it needs none).
const MODEL_FALLBACK: Dictionary = {
	"sniper": "res://assets/models/weapon_rifle.glb",
	"lmg": "res://assets/models/weapon_rifle.glb",
}

const ICONS: Dictionary = {
	"rifle": "res://assets/icons/rifle.png",
	"pistol": "res://assets/icons/pistol.png",
	"shotgun": "res://assets/icons/shotgun.png",
	"smg": "res://assets/icons/smg.png",
	"rocket": "res://assets/icons/rocket.png",
	"grenade": "res://assets/icons/grenade.png",
	"sniper": "res://assets/icons/weapon.png",
	"lmg": "res://assets/icons/weapon.png",
}

const SLOT_COUNT: int = 5 # barrel, stock, magazine, scope, colour

static var _registry: Dictionary = {}
static var _registry_built: bool = false


## ----------------------------------------------------------------
## Part tables
## ----------------------------------------------------------------

static func _part_tables(family: String) -> Dictionary:
	match family:
		"pistol":
			return {"barrels": BARRELS_PISTOL, "stocks": STOCKS_GUN, "mags": MAGS_GUN, "scopes": SCOPES_GUN}
		"shotgun":
			return {"barrels": BARRELS_SHOTGUN, "stocks": STOCKS_GUN, "mags": MAGS_GUN, "scopes": SCOPES_GUN}
		"rocket":
			return {"barrels": BARRELS_ROCKET, "stocks": STOCKS_ROCKET, "mags": MAGS_ROCKET, "scopes": SCOPES_GUN}
		"grenade":
			return {"barrels": FUSES_GRENADE, "stocks": SHELLS_GRENADE, "mags": CHARGES_GRENADE, "scopes": AIDS_GRENADE}
		_:
			return {"barrels": BARRELS_RIFLE, "stocks": STOCKS_GUN, "mags": MAGS_GUN, "scopes": SCOPES_GUN}


## [barrels, stocks, mags, scopes, colours] counts for one family.
static func option_counts(family: String) -> Array:
	var t: Dictionary = _part_tables(family)
	return [t["barrels"].size(), t["stocks"].size(), t["mags"].size(), t["scopes"].size(), COLOURS.size()]


static func count_variants(family: String) -> int:
	return ForgeRegistry.combo_count(option_counts(family))


static func total_count() -> int:
	var total: int = 0
	for f in FAMILIES:
		total += count_variants(f)
	return total


## ----------------------------------------------------------------
## Building a variant
## ----------------------------------------------------------------

## Deterministic variant from a seed: same (family, seed) always
## yields the same parts, so a match seed reproduces its loot.
static func build_variant(family: String, seed: int) -> Dictionary:
	if not FAMILIES.has(family):
		return {}
	var rng: RandomNumberGenerator = ForgeRegistry.variant_rng(seed)
	var counts: Array = option_counts(family)
	var indices: Array = []
	for c in counts:
		indices.append(rng.randi_range(0, int(c) - 1))
	return build_variant_from_indices(family, indices)


## Deterministic variant from explicit part indices
## [barrel, stock, magazine, scope, colour]. This is what
## get_variant() parses back out of an id, so id <-> variant is
## a pure function with no stored state.
static func build_variant_from_indices(family: String, indices: Array) -> Dictionary:
	if not FAMILIES.has(family) or indices.size() != SLOT_COUNT:
		return {}
	var t: Dictionary = _part_tables(family)
	var counts: Array = option_counts(family)
	for i in range(SLOT_COUNT):
		if int(indices[i]) < 0 or int(indices[i]) >= int(counts[i]):
			return {}
	var barrel: Dictionary = t["barrels"][int(indices[0])]
	var stock: Dictionary = t["stocks"][int(indices[1])]
	var mag_opt: Dictionary = t["mags"][int(indices[2])]
	var scope: Dictionary = t["scopes"][int(indices[3])]
	var colour: Dictionary = COLOURS[int(indices[4])]
	var base: Dictionary = FAMILY_BASE[family]

	# --- Apply part modifiers in slot order. ---
	var dmg: float = float(base["dmg"])
	var rng_m: float = float(base["rng"])
	var fr: float = float(base["fr"])
	var mag_n: float = float(base["mag"])
	var rld: float = float(base["rld"])
	var spr: float = float(base["spr"])
	var rec: float = 1.0
	var fuse: float = float(base.get("fuse", 0.0))
	var radius: float = float(base.get("radius", 0.0))
	for opt in [barrel, stock, mag_opt, scope]:
		dmg *= float(opt.get("dmg", 1.0))
		rng_m *= float(opt.get("rng", 1.0))
		fr *= float(opt.get("fr", 1.0))
		rec *= float(opt.get("rec", 1.0))
		spr += float(opt.get("spr", 0.0))
		mag_n = mag_n * (1.0 + float(opt.get("mag_pct", 0.0))) + float(opt.get("mag_add", 0.0))
		rld += float(opt.get("rld", 0.0))
		fuse += float(opt.get("fuse", 0.0))
		radius *= float(opt.get("radius", 1.0))

	# --- Clamps (see header formula). ---
	var pellets: int = int(base["pellets"])
	if pellets > 1:
		dmg = ForgeRegistry.clamp_stat(dmg, 4.0, 12.0) # per-pellet
	else:
		dmg = ForgeRegistry.clamp_stat(dmg, 5.0, 120.0)
	rng_m = ForgeRegistry.clamp_stat(rng_m, 20.0, 300.0)
	fr = ForgeRegistry.clamp_stat(fr, 0.05, 2.0)
	spr = ForgeRegistry.clamp_stat(spr, 0.001, 0.09)
	mag_n = ForgeRegistry.clamp_stat(mag_n, 1.0, 150.0)
	rld = ForgeRegistry.clamp_stat(rld, 0.8, 4.0)
	fuse = ForgeRegistry.clamp_stat(fuse, 0.15, 4.0)
	radius = ForgeRegistry.clamp_stat(radius, 4.0, 12.0)
	var kick: float = ForgeRegistry.clamp_stat(float(base["kick"]) * rec, 0.0, 0.08)
	var yaw: float = ForgeRegistry.clamp_stat(float(base["yaw"]) * rec, 0.0, 0.03)

	# --- Fairness guard: DPS cap at 125% of the family base DPS. ---
	if family != "grenade":
		var base_dps: float = float(base["dmg"]) * float(pellets) / float(base["fr"])
		var dps: float = dmg * float(pellets) / fr
		if dps > base_dps * 1.25:
			dmg *= (base_dps * 1.25) / dps
			dmg = maxf(dmg, 5.0 if pellets == 1 else 4.0)

	# --- Rarity: sum of part tiers (colour counts too). Cosmetic. ---
	var score: int = int(barrel.get("tier", 0)) + int(stock.get("tier", 0)) + int(mag_opt.get("tier", 0)) + int(scope.get("tier", 0)) + int(colour.get("tier", 0))
	var rarity: String = ForgeRegistry.rarity_for(score)

	var variant_id: String = ForgeRegistry.build_id(family, indices)
	var labels: Array = SLOT_LABELS.get(family, SLOT_LABELS_DEFAULT)
	var model: Dictionary = _model_spec(family, barrel, stock, mag_opt, scope, colour, labels)

	var v: Dictionary = {
		"id": variant_id,
		"name": _variant_name(family, barrel, stock, mag_opt, scope, colour),
		"family": family,
		"base_weapon_id": family, # id to look up in WeaponsData.WEAPONS
		"parts": {"barrel": barrel["id"], "stock": stock["id"], "magazine": mag_opt["id"], "scope": scope["id"], "colour": colour["id"]},
		"part_names": {"barrel": barrel["name"], "stock": stock["name"], "magazine": mag_opt["name"], "scope": scope["name"], "colour": colour["name"]},
		"damage": dmg, "fire_rate": fr, "mag": int(round(mag_n)),
		"reload_time": rld, "range": rng_m, "spread": spr,
		"pellets": pellets, "auto": bool(base["auto"]),
		"pitch": float(base["pitch"]), "loud": float(base["loud"]),
		"recoil_kick": kick, "recoil_yaw": yaw,
		"recoil_recovery": float(base["recov"]),
		"bloom_per_shot": float(base["bloom"]),
		"bloom_max": float(base["bloom_max"]),
		"bloom_recovery": float(base["bloom_rec"]),
		"muzzle_scale": float(base["muzzle"]),
		"tracer_width": float(base["tw"]),
		"tracer_lifetime": float(base["tl"]),
		"radius": radius, "fuse": fuse,
		"throwable": family == "grenade",
		"dps": dmg * float(pellets) / fr if family != "grenade" else dmg,
		"ammo_type": "%s_ammo" % family if family != "grenade" else "grenade",
		"icon": String(ICONS[family]),
		"model": model,
		"rarity": rarity,
	}
	return v


static func _variant_name(family: String, barrel: Dictionary, stock: Dictionary, mag_opt: Dictionary, scope: Dictionary, colour: Dictionary) -> String:
	var display: String = String(FAMILY_NAMES[family])
	if String(barrel["id"]) != "std" and String(barrel["id"]) != "single" and String(barrel["id"]) != "timed2" and String(barrel["id"]) != "frag":
		# Barrel adjective in front: "Long Desert Rifle".
		display = "%s %s" % [String(barrel["name"]).replace(" Barrel", "").replace(" Tube", "").replace(" Fuse", ""), display]
	var extras: Array[String] = []
	if String(stock["id"]) != "std":
		extras.append(String(stock["name"]))
	if String(mag_opt["id"]) != "std" and String(mag_opt["id"]) != "single":
		extras.append(String(mag_opt["name"]))
	if String(scope["id"]) != "none":
		extras.append(String(scope["name"]))
	extras.append(String(colour["name"]))
	return "%s — %s" % [display, ", ".join(extras)]


## Model-parts spec. `has_part_meshes` is false TODAY for every
## family: the .glb files on disk are single-mesh exports with no
## named part submeshes. part_meshes lists the INTENDED slots the
## models specialist should build to; the loader must currently
## tint the whole base model with `colour` and ignore part_meshes.
static func _model_spec(family: String, barrel: Dictionary, stock: Dictionary, mag_opt: Dictionary, scope: Dictionary, colour: Dictionary, labels: Array) -> Dictionary:
	var base_glb: String = String(MODEL_BASE.get(family, ""))
	var fallback_glb: String = String(MODEL_FALLBACK.get(family, ""))
	var has_real_base: bool = base_glb != ""
	var part_meshes: Array[String] = [
		"%s/%s" % [labels[0], barrel["id"]],
		"%s/%s" % [labels[1], stock["id"]],
		"%s/%s" % [labels[2], mag_opt["id"]],
		"%s/%s" % [labels[3], scope["id"]],
	]
	return {
		"base_glb": base_glb,
		"fallback_glb": fallback_glb,
		"effective_glb": base_glb if has_real_base else fallback_glb,
		"part_meshes": part_meshes,
		"has_real_base": has_real_base,
		"has_part_meshes": false,
		"colour": colour["color"],
		"colour_name": colour["name"],
		"fallback_note": "No .glb for this family yet; use fallback_glb (or procedural mesh for grenade) until the models specialist ships it." if not has_real_base else "",
	}


## ----------------------------------------------------------------
## Registry API
## ----------------------------------------------------------------

static func get_variant(variant_id: String) -> Dictionary:
	var parsed: Dictionary = ForgeRegistry.parse_id(variant_id)
	if parsed.is_empty():
		return {}
	var family: String = String(parsed["prefix"])
	return build_variant_from_indices(family, parsed["indices"])


static func _ensure_registry() -> void:
	if _registry_built:
		return
	for family in FAMILIES:
		var counts: Array = option_counts(family)
		for b in range(int(counts[0])):
			for s in range(int(counts[1])):
				for m in range(int(counts[2])):
					for sc in range(int(counts[3])):
						for c in range(int(counts[4])):
							var v: Dictionary = build_variant_from_indices(family, [b, s, m, sc, c])
							_registry[v["id"]] = v
	_registry_built = true


static func list_variants(family: String) -> Array:
	_ensure_registry()
	var out: Array = []
	for key in _registry.keys():
		if String(_registry[key]["family"]) == family:
			out.append(_registry[key])
	return out


static func enumerate_all() -> Array:
	_ensure_registry()
	return _registry.values()


static func random_variant(rng: RandomNumberGenerator) -> Dictionary:
	var family: String = FAMILIES[rng.randi_range(0, FAMILIES.size() - 1)]
	var counts: Array = option_counts(family)
	var indices: Array = []
	for c in counts:
		indices.append(rng.randi_range(0, int(c) - 1))
	return build_variant_from_indices(family, indices)


## "8 families x 540 = 4320" for the README. Exact, from the parts.
static func registry_report() -> String:
	var lines: Array[String] = []
	for f in FAMILIES:
		var counts: Array = option_counts(f)
		var per: int = count_variants(f)
		lines.append("  %s: %d barrels x %d stocks x %d mags x %d scopes x %d colours = %d" % [f, counts[0], counts[1], counts[2], counts[3], counts[4], per])
	lines.append(ForgeRegistry.count_line("WEAPONS", FAMILIES.size(), count_variants("rifle"), total_count()))
	lines.append("  (parametric: base models + parts, NOT %d hand-made models)" % total_count())
	return ForgeRegistry.report_block("WEAPON FORGE", lines)


## ----------------------------------------------------------------
## How the four gameplay flows consume a variant (integration
## contract — the integration specialist wires these in; this file
## only defines the data + the lookup). See also the exact lines
## in the handoff report.
##
## PICK UP (pickup.gd / player.gd _on_pickup, ~line 1042):
##   pickup_type stays "weapon_<variant_id>" (e.g.
##   "weapon_rifle_b1_s0_m2_sc1_c3"). player.gd currently does
##   owned_weapons.append(weapon_id) and +30 reserve ammo; the
##   integration adds: if WeaponForge.get_variant(id) is not
##   empty, store the full variant dict on the player instead of
##   relying on WeaponsData.get_weapon(id) (which would fall back
##   to the rifle for unknown ids).
##
## SHOOT (player.gd shooting code, ~lines 654/830/1337):
##   every WeaponsData.get_weapon(current_weapon) call must first
##   try WeaponForge.get_variant(current_weapon); a forge variant
##   dict carries the SAME keys (damage, fire_rate, mag,
##   reload_time, range, spread, pellets, auto, pitch, loud +
##   all feel keys), so it is a drop-in replacement. Grenade
##   variants (throwable == true) are NOT shot: G throws them via
##   grenade.gd with damage/radius/fuse from the variant.
##
## DROP (player.gd ~line 1092, pickup.setup("weapon_" + dropped)):
##   unchanged — the dropped variant id round-trips through the
##   pickup: pickup.setup("weapon_" + variant_id, 30) recreates
##   the same variant on the next pick-up.
##
## BURY (NO interface exists yet — honest gap):
##   there is no bury / buried-stash code in the project today
##   (grep for "bury" finds nothing). The forge is ready for it:
##   a buried stash stores the variant id string only (e.g. in a
##   buried_stash node or the treasure_map system); digging it up
##   calls WeaponForge.get_variant(stored_id) to restore the exact
##   variant. The integration specialist must add the stash node
##   + dig interaction; this file does not invent one.
## ----------------------------------------------------------------
