extends SceneTree
## Headless registry test for the Character Forge (WorldForge W2).
## Run AFTER --import (the .glb files must be imported first):
##   ~/godot/godot --headless --path ~/workspace/battle-royale --import
##   ~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/test_character_forge.gd
## Checks:
##   (i)    exact registry counts per role + totals (vs the constants)
##   (ii)   list_variants() size == count, all ids unique, round-trip
##          through get_variant() / variant_at()
##   (iii)  seeded reproducibility (same seed -> same variant)
##   (iv)   stat balance: Falcon 1.05/0.95, Viper 1.0/1.0, Titan 0.95/1.05
##   (v)    NO-CHILDREN RULE: no civilian_child role exists —
##          civilians are man / woman / elder only (adults)
##   (vi)   random_bot() / random_civilian(kind) return the right role
##   (vii)  apply_to_model() recolours a REAL loaded .glb
##          (character_viper.glb, civilian_elder.glb) with no errors
##   (viii) invalid ids return an empty Dictionary

var _failures: Array[String] = []


func check(cond: bool, label: String) -> void:
	if cond:
		print("  PASS: ", label)
	else:
		_failures.append(label)
		print("  FAIL: ", label)


func _spec(v: Dictionary) -> void:
	print("    id: ", v.get("id", "?"))
	print("    name: ", v.get("name", "?"), " | display: ", v.get("display_name", "?"))
	print("    role: ", v.get("role", "?"), " | body: ", v.get("body", "?"),
		" (index ", v.get("body_index", "?"), ") | glb: ", v.get("glb_path", "?"),
		" | model_exists: ", v.get("model_exists", "?"))
	print("    height: ", v.get("height", "?"), " | scale: ", v.get("scale", "?"),
		" | rotation: ", v.get("rotation", "?"))
	print("    face: ", v.get("face", {}).get("name", "?"),
		" | hair: ", v.get("hair", {}).get("name", "?"),
		" | clothes: ", v.get("clothes", {}).get("name", "?"),
		" | gear: ", v.get("gear", {}).get("name", "?"),
		" | skin: ", v.get("skin", {}).get("name", "?"))
	print("    is_civilian: ", v.get("is_civilian", "?"),
		" | speed_mult: ", v.get("speed_mult", "?"), " | health_mult: ", v.get("health_mult", "?"))
	var apply: Dictionary = v.get("apply", {})
	print("    apply nodes: ", (apply.get("colors", {}) as Dictionary).size(), " colours, ",
		(apply.get("scales", {}) as Dictionary).size(), " scales, ",
		(apply.get("visible", {}) as Dictionary).size(), " visibility flags")
	if not (v.get("player_variant", {}) as Dictionary).is_empty():
		print("    player_variant keys: ", (v.get("player_variant", {}) as Dictionary).keys())


