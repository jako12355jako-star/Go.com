class_name CharacterForge
extends RefCounted
## Character Forge (WorldForge W2) — parametric character variants
## for Battle Royale "Desert Storm" (Godot 4.7.2).
##
## HONEST ENGINEERING — read this first:
##   Hundreds/thousands of variants are produced by a PARAMETRIC
##   builder over a small set of REAL original Blender .glb bodies
##   (3 fighter bodies + 3 civilian bodies, all built by the models
##   specialist from Blender primitives in
##   assets/models/src/build_models.py — no copied game assets).
##   Faces / hair / clothes / gear / skins are material colours,
##   node scales and node visibility applied to the named nodes of
##   those .glb files — NOT new sculpts. The registry counts below
##   are the exact cartesian products of the part tables, so every
##   number is verifiable by counting the tables.
##
## MODEL DEPENDENCY (verified 2026-12-02):
##   * res://assets/models/character_falcon.glb — EXISTS on disk
##   * res://assets/models/character_viper.glb  — EXISTS on disk
##   * res://assets/models/character_titan.glb  — EXISTS on disk
##   * res://assets/models/civilian_man.glb     — EXISTS on disk
##   * res://assets/models/civilian_woman.glb   — EXISTS on disk
##   * res://assets/models/civilian_elder.glb   — EXISTS on disk
##   There is NO scripts/model_loader.gd in the project (checked
##   2026-12-02), so the forge does NOT depend on a
##   load_character(variant) / load_civilian(kind) API. It uses the
##   same direct-load pattern civilian.gd already uses:
##   FileAccess.file_exists(path) -> load(path) as PackedScene.
##   FALLBACK: if a .glb is ever missing, model_exists() is false
##   and apply_to_model() is a safe no-op — the caller keeps its
##   existing placeholder rig (player.gd primitive rig /
##   civilian.gd PlaceholderRig) and nothing crashes. The variant
##   data itself is still valid; only the .glb swap is deferred.
##
## ROLES:
##   "playable" / "bot" — fighters, same 23,328-variant pool
##     (body x face x hair x clothes x gear x skin).
##   "civilian_man" / "civilian_woman" / "civilian_elder" —
##   1,280 variants each.
##   Distinct variants total: 23,328 + 3 x 1,280 = 27,168.
##   Sum across all five roles: 50,496 (fighter pool counted once
##   per fighter role — see counts_report()).
##
## STAT BALANCE (verified against player.gd 2026-12-02):
##   player.gd currently applies NO per-build stat differences —
##   Falcon / Viper / Titan all share base_speed 6.0, sprint 9.5,
##   max_health 100. The forge's modifiers are small, SYMMETRIC
##   trade-offs (+/-5%, no net advantage, no pay-to-win):
##   Falcon faster/lighter (speed x1.05, health x0.95),
##   Viper neutral (x1.00 / x1.00),
##   Titan slower/tougher (speed x0.95, health x1.05).
##   They are DATA ONLY until the integration specialist applies
##   them at spawn (see INTEGRATION below). Civilians: x1.00.
##
## NO-CHILDREN RULE (user order 2026-12-02): children do not
## exist in this game at all — civilians are adult men and
## women only (elders count as adults). There is no child
## role, no child body, no child scale and no child flag
## anywhere in this file.
##
## INTEGRATION (design only — this file edits nothing else):
##   1. Character selection (main.gd): _select_character(idx)
##      today sets Network.character_variant = idx (0-2).
##      Forge step: v = CharacterForge.variant_at("playable",
##      ui_index)  (or build_variant("playable", seed)); keep
##      Network.character_variant = v["body_index"] (wire format
##      unchanged) and add Network.forge_variant_id = v["id"]
##      (new String var in network.gd). In world.gd
##      _spawn_player, after player.set("variant_index", ...),
##      add: player.apply_forge_variant(CharacterForge
##      .get_variant(Network.forge_variant_id)) — a NEW method
##      the integration specialist adds to player.gd that applies
##      v["player_variant"] colours via the _set_part_color /
##      _set_part_size / _set_part_pos helpers _apply_variant
##      already uses, and multiplies base_speed / max_health by
##      v["speed_mult"] / v["health_mult"].
##   2. Bot spawning (world.gd _spawn_bots): after
##      add_child(bot), add: var v = CharacterForge.random_bot();
##      bot.set("forge_variant", v) — a NEW var + apply method
##      in bot.gd that recolours its primitive rig from
##      v["clothes"] / v["skin"], sets scale = v["scale"], and
##      applies v["speed_mult"] / v["health_mult"] to _speed /
##      health. Until bot.gd gains it, bots keep their current
##      red-shirt primitive rig (no behaviour change).
##   3. Civilian spawning (civilian_manager.gd _spawn_civilians):
##      after civ.setup(i, kind, house, money, items, reward),
##      add: var v = CharacterForge.random_civilian(kind);
##      CharacterForge.apply_to_model(v,
##      civ.get_node_or_null("CivilianModel")) — civilian.gd
##      names the loaded .glb instance "CivilianModel"; when the
##      .glb is absent the placeholder rig stays and
##      apply_to_model() safely does nothing (it only touches
##   .glb orientation: characters face Godot +Z (build_models.py),
##   same as player.gd rigs — spawn rotation unchanged
##   (rotation.y = 0 unless the spawner rotates the node).
##   Scale: use v["scale"] on the spawned node (fighters:
##   Vector3(width, height / 1.8, width), same formula as
##   player.gd _apply_variant; civilians: uniform height/1.8).
##
## All functions are static; the registry is computed from the
## part tables by mixed-radix indexing — no 28k-dict preload.

