class_name ForgeRegistry
extends RefCounted
## Shared helpers for the WorldForge parametric builders
## (WeaponForge + VehicleForge). Data + maths only — no nodes,
## no scene-tree access, no file I/O, so it is safe to use from
## headless tests and from any script.
##
## HONEST COUNTING RULE (this file enforces it):
##   total variants = product of the option counts of every slot.
##   A forge may NOT claim more variants than its parts multiply
##   to. `combo_count()` is the single source of truth, and both
##   forges print `families x parts = total` from it so the README
##   numbers are verifiable by re-running the test script.
##
## All designs are original. No branded / real-world models, no
## logos, no copied art, assets or code from any commercial game.

## ----------------------------------------------------------------
## Seeded RNG
## ----------------------------------------------------------------

## One deterministic RNG per match seed. Two forges given the same
## seed produce the same variant stream, so a match can be replayed
## / reproduced from its seed alone.
static func make_rng(match_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = match_seed
	return rng


## Deterministic per-variant RNG: same (family/body, seed) always
## builds the same variant, even across runs and devices.
static func variant_rng(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	# Mix the seed so neighbouring seeds do not produce neighbouring
	# part picks (a plain sequential seed would correlate them).
	rng.seed = (seed * 2654435761) % 2147483647
	return rng


## ----------------------------------------------------------------
## Counting (the honesty rule)
## ----------------------------------------------------------------

## Product of every slot's option count. Pass the raw counts, e.g.
## [3, 3, 3, 4, 5] -> 540.
static func combo_count(option_counts: Array) -> int:
	var total: int = 1
	for c in option_counts:
		total *= int(c)
	return total


## "8 families x 540 = 4320" style line for the README / test output.
static func count_line(label: String, group_count: int, per_group: int, total: int) -> String:
	return "%s: %d groups x %d variants/group = %d total variants" % [label, group_count, per_group, total]


## ----------------------------------------------------------------
## Variant ids
## ----------------------------------------------------------------

## Index-encoded id, e.g. weapons: "rifle_b1_s0_m2_sc1_c3";
## vehicles: "suv_c2_ch1_e0_l2". Indices (not names) keep ids
## short, stable, and parseable; names are derived, never stored.
## `keys` are the per-slot letter prefixes for this forge.
static func build_id(prefix: String, indices: Array, keys: Array = ["b", "s", "m", "sc", "c"]) -> String:
	var parts: Array[String] = [prefix]
	for i in range(indices.size()):
		var key: String = String(keys[i]) if i < keys.size() else "x%d" % i
		parts.append("%s%d" % [key, int(indices[i])])
	return "_".join(parts)


## Reverse of build_id: returns {"prefix": String, "indices": Array[int]}.
## Returns an empty Dictionary when the id does not parse.
static func parse_id(variant_id: String) -> Dictionary:
	var tokens: PackedStringArray = variant_id.split("_")
	if tokens.size() < 2:
		return {}
	var out: Dictionary = {"prefix": tokens[0], "indices": []}
	var idx: Array[int] = []
	for t in tokens.slice(1):
		var num: String = ""
		for ch in t:
			if ch >= "0" and ch <= "9":
				num += ch
		if num == "":
			return {}
		idx.append(int(num))
	out["indices"] = idx
	return out


## ----------------------------------------------------------------
## Stat helpers
## ----------------------------------------------------------------

static func clamp_stat(value: float, minimum: float, maximum: float) -> float:
	return clampf(value, minimum, maximum)


## Rarity tier from a 0..10 "exoticness" score (sum of the picked
## parts' tier weights). Cosmetic / loot-weighting only — it never
## changes stats, so a rare variant is never pay-to-win.
static func rarity_for(score: int) -> String:
	if score >= 8:
		return "epic"
	if score >= 5:
		return "rare"
	if score >= 2:
		return "uncommon"
	return "common"


## ----------------------------------------------------------------
## Reporting
## ----------------------------------------------------------------

## One block of text the test script prints and the README quotes.
## `lines` are already-formatted "families x parts = total" strings.
static func report_block(title: String, lines: Array[String]) -> String:
	var out: Array[String] = ["=== %s ===" % title]
	out.append_array(lines)
	return "\n".join(out)