func _init() -> void:
	print("=== CHARACTER FORGE HEADLESS TEST ===")
	var report: Dictionary = CharacterForge.counts_report()
	print("--- Registry counts (exact) ---")
	print("  bodies: fighter ", report["bodies_fighter"], " | civilian ", report["bodies_civilian"])
	print("  fighter axes: faces ", report["faces_fighter"], " x hair ", report["hair_fighter"],
		" x clothes ", report["clothes_fighter"], " x gear ", report["gear_fighter"],
		" x skins ", report["skins_fighter"])
	print("  civilian axes (per kind): faces ", report["faces_civilian"], " x hair ", report["hair_civilian"],
		" x clothes ", report["clothes_civilian"], " x gear ", report["gear_civilian"],
		" x skins ", report["skins_civilian"])
	var per_role: Dictionary = report["per_role"]
	for role in CharacterForge.ROLES:
		print("  count[", role, "] = ", per_role[role])
	print("  TOTAL distinct variants = ", report["total_distinct"])
	print("  TOTAL across all 5 roles = ", report["total_across_roles"])

	# (i) exact counts
	check(CharacterForge.FIGHTER_COUNT == 23328, "FIGHTER_COUNT == 23328 (3x6x6x6x6x6)")
	check(CharacterForge.CIV_KIND_COUNT == 1280, "CIV_KIND_COUNT == 1280 (1x4x4x5x4x4)")
	check(CharacterForge.TOTAL_DISTINCT == 27168, "TOTAL_DISTINCT == 27168")
	check(CharacterForge.TOTAL_ACROSS_ROLES == 50496, "TOTAL_ACROSS_ROLES == 50496")
	check(int(per_role["playable"]) == 23328, "count playable == 23328")
	check(int(per_role["bot"]) == 23328, "count bot == 23328")
	for role in ["civilian_man", "civilian_woman", "civilian_elder"]:
		check(int(per_role[role]) == 1280, "count %s == 1280" % role)

	# (ii) list / uniqueness / round-trip (fighters enumerated once;
	# civilians enumerated per kind — full sweep, no sampling).
	print("--- Registry enumeration ---")
	for role in CharacterForge.ROLES:
		var ids: Array[String] = CharacterForge.list_variants(role)
		check(ids.size() == CharacterForge.count_variants(role), "list_variants(%s) size == count" % role)
		var seen := {}
		var dup := false
		for id in ids:
			if seen.has(id):
				dup = true
				break
			seen[id] = true
		check(not dup, "list_variants(%s) ids are all unique" % role)
		var first: Dictionary = CharacterForge.variant_at(role, 0)
		var last: Dictionary = CharacterForge.variant_at(role, ids.size() - 1)
		check(CharacterForge.get_variant(String(first["id"]))["id"] == first["id"],
			"get_variant round-trips first %s id" % role)
		check(CharacterForge.get_variant(String(last["id"]))["id"] == last["id"],
			"get_variant round-trips last %s id" % role)
		check(CharacterForge.variant_at(role, -1).is_empty(), "variant_at(%s, -1) is empty" % role)
		check(CharacterForge.variant_at(role, ids.size()).is_empty(), "variant_at(%s, count) is empty" % role)

	# (iii) seeded reproducibility
	var a1: Dictionary = CharacterForge.build_variant("bot", 42)
	var a2: Dictionary = CharacterForge.build_variant("bot", 42)
	var a3: Dictionary = CharacterForge.build_variant("bot", 43)
	check(String(a1["id"]) == String(a2["id"]), "build_variant(bot, 42) is reproducible")
	check(String(a1["id"]) != String(a3["id"]), "build_variant(bot, 43) differs from seed 42")
	var c1: Dictionary = CharacterForge.build_variant("civilian_elder", 7)
	var c2: Dictionary = CharacterForge.build_variant("civilian_elder", 7)
	check(String(c1["id"]) == String(c2["id"]), "build_variant(civilian_elder, 7) is reproducible")

	# (iv) stat balance
	var falcon: Dictionary = CharacterForge.get_variant("playable:0:0:0:0:0:0")
	var viper: Dictionary = CharacterForge.get_variant("playable:1:0:0:0:0:0")
	var titan: Dictionary = CharacterForge.get_variant("playable:2:0:0:0:0:0")
	check(not falcon.is_empty() and not viper.is_empty() and not titan.is_empty(),
		"fighter variants load (non-empty dicts)")
	check(float(falcon.get("speed_mult", -1.0)) == 1.05 and float(falcon.get("health_mult", -1.0)) == 0.95,
		"Falcon speed x1.05 / health x0.95 (faster, lighter)")
	check(float(viper.get("speed_mult", -1.0)) == 1.0 and float(viper.get("health_mult", -1.0)) == 1.0,
		"Viper speed x1.00 / health x1.00 (neutral)")
	check(float(titan.get("speed_mult", -1.0)) == 0.95 and float(titan.get("health_mult", -1.0)) == 1.05,
		"Titan speed x0.95 / health x1.05 (slower, tougher)")
	check(String(falcon["body"]) == "falcon" and String(viper["body"]) == "viper"
		and String(titan["body"]) == "titan", "body indices map to Falcon/Viper/Titan")
	check((falcon["scale"] as Vector3) == Vector3(0.85, 1.95 / 1.8, 0.85),
		"Falcon scale matches player.gd formula (w, h/1.8, w)")

	# (v) NO-CHILDREN RULE — no child role exists at all.
	print("--- No-children rule ---")
	check(not CharacterForge.ROLES.has("civilian_child"), "no civilian_child role")
	check(not CharacterForge.CIVILIAN_ROLES.has("civilian_child"), "no civilian_child in CIVILIAN_ROLES")
	check(CharacterForge.count_variants("civilian_child") == 0, "count_variants(civilian_child) == 0")
	check(CharacterForge.random_civilian("child").is_empty(), "random_civilian(child) is empty")
	var man_v: Dictionary = CharacterForge.get_variant("civilian_man:0:0:0:0:0:0")
	check(float(man_v["height"]) == 1.8 and bool(man_v["is_civilian"]),
		"adult civilian_man height 1.8, is_civilian")

	# (vi) random APIs
	var rb: Dictionary = CharacterForge.random_bot()
	check(String(rb["role"]) == "bot" and not bool(rb["is_civilian"]),
		"random_bot() returns a bot fighter variant")
	var rc: Dictionary = CharacterForge.random_civilian("elder")
	check(String(rc["role"]) == "civilian_elder",
		"random_civilian(elder) returns an elder variant")
	var rw: Dictionary = CharacterForge.random_civilian("woman")
	check(String(rw["role"]) == "civilian_woman", "random_civilian(woman) role correct")
	check(CharacterForge.random_civilian("nope").is_empty(), "random_civilian(bad kind) is empty")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var r1: Dictionary = CharacterForge.random_variant("playable", rng)
	rng.seed = 1234
	var r2: Dictionary = CharacterForge.random_variant("playable", rng)
	check(String(r1["id"]) == String(r2["id"]), "random_variant with seeded rng is reproducible")

	# (vii) apply_to_model on REAL .glb files
	print("--- apply_to_model on real .glb files ---")
	for body in CharacterForge.FIGHTER_BODIES:
		check(CharacterForge.model_exists(String(body["glb"])), "model exists: %s" % String(body["glb"]))
	for body in CharacterForge.CIVILIAN_BODIES:
		check(CharacterForge.model_exists(String(body["glb"])), "model exists: %s" % String(body["glb"]))
	var fv: Dictionary = CharacterForge.get_variant("bot:1:1:2:3:4:5")
	var fmodel: Node = CharacterForge.load_model(fv)
	check(fmodel != null, "load_model(bot viper variant) instantiates character_viper.glb")
	if fmodel != null:
		root.add_child(fmodel)
		var ok: bool = CharacterForge.apply_to_model(fv, fmodel)
		check(ok, "apply_to_model(fighter) returns true")
		var eye: MeshInstance3D = fmodel.find_child("EyeL", true, false) as MeshInstance3D
		if eye != null:
			var got: Color = (eye.material_override as StandardMaterial3D).albedo_color
			var want: Color = Color((fv["face"] as Dictionary)["eye_color"])
			check(got.is_equal_approx(want), "EyeL colour == face eye colour on real Viper .glb")
		else:
			check(false, "EyeL node found in Viper .glb")
		var pack: Node3D = fmodel.find_child("Backpack", true, false) as Node3D
		if pack != null:
			check(pack.visible == bool((fv["gear"] as Dictionary)["backpack"]),
				"Backpack visibility follows gear set on real Viper .glb")
		fmodel.queue_free()
	var chv: Dictionary = CharacterForge.get_variant("civilian_elder:0:2:1:3:0:2")
	var cmodel: Node = CharacterForge.load_model(chv)
	check(cmodel != null, "load_model(elder variant) instantiates civilian_elder.glb")
	if cmodel != null:
		root.add_child(cmodel)
		check(CharacterForge.apply_to_model(chv, cmodel), "apply_to_model(elder) returns true")
		var robe: MeshInstance3D = cmodel.find_child("Robe", true, false) as MeshInstance3D
		if robe != null:
			var got2: Color = (robe.material_override as StandardMaterial3D).albedo_color
			var want2: Color = Color((chv["clothes"] as Dictionary)["robe"])
			check(got2.is_equal_approx(want2), "Robe colour == clothes robe colour on real elder .glb")
		else:
			check(false, "Robe node found in elder .glb")
		check(CharacterForge.apply_to_model(chv, null) == false, "apply_to_model(null model) is a safe no-op")
		cmodel.queue_free()

	# (viii) invalid ids
	check(CharacterForge.get_variant("").is_empty(), "get_variant('') is empty")
	check(CharacterForge.get_variant("bot:9:0:0:0:0:0").is_empty(), "get_variant(bad body) is empty")
	check(CharacterForge.get_variant("bot:0:0:0:0:0:99").is_empty(), "get_variant(bad skin) is empty")
	check(CharacterForge.get_variant("nope:0:0:0:0:0:0").is_empty(), "get_variant(bad role) is empty")
	check(not CharacterForge.is_valid_id("bot:0:0:0:0:0:99"), "is_valid_id rejects bad skin")
	check(CharacterForge.is_valid_id("bot:0:0:0:0:0:0"), "is_valid_id accepts a real id")

	# Sample variants: 2 per role, full specs.
	print("--- Sample variants (2 per role, full specs) ---")
	for role in CharacterForge.ROLES:
		print("  >> role: ", role)
		var s0: Dictionary = CharacterForge.variant_at(role, 0)
		print("  [0]:")
		_spec(s0)
		var smid: Dictionary = CharacterForge.variant_at(role, CharacterForge.count_variants(role) / 2)
		print("  [mid]:")
		_spec(smid)

	print("=== CHARACTER FORGE TEST DONE: %d failure(s) ===" % _failures.size())
	if not _failures.is_empty():
		for f in _failures:
			print("  FAILED: ", f)
		quit(1)
	quit(0)