# ------------------------------------------------------------------
# Roles / kinds
# ------------------------------------------------------------------
const ROLE_PLAYABLE := "playable"
const ROLE_BOT := "bot"
const ROLE_CIV_MAN := "civilian_man"
const ROLE_CIV_WOMAN := "civilian_woman"
const ROLE_CIV_ELDER := "civilian_elder"
const ROLES: Array[String] = [ROLE_PLAYABLE, ROLE_BOT, ROLE_CIV_MAN, ROLE_CIV_WOMAN, ROLE_CIV_ELDER]
const CIVILIAN_ROLES: Array[String] = [ROLE_CIV_MAN, ROLE_CIV_WOMAN, ROLE_CIV_ELDER]
const KIND_TO_ROLE: Dictionary = {
	"man": ROLE_CIV_MAN, "woman": ROLE_CIV_WOMAN,
	"elder": ROLE_CIV_ELDER,
}
const ROLE_TO_KIND: Dictionary = {
	ROLE_CIV_MAN: "man", ROLE_CIV_WOMAN: "woman",
	ROLE_CIV_ELDER: "elder",
}

# ------------------------------------------------------------------
# Base bodies — real .glb files (verified on disk 2026-12-02).
# Heights/widths match player.gd VARIANTS (Falcon 1.95/0.85,
# Viper 1.80/1.0, Titan 1.75/1.3) and civilian.gd KIND_HEIGHT
# (man 1.8, woman 1.68, elder 1.62).
# ------------------------------------------------------------------
const FIGHTER_BODIES: Array[Dictionary] = [
	{"id": "falcon", "name": "Falcon", "glb": "res://assets/models/character_falcon.glb",
		"height": 1.95, "width": 0.85, "speed_mult": 1.05, "health_mult": 0.95,
		"helmet_kind": 0, "beard": false, "body_index": 0,
		"blurb": "tall / slim — fastest, lightest"},
	{"id": "viper", "name": "Viper", "glb": "res://assets/models/character_viper.glb",
		"height": 1.80, "width": 1.0, "speed_mult": 1.0, "health_mult": 1.0,
		"helmet_kind": 1, "beard": false, "body_index": 1,
		"blurb": "medium build — balanced"},
	{"id": "titan", "name": "Titan", "glb": "res://assets/models/character_titan.glb",
		"height": 1.75, "width": 1.3, "speed_mult": 0.95, "health_mult": 1.05,
		"helmet_kind": 2, "beard": true, "body_index": 2,
		"blurb": "heavy build — slowest, toughest"},
]

const CIVILIAN_BODIES: Array[Dictionary] = [
	{"id": "man", "name": "Man", "kind": "man", "glb": "res://assets/models/civilian_man.glb",
		"height": 1.8, "speed_mult": 1.0, "health_mult": 1.0},
	{"id": "woman", "name": "Woman", "kind": "woman", "glb": "res://assets/models/civilian_woman.glb",
		"height": 1.68, "speed_mult": 1.0, "health_mult": 1.0},
	{"id": "elder", "name": "Elder", "kind": "elder", "glb": "res://assets/models/civilian_elder.glb",
		"height": 1.62, "speed_mult": 1.0, "health_mult": 1.0},
]

# ------------------------------------------------------------------
# FIGHTER PART TABLES (all 6 axes apply to every fighter body —
# every node used below exists in all three fighter .glb files:
# EyeL/EyeR, Hair, Chest, Vest, VestBack, VestStripe, Belt,
# BeltBuckle, LegThighL/R, LegShinL/R, BootL/R, BootSoleL/R,
# GloveL/R, ShoulderL/R, KneePadL/R, VestPouchL/R, Backpack,
# BackpackPocket, BackpackRoll, Head, Neck, HandL/R, ArmForeL/R,
# ArmUpperL/R, Nose. Headgear (Headband / Cap / Helmet) is body
# identity, not a gear axis, so it is never toggled here.)
# ------------------------------------------------------------------
# Faces: eye colour + eye scale (material/colour on EyeL/EyeR).
const FIGHTER_FACES: Array[Dictionary] = [
	{"id": "f0", "name": "Desert Brown", "eye_color": Color(0.25, 0.15, 0.08), "eye_scale": 1.0},
	{"id": "f1", "name": "Olive Green", "eye_color": Color(0.15, 0.30, 0.12), "eye_scale": 1.0},
	{"id": "f2", "name": "Storm Grey", "eye_color": Color(0.35, 0.38, 0.42), "eye_scale": 1.1},
	{"id": "f3", "name": "Amber", "eye_color": Color(0.55, 0.35, 0.08), "eye_scale": 0.95},
	{"id": "f4", "name": "Deep Black", "eye_color": Color(0.05, 0.04, 0.03), "eye_scale": 1.05},
	{"id": "f5", "name": "Hazel", "eye_color": Color(0.35, 0.25, 0.10), "eye_scale": 0.9},
]
# Hair: colour + length scale on the Hair node (all 3 bodies).
const FIGHTER_HAIR: Array[Dictionary] = [
	{"id": "h0", "name": "Buzz Cut", "color": Color(0.08, 0.06, 0.04), "length": 0.5},
	{"id": "h1", "name": "Short Black", "color": Color(0.05, 0.04, 0.03), "length": 1.0},
	{"id": "h2", "name": "Short Brown", "color": Color(0.25, 0.16, 0.09), "length": 1.0},
	{"id": "h3", "name": "Shoulder-Length", "color": Color(0.10, 0.07, 0.04), "length": 1.45},
	{"id": "h4", "name": "Grey Streak", "color": Color(0.55, 0.55, 0.55), "length": 1.0},
	{"id": "h5", "name": "Auburn", "color": Color(0.45, 0.20, 0.08), "length": 1.15},
]
# Clothes: outfit colour sets (shirt / vest / pants / accent / boots).
const FIGHTER_CLOTHES: Array[Dictionary] = [
	{"id": "c0", "name": "Desert Sand", "shirt": Color(0.72, 0.62, 0.42), "vest": Color(0.45, 0.38, 0.22), "pants": Color(0.45, 0.38, 0.26), "accent": Color(0.91, 0.69, 0.29), "boots": Color(0.28, 0.20, 0.12)},
	{"id": "c1", "name": "Olive Drab", "shirt": Color(0.30, 0.36, 0.18), "vest": Color(0.20, 0.24, 0.12), "pants": Color(0.25, 0.28, 0.16), "accent": Color(0.55, 0.60, 0.30), "boots": Color(0.15, 0.12, 0.08)},
	{"id": "c2", "name": "Night Black", "shirt": Color(0.12, 0.12, 0.14), "vest": Color(0.08, 0.08, 0.10), "pants": Color(0.10, 0.10, 0.12), "accent": Color(0.75, 0.75, 0.80), "boots": Color(0.05, 0.05, 0.05)},
	{"id": "c3", "name": "Dune Gold", "shirt": Color(0.85, 0.68, 0.30), "vest": Color(0.55, 0.42, 0.16), "pants": Color(0.40, 0.32, 0.18), "accent": Color(0.95, 0.85, 0.25), "boots": Color(0.30, 0.22, 0.12)},
	{"id": "c4", "name": "Slate Blue", "shirt": Color(0.20, 0.32, 0.48), "vest": Color(0.14, 0.20, 0.30), "pants": Color(0.16, 0.18, 0.22), "accent": Color(0.55, 0.75, 0.95), "boots": Color(0.12, 0.12, 0.14)},
	{"id": "c5", "name": "Rust Red", "shirt": Color(0.55, 0.22, 0.12), "vest": Color(0.35, 0.16, 0.10), "pants": Color(0.30, 0.24, 0.20), "accent": Color(0.95, 0.60, 0.20), "boots": Color(0.18, 0.12, 0.08)},
]
# Gear: visibility sets for nodes present on ALL fighter bodies.
const FIGHTER_GEAR: Array[Dictionary] = [
	{"id": "g0", "name": "Light", "pouches": false, "backpack": false, "roll": false, "kneepads": false},
	{"id": "g1", "name": "Patrol", "pouches": true, "backpack": false, "roll": false, "kneepads": false},
	{"id": "g2", "name": "Scout", "pouches": true, "backpack": false, "roll": false, "kneepads": true},
	{"id": "g3", "name": "Field Kit", "pouches": true, "backpack": true, "roll": false, "kneepads": false},
	{"id": "g4", "name": "Long Range", "pouches": true, "backpack": true, "roll": true, "kneepads": false},
	{"id": "g5", "name": "Full Kit", "pouches": true, "backpack": true, "roll": true, "kneepads": true},
]
# Skins: skin-tone materials for head / neck / hands / arms.
const FIGHTER_SKINS: Array[Dictionary] = [
	{"id": "s0", "name": "Fair", "color": Color(0.92, 0.78, 0.64)},
	{"id": "s1", "name": "Tan", "color": Color(0.85, 0.65, 0.45)},
	{"id": "s2", "name": "Olive", "color": Color(0.72, 0.58, 0.38)},
	{"id": "s3", "name": "Brown", "color": Color(0.55, 0.38, 0.22)},
	{"id": "s4", "name": "Deep Brown", "color": Color(0.38, 0.25, 0.15)},
	{"id": "s5", "name": "Sand", "color": Color(0.80, 0.62, 0.45)},
]

# ------------------------------------------------------------------
# CIVILIAN PART TABLES (per kind; every node used exists in that
# kind's .glb — see the node lists in the header of the test file
# and in build_models.py. Skins are shared across all 4 kinds.)
# ------------------------------------------------------------------
const CIVILIAN_SKINS: Array[Dictionary] = [
	{"id": "s0", "name": "Fair", "color": Color(0.92, 0.78, 0.64)},
	{"id": "s1", "name": "Tan", "color": Color(0.85, 0.65, 0.45)},
	{"id": "s2", "name": "Olive", "color": Color(0.72, 0.58, 0.38)},
	{"id": "s3", "name": "Brown", "color": Color(0.55, 0.38, 0.22)},
]
# Man: face = beard style, hair = ghutra colour, clothes = robe,
# gear = agal x belt visibility.
const MAN_FACES: Array[Dictionary] = [
	{"id": "f0", "name": "Clean-Shaven", "beard": false, "beard_color": Color(0.10, 0.07, 0.04), "eye_color": Color(0.25, 0.15, 0.08)},
	{"id": "f1", "name": "Short Beard", "beard": true, "beard_color": Color(0.10, 0.07, 0.04), "eye_color": Color(0.15, 0.30, 0.12)},
	{"id": "f2", "name": "Full Beard", "beard": true, "beard_color": Color(0.05, 0.04, 0.03), "eye_color": Color(0.35, 0.25, 0.10)},
	{"id": "f3", "name": "Grey Beard", "beard": true, "beard_color": Color(0.65, 0.65, 0.65), "eye_color": Color(0.35, 0.38, 0.42)},
]
const MAN_HAIR: Array[Dictionary] = [
	{"id": "h0", "name": "White Ghutra", "color": Color(0.95, 0.95, 0.92)},
	{"id": "h1", "name": "Red-Check Ghutra", "color": Color(0.75, 0.25, 0.20)},
	{"id": "h2", "name": "Cream Ghutra", "color": Color(0.88, 0.80, 0.62)},
	{"id": "h3", "name": "Black Ghutra", "color": Color(0.10, 0.10, 0.10)},
]
const MAN_CLOTHES: Array[Dictionary] = [
	{"id": "c0", "name": "White Robe", "robe": Color(0.93, 0.92, 0.88), "belt": Color(0.45, 0.35, 0.20)},
	{"id": "c1", "name": "Sand Robe", "robe": Color(0.78, 0.68, 0.50), "belt": Color(0.35, 0.28, 0.16)},
	{"id": "c2", "name": "Olive Robe", "robe": Color(0.45, 0.48, 0.30), "belt": Color(0.25, 0.22, 0.14)},
	{"id": "c3", "name": "Navy Robe", "robe": Color(0.18, 0.22, 0.38), "belt": Color(0.45, 0.35, 0.20)},
	{"id": "c4", "name": "Grey Robe", "robe": Color(0.55, 0.55, 0.58), "belt": Color(0.20, 0.20, 0.22)},
]
const MAN_GEAR: Array[Dictionary] = [
	{"id": "g0", "name": "Agal + Belt", "agal": true, "belt": true},
	{"id": "g1", "name": "Agal Only", "agal": true, "belt": false},
	{"id": "g2", "name": "Belt Only", "agal": false, "belt": true},
	{"id": "g3", "name": "Plain", "agal": false, "belt": false},
]
# Woman: face = eye colour, hair = hijab colour, clothes = dress,
# gear = hijab drape x belt visibility.
const WOMAN_FACES: Array[Dictionary] = [
	{"id": "f0", "name": "Desert Brown", "eye_color": Color(0.25, 0.15, 0.08)},
	{"id": "f1", "name": "Olive Green", "eye_color": Color(0.15, 0.30, 0.12)},
	{"id": "f2", "name": "Storm Grey", "eye_color": Color(0.35, 0.38, 0.42)},
	{"id": "f3", "name": "Amber", "eye_color": Color(0.55, 0.35, 0.08)},
]
const WOMAN_HAIR: Array[Dictionary] = [
	{"id": "h0", "name": "Black Hijab", "color": Color(0.08, 0.08, 0.09)},
	{"id": "h1", "name": "Navy Hijab", "color": Color(0.15, 0.20, 0.38)},
	{"id": "h2", "name": "Plum Hijab", "color": Color(0.45, 0.22, 0.38)},
	{"id": "h3", "name": "Sand Hijab", "color": Color(0.78, 0.68, 0.50)},
]
const WOMAN_CLOTHES: Array[Dictionary] = [
	{"id": "c0", "name": "Plum Dress", "robe": Color(0.55, 0.25, 0.45), "belt": Color(0.85, 0.75, 0.60)},
	{"id": "c1", "name": "Teal Dress", "robe": Color(0.15, 0.45, 0.45), "belt": Color(0.85, 0.75, 0.60)},
	{"id": "c2", "name": "Navy Dress", "robe": Color(0.18, 0.22, 0.42), "belt": Color(0.70, 0.65, 0.55)},
	{"id": "c3", "name": "Olive Dress", "robe": Color(0.40, 0.45, 0.28), "belt": Color(0.85, 0.75, 0.60)},
	{"id": "c4", "name": "Rust Dress", "robe": Color(0.60, 0.28, 0.18), "belt": Color(0.70, 0.65, 0.55)},
]
const WOMAN_GEAR: Array[Dictionary] = [
	{"id": "g0", "name": "Drape + Belt", "drape": true, "belt": true},
	{"id": "g1", "name": "Drape Only", "drape": true, "belt": false},
	{"id": "g2", "name": "Belt Only", "drape": false, "belt": true},
	{"id": "g3", "name": "Plain", "drape": false, "belt": false},
]
# Elder: face = beard/moustache, hair = plain cap colour,
# clothes = robe, gear = cane x belt visibility.
const ELDER_FACES: Array[Dictionary] = [
	{"id": "f0", "name": "Grey Beard", "beard": true, "beard_color": Color(0.65, 0.65, 0.65), "moustache": false, "eye_color": Color(0.25, 0.15, 0.08)},
	{"id": "f1", "name": "White Beard", "beard": true, "beard_color": Color(0.92, 0.92, 0.90), "moustache": false, "eye_color": Color(0.35, 0.38, 0.42)},
	{"id": "f2", "name": "Moustache Only", "beard": false, "beard_color": Color(0.65, 0.65, 0.65), "moustache": true, "eye_color": Color(0.15, 0.30, 0.12)},
	{"id": "f3", "name": "Clean + Cap", "beard": false, "beard_color": Color(0.65, 0.65, 0.65), "moustache": false, "eye_color": Color(0.55, 0.35, 0.08)},
]
const ELDER_HAIR: Array[Dictionary] = [
	{"id": "h0", "name": "White Cap", "color": Color(0.93, 0.93, 0.90)},
	{"id": "h1", "name": "Cream Cap", "color": Color(0.88, 0.80, 0.62)},
	{"id": "h2", "name": "Sand Cap", "color": Color(0.78, 0.68, 0.50)},
	{"id": "h3", "name": "Grey Cap", "color": Color(0.60, 0.60, 0.62)},
]
const ELDER_CLOTHES: Array[Dictionary] = [
	{"id": "c0", "name": "White Robe", "robe": Color(0.93, 0.92, 0.88), "belt": Color(0.45, 0.35, 0.20)},
	{"id": "c1", "name": "Cream Robe", "robe": Color(0.88, 0.82, 0.68), "belt": Color(0.35, 0.28, 0.16)},
	{"id": "c2", "name": "Grey Robe", "robe": Color(0.60, 0.60, 0.62), "belt": Color(0.20, 0.20, 0.22)},
	{"id": "c3", "name": "Sand Robe", "robe": Color(0.78, 0.68, 0.50), "belt": Color(0.35, 0.28, 0.16)},
	{"id": "c4", "name": "Olive Robe", "robe": Color(0.45, 0.48, 0.30), "belt": Color(0.25, 0.22, 0.14)},
]
const ELDER_GEAR: Array[Dictionary] = [
	{"id": "g0", "name": "Cane + Belt", "cane": true, "belt": true},
	{"id": "g1", "name": "Cane Only", "cane": true, "belt": false},
	{"id": "g2", "name": "Belt Only", "cane": false, "belt": true},
	{"id": "g3", "name": "Plain", "cane": false, "belt": false},
]

# Original bot callsigns (no copied game characters). The first
# eight match world.gd's bot name list; the rest extend it.
const BOT_CALLSIGNS: Array[String] = [
	"Rex", "Nova", "Blaze", "Ghost", "Hawk", "Storm", "Viper", "Onyx",
	"Dune", "Sirocco", "Ember", "Jasper", "Kestrel", "Orion", "Sable",
	"Zephyr", "Cobalt", "Ridge", "Flint", "Sage", "Wolf", "Harbor",
	"Cinder", "Falcon-Eye",
]
# Civilian first names — same pools as civilian.gd NAMES.
const CIVILIAN_NAMES: Dictionary = {
	"man": ["Omar", "Khalid", "Rashid", "Salem", "Nasser"],
	"woman": ["Amina", "Layla", "Maryam", "Fatima", "Hessa"],
	"elder": ["Abu Omar", "Hajj Salem", "Umm Khalid", "Abu Rashid"],
}

# Exact registry sizes (cartesian products of the tables above).
const FIGHTER_COUNT := 3 * 6 * 6 * 6 * 6 * 6 # 23,328
const CIV_KIND_COUNT := 1 * 4 * 4 * 5 * 4 * 4 # 1,280
const TOTAL_DISTINCT := FIGHTER_COUNT + 3 * CIV_KIND_COUNT # 27,168
const TOTAL_ACROSS_ROLES := 2 * FIGHTER_COUNT + 3 * CIV_KIND_COUNT # 50,496


# ------------------------------------------------------------------
# Registry / counts
# ------------------------------------------------------------------
static func is_fighter_role(role: String) -> bool:
	return role == ROLE_PLAYABLE or role == ROLE_BOT


static func is_civilian_role(role: String) -> bool:
	return CIVILIAN_ROLES.has(role)


static func count_variants(role: String) -> int:
	if is_fighter_role(role):
		return FIGHTER_COUNT
	if is_civilian_role(role):
		return CIV_KIND_COUNT
	return 0


static func total_distinct_variants() -> int:
	return TOTAL_DISTINCT


static func total_across_roles() -> int:
	return TOTAL_ACROSS_ROLES


static func counts_report() -> Dictionary:
	var per_role := {}
	for role in ROLES:
		per_role[role] = count_variants(role)
	return {
		"per_role": per_role,
		"bodies_fighter": FIGHTER_BODIES.size(),
		"bodies_civilian": CIVILIAN_BODIES.size(),
		"faces_fighter": FIGHTER_FACES.size(),
		"hair_fighter": FIGHTER_HAIR.size(),
		"clothes_fighter": FIGHTER_CLOTHES.size(),
		"gear_fighter": FIGHTER_GEAR.size(),
		"skins_fighter": FIGHTER_SKINS.size(),
		"faces_civilian": 4,
		"hair_civilian": 4,
		"clothes_civilian": 5,
		"gear_civilian": 4,
		"skins_civilian": CIVILIAN_SKINS.size(),
		"total_distinct": TOTAL_DISTINCT,
		"total_across_roles": TOTAL_ACROSS_ROLES,
	}


# ------------------------------------------------------------------
# ID encoding — "role:body:face:hair:clothes:gear:skin"
# (indices into the part tables; decodable without a lookup table)
# ------------------------------------------------------------------
static func make_id(role: String, body_idx: int, face_idx: int, hair_idx: int, clothes_idx: int, gear_idx: int, skin_idx: int) -> String:
	return "%s:%d:%d:%d:%d:%d:%d" % [role, body_idx, face_idx, hair_idx, clothes_idx, gear_idx, skin_idx]


static func parse_id(variant_id: String) -> Dictionary:
	var parts: PackedStringArray = variant_id.split(":")
	if parts.size() != 7:
		return {}
	var role: String = parts[0]
	if not ROLES.has(role):
		return {}
	return {
		"role": role,
		"body": int(parts[1]), "face": int(parts[2]), "hair": int(parts[3]),
		"clothes": int(parts[4]), "gear": int(parts[5]), "skin": int(parts[6]),
	}


static func is_valid_id(variant_id: String) -> bool:
	var p: Dictionary = parse_id(variant_id)
	if p.is_empty():
		return false
	return get_variant(variant_id) != {}


# ------------------------------------------------------------------
# Variant construction (mixed-radix decode of the indices)
# ------------------------------------------------------------------
static func get_variant(variant_id: String) -> Dictionary:
	var p: Dictionary = parse_id(variant_id)
	if p.is_empty():
		return {}
	var role: String = String(p["role"])
	var bi: int = int(p["body"])
	var fi: int = int(p["face"])
	var hi: int = int(p["hair"])
	var ci: int = int(p["clothes"])
	var gi: int = int(p["gear"])
	var si: int = int(p["skin"])
	if is_fighter_role(role):
		if bi < 0 or bi >= FIGHTER_BODIES.size():
			return {}
		if fi < 0 or fi >= FIGHTER_FACES.size():
			return {}
		if hi < 0 or hi >= FIGHTER_HAIR.size():
			return {}
		if ci < 0 or ci >= FIGHTER_CLOTHES.size():
			return {}
		if gi < 0 or gi >= FIGHTER_GEAR.size():
			return {}
		if si < 0 or si >= FIGHTER_SKINS.size():
			return {}
		return _build_fighter_variant(role, bi, fi, hi, ci, gi, si)
	if is_civilian_role(role):
		var kind: String = String(ROLE_TO_KIND.get(role, ""))
		var faces: Array = _civ_table(kind, "faces")
		var hair: Array = _civ_table(kind, "hair")
		var clothes: Array = _civ_table(kind, "clothes")
		var gear: Array = _civ_table(kind, "gear")
		if bi != 0 or fi < 0 or fi >= faces.size():
			return {}
		if hi < 0 or hi >= hair.size():
			return {}
		if ci < 0 or ci >= clothes.size():
			return {}
		if gi < 0 or gi >= gear.size():
			return {}
		if si < 0 or si >= CIVILIAN_SKINS.size():
			return {}
		return _build_civilian_variant(role, kind, fi, hi, ci, gi, si)
	return {}


static func variant_at(role: String, index: int) -> Dictionary:
	var total: int = count_variants(role)
	if total <= 0 or index < 0 or index >= total:
		return {}
	if is_fighter_role(role):
		# Mixed radix: body(3) face(6) hair(6) clothes(6) gear(6) skin(6).
		var rest: int = index
		var si: int = rest % 6
		rest /= 6
		var gi: int = rest % 6
		rest /= 6
		var ci: int = rest % 6
		rest /= 6
		var hi: int = rest % 6
		rest /= 6
		var fi: int = rest % 6
		rest /= 6
		var bi: int = rest % 3
		return _build_fighter_variant(role, bi, fi, hi, ci, gi, si)
	# Civilian: body(1) face(4) hair(4) clothes(5) gear(4) skin(4).
	var kind: String = String(ROLE_TO_KIND.get(role, ""))
	var r: int = index
	var si2: int = r % 4
	r /= 4
	var gi2: int = r % 4
	r /= 4
	var ci2: int = r % 5
	r /= 5
	var hi2: int = r % 4
	r /= 4
	var fi2: int = r % 4
	return _build_civilian_variant(role, kind, fi2, hi2, ci2, gi2, si2)


static func list_variants(role: String) -> Array[String]:
	var out: Array[String] = []
	var total: int = count_variants(role)
	for i in range(total):
		out.append(variant_at(role, i)["id"])
	return out


static func build_variant(role: String, seed: int) -> Dictionary:
	if not ROLES.has(role):
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var total: int = count_variants(role)
	if total <= 0:
		return {}
	return variant_at(role, rng.randi_range(0, total - 1))


static func random_variant(role: String, rng: RandomNumberGenerator = null) -> Dictionary:
	if not ROLES.has(role):
		return {}
	var r: RandomNumberGenerator = rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()
	return variant_at(role, r.randi_range(0, count_variants(role) - 1))


static func random_bot(rng: RandomNumberGenerator = null) -> Dictionary:
	return random_variant(ROLE_BOT, rng)


static func random_civilian(kind: String, rng: RandomNumberGenerator = null) -> Dictionary:
	var role: String = String(KIND_TO_ROLE.get(kind, ""))
	if role == "":
		return {}
	return random_variant(role, rng)


static func model_exists(body_glb_path: String) -> bool:
	return FileAccess.file_exists(body_glb_path)


# ------------------------------------------------------------------
# Builders
# ------------------------------------------------------------------
static func _build_fighter_variant(role: String, bi: int, fi: int, hi: int, ci: int, gi: int, si: int) -> Dictionary:
	var body: Dictionary = FIGHTER_BODIES[bi]
	var face: Dictionary = FIGHTER_FACES[fi]
	var hair: Dictionary = FIGHTER_HAIR[hi]
	var clothes: Dictionary = FIGHTER_CLOTHES[ci]
	var gear: Dictionary = FIGHTER_GEAR[gi]
	var skin: Dictionary = FIGHTER_SKINS[si]
	var h: float = float(body["height"])
	var w: float = float(body["width"])
	var vid: String = make_id(role, bi, fi, hi, ci, gi, si)
	var callsign: String = BOT_CALLSIGNS[_hash_index(vid, BOT_CALLSIGNS.size())]
	var vname: String = "%s %s" % [String(body["name"]), callsign]
	if role != ROLE_BOT:
		vname = "%s — %s / %s" % [String(body["name"]), String(clothes["name"]), String(gear["name"])]
	return {
		"id": vid,
		"name": vname,
		"display_name": "%s · %s · %s · %s" % [String(body["name"]), String(face["name"]), String(clothes["name"]), String(gear["name"])],
		"role": role,
		"body": String(body["id"]),
		"body_index": int(body["body_index"]),
		"body_name": String(body["name"]),
		"glb_path": String(body["glb"]),
		"model_exists": model_exists(String(body["glb"])),
		"height": h,
		"scale": Vector3(w, h / 1.8, w),
		"rotation": Vector3.ZERO,
		"face": face.duplicate(),
		"hair": hair.duplicate(),
		"clothes": clothes.duplicate(),
		"gear": gear.duplicate(),
		"skin": skin.duplicate(),
		"is_civilian": false,
		"speed_mult": float(body["speed_mult"]),
		"health_mult": float(body["health_mult"]),
		"apply": _fighter_apply(body, face, hair, clothes, gear, skin),
		"player_variant": _player_variant_dict(body, face, hair, clothes, gear, skin),
	}


static func _build_civilian_variant(role: String, kind: String, fi: int, hi: int, ci: int, gi: int, si: int) -> Dictionary:
	var body: Dictionary = CIVILIAN_BODIES[_civ_body_index(kind)]
	var face: Dictionary = (_civ_table(kind, "faces"))[fi]
	var hair: Dictionary = (_civ_table(kind, "hair"))[hi]
	var clothes: Dictionary = (_civ_table(kind, "clothes"))[ci]
	var gear: Dictionary = (_civ_table(kind, "gear"))[gi]
	var skin: Dictionary = CIVILIAN_SKINS[si]
	var h: float = float(body["height"])
	var vid: String = make_id(role, 0, fi, hi, ci, gi, si)
	var pool: Array = CIVILIAN_NAMES.get(kind, ["Civilian"])
	var person_name: String = String(pool[_hash_index(vid, pool.size())])
	return {
		"id": vid,
		"name": person_name,
		"display_name": "%s (%s) · %s · %s" % [person_name, kind, String(clothes["name"]), String(gear["name"])],
		"role": role,
		"kind": kind,
		"body": kind,
		"body_index": 0,
		"body_name": String(body["name"]),
		"glb_path": String(body["glb"]),
		"model_exists": model_exists(String(body["glb"])),
		"height": h,
		"scale": Vector3.ONE * (h / 1.8),
		"rotation": Vector3.ZERO,
		"face": face.duplicate(),
		"hair": hair.duplicate(),
		"clothes": clothes.duplicate(),
		"gear": gear.duplicate(),
		"skin": skin.duplicate(),
		"is_civilian": true,
		"speed_mult": 1.0,
		"health_mult": 1.0,
		"apply": _civilian_apply(kind, face, hair, clothes, gear, skin),
		"player_variant": {},
	}


static func _civ_body_index(kind: String) -> int:
	for i in range(CIVILIAN_BODIES.size()):
		if String(CIVILIAN_BODIES[i]["id"]) == kind:
			return i
	return 0


static func _civ_table(kind: String, axis: String) -> Array:
	match kind:
		"man":
			match axis:
				"faces": return MAN_FACES
				"hair": return MAN_HAIR
				"clothes": return MAN_CLOTHES
				"gear": return MAN_GEAR
		"woman":
			match axis:
				"faces": return WOMAN_FACES
				"hair": return WOMAN_HAIR
				"clothes": return WOMAN_CLOTHES
				"gear": return WOMAN_GEAR
		"elder":
			match axis:
				"faces": return ELDER_FACES
				"hair": return ELDER_HAIR
				"clothes": return ELDER_CLOTHES
				"gear": return ELDER_GEAR
	return []


# Deterministic small hash of an id string -> index in [0, n).
static func _hash_index(text: String, n: int) -> int:
	var acc: int = 0
	for ch in text:
		acc = (acc * 31 + int(ch.unicode_at(0))) % 1000003
	return acc % n


# ------------------------------------------------------------------
# Apply maps — node-name -> colour / scale / visibility, resolved
# at build time so apply_to_model() is a dumb, safe walker.
# ------------------------------------------------------------------
static func _fighter_apply(_body: Dictionary, face: Dictionary, hair: Dictionary, clothes: Dictionary, gear: Dictionary, skin: Dictionary) -> Dictionary:
	var colors := {}
	var scales := {}
	var visible := {}
	var eye: Color = Color(face["eye_color"])
	colors["EyeL"] = eye
	colors["EyeR"] = eye
	var es: float = float(face["eye_scale"])
	scales["EyeL"] = Vector3.ONE * es
	scales["EyeR"] = Vector3.ONE * es
	colors["Hair"] = Color(hair["color"])
	scales["Hair"] = Vector3(1.0, float(hair["length"]), 1.0)
	var shirt: Color = Color(clothes["shirt"])
	var vest: Color = Color(clothes["vest"])
	var pants: Color = Color(clothes["pants"])
	var accent: Color = Color(clothes["accent"])
	var boots: Color = Color(clothes["boots"])
	colors["Chest"] = shirt
	colors["Vest"] = vest
	colors["VestBack"] = vest
	colors["VestStripe"] = accent
	colors["Belt"] = vest.darkened(0.3)
	colors["BeltBuckle"] = accent
	for n in ["LegThighL", "LegThighR", "LegShinL", "LegShinR"]:
		colors[n] = pants
	for n in ["BootL", "BootR", "BootSoleL", "BootSoleR"]:
		colors[n] = boots
	colors["GloveL"] = vest.darkened(0.2)
	colors["GloveR"] = vest.darkened(0.2)
	colors["ShoulderL"] = vest
	colors["ShoulderR"] = vest
	colors["KneePadL"] = vest.darkened(0.25)
	colors["KneePadR"] = vest.darkened(0.25)
	var sk: Color = Color(skin["color"])
	for n in ["Head", "Neck", "HandL", "HandR", "ArmForeL", "ArmForeR", "ArmUpperL", "ArmUpperR"]:
		colors[n] = sk
	colors["Nose"] = sk.darkened(0.15)
	visible["Vest"] = true
	visible["VestPouchL"] = bool(gear["pouches"])
	visible["VestPouchR"] = bool(gear["pouches"])
	visible["Backpack"] = bool(gear["backpack"])
	visible["BackpackPocket"] = bool(gear["backpack"])
	visible["BackpackRoll"] = bool(gear["roll"])
	visible["KneePadL"] = bool(gear["kneepads"])
	visible["KneePadR"] = bool(gear["kneepads"])
	return {"colors": colors, "scales": scales, "visible": visible}


static func _civilian_apply(kind: String, face: Dictionary, hair: Dictionary, clothes: Dictionary, gear: Dictionary, skin: Dictionary) -> Dictionary:
	var colors := {}
	var scales := {}
	var visible := {}
	var sk: Color = Color(skin["color"])
	for n in ["Head", "Neck", "HandL", "HandR", "ArmForeL", "ArmForeR", "ArmUpperL", "ArmUpperR"]:
		colors[n] = sk
	colors["Nose"] = sk.darkened(0.15)
	colors["EyeL"] = Color(face["eye_color"])
	colors["EyeR"] = Color(face["eye_color"])
	match kind:
		"man":
			colors["Ghutra"] = Color(hair["color"])
			colors["Robe"] = Color(clothes["robe"])
			colors["Collar"] = Color(clothes["robe"]).darkened(0.1)
			colors["RobeBelt"] = Color(clothes["belt"])
			colors["Beard"] = Color(face["beard_color"])
			visible["Beard"] = bool(face["beard"])
			visible["Agal"] = bool(gear["agal"])
			visible["RobeBelt"] = bool(gear["belt"])
		"woman":
			colors["Hijab"] = Color(hair["color"])
			colors["HijabDrape"] = Color(hair["color"]).darkened(0.1)
			colors["Robe"] = Color(clothes["robe"])
			colors["Collar"] = Color(clothes["robe"]).darkened(0.1)
			colors["RobeBelt"] = Color(clothes["belt"])
			visible["HijabDrape"] = bool(gear["drape"])
			visible["RobeBelt"] = bool(gear["belt"])
		"elder":
			colors["Cap"] = Color(hair["color"])
			colors["Robe"] = Color(clothes["robe"])
			colors["Collar"] = Color(clothes["robe"]).darkened(0.1)
			colors["RobeBelt"] = Color(clothes["belt"])
			colors["Beard"] = Color(face["beard_color"])
			colors["Moustache"] = Color(face["beard_color"])
			visible["Beard"] = bool(face["beard"])
			visible["Moustache"] = bool(face["moustache"])
			visible["Cane"] = bool(gear["cane"])
			visible["CaneKnob"] = bool(gear["cane"])
			visible["RobeBelt"] = bool(gear["belt"])
	return {"colors": colors, "scales": scales, "visible": visible}


# player.gd VARIANTS-compatible dict, so the integration specialist
# can apply a forge fighter variant to the existing primitive rig
# without changing player.gd's VARIANTS table. Keys match
# player.gd's VARIANTS entries exactly (name/height/width/skin/
# shirt/pants/vest/accent/hair/boots/helmet/beard/torso_w/
# shoulder/leg_gap/head_r).
static func _player_variant_dict(body: Dictionary, _face: Dictionary, hair: Dictionary, clothes: Dictionary, _gear: Dictionary, skin: Dictionary) -> Dictionary:
	var w: float = float(body["width"])
	var torso_w: float = 0.60 if w < 0.9 else (0.72 if w < 1.15 else 0.92)
	var shoulder: float = 0.40 if w < 0.9 else (0.46 if w < 1.15 else 0.55)
	var leg_gap: float = 0.16 if w < 0.9 else (0.19 if w < 1.15 else 0.23)
	var head_r: float = 0.24 if w < 0.9 else (0.26 if w < 1.15 else 0.27)
	return {
		"name": String(body["name"]),
		"height": float(body["height"]),
		"width": w,
		"skin": Color(skin["color"]),
		"shirt": Color(clothes["shirt"]),
		"pants": Color(clothes["pants"]),
		"vest": Color(clothes["vest"]),
		"accent": Color(clothes["accent"]),
		"hair": Color(hair["color"]),
		"boots": Color(clothes["boots"]),
		"helmet": int(body["helmet_kind"]),
		"beard": bool(body["beard"]),
		"torso_w": torso_w,
		"shoulder": shoulder,
		"leg_gap": leg_gap,
		"head_r": head_r,
	}


# ------------------------------------------------------------------
# Applying a variant to a loaded .glb model instance.
# Safe no-op when the model is null, the .glb is missing, or a
# node name does not exist in this particular .glb (e.g. the
# civilian placeholder rig has no named .glb nodes — the caller
# keeps the placeholder and nothing crashes).
# ------------------------------------------------------------------
static func apply_to_model(variant: Dictionary, model_root: Node) -> bool:
	if variant.is_empty() or model_root == null or not is_instance_valid(model_root):
		return false
	var apply: Dictionary = variant.get("apply", {})
	if apply.is_empty():
		return false
	var mat_cache := {}
	var colors: Dictionary = apply.get("colors", {})
	for node_name in colors.keys():
		var node: Node = model_root.find_child(String(node_name), true, false)
		if node is MeshInstance3D:
			var col: Color = Color(colors[node_name])
			(node as MeshInstance3D).material_override = _cached_mat(mat_cache, col)
	var scales: Dictionary = apply.get("scales", {})
	for node_name in scales.keys():
		var node2: Node = model_root.find_child(String(node_name), true, false)
		if node2 is Node3D:
			(node2 as Node3D).scale = scales[node_name] as Vector3
	var visible: Dictionary = apply.get("visible", {})
	for node_name in visible.keys():
		var node3: Node = model_root.find_child(String(node_name), true, false)
		if node3 is Node3D:
			(node3 as Node3D).visible = bool(visible[node_name])
	return true


static func _cached_mat(cache: Dictionary, col: Color) -> StandardMaterial3D:
	var key: String = col.to_html()
	if cache.has(key):
		return cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	cache[key] = mat
	return mat


# ------------------------------------------------------------------
# Loading a variant's .glb as an instanced model node.
# Returns null when the file is missing or fails to load — the
# caller must fall back to its placeholder rig (see header).
# ------------------------------------------------------------------
static func load_model(variant: Dictionary) -> Node:
	if variant.is_empty():
		return null
	var path: String = String(variant.get("glb_path", ""))
	if path == "" or not FileAccess.file_exists(path):
		return null
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return null
	var model: Node = packed.instantiate()
	model.name = "ForgeModel"
	if model is Node3D:
		(model as Node3D).scale = variant.get("scale", Vector3.ONE)
	return model
