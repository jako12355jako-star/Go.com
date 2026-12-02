extends SceneTree
## Headless verification for the WorldForge W1 forges.
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale
##        -s res://scripts/forge_test.gd
## (Run --import first so the class_name cache exists.)
## Prints the EXACT variant counts + sample variants with full
## stats, and fails (exit code 1) if any count or sanity check
## is wrong. No scene tree, no autoloads, no nodes are touched.

func _init() -> void:
	var failures: Array[String] = []

	print("=== WORLDFORGE W1 — HEADLESS FORGE TEST ===")

	# --- Instantiate both forges (classes are RefCounted). ---
	var wf: WeaponForge = WeaponForge.new()
	var vf: VehicleForge = VehicleForge.new()
	print("forges instantiated: %s / %s" % [wf != null, vf != null])

	# --- WEAPONS: exact counts. ---
	var w_total: int = WeaponForge.total_count()
	var w_per: int = WeaponForge.count_variants("rifle")
	print(WeaponForge.registry_report())
	if w_per != 540:
		failures.append("rifle variants should be 540, got %d" % w_per)
	if w_total != 4320:
		failures.append("weapon total should be 4320, got %d" % w_total)
	var w_all: Array = WeaponForge.enumerate_all()
	print("enumerated weapon registry size: %d (must equal 4320)" % w_all.size())
	if w_all.size() != 4320:
		failures.append("enumerated weapons %d != 4320" % w_all.size())

	# --- VEHICLES: exact counts. ---
	var v_total: int = VehicleForge.total_count()
	var v_per: int = VehicleForge.count_variants("suv")
	print(VehicleForge.registry_report())
	if v_per != 288:
		failures.append("suv variants should be 288, got %d" % v_per)
	if v_total != 2304:
		failures.append("vehicle total should be 2304, got %d" % v_total)
	if VehicleForge.functional_count() != 768:
		failures.append("vehicle functional core should be 768")
	var v_all: Array = VehicleForge.enumerate_all()
	print("enumerated vehicle registry size: %d (must equal 2304)" % v_all.size())
	if v_all.size() != 2304:
		failures.append("enumerated vehicles %d != 2304" % v_all.size())

	# --- Determinism: same seed -> same variant. ---
	var a: Dictionary = WeaponForge.build_variant("rifle", 12345)
	var b: Dictionary = WeaponForge.build_variant("rifle", 12345)
	if a["id"] != b["id"]:
		failures.append("weapon build_variant not deterministic for same seed")
	var c: Dictionary = VehicleForge.build_variant("suv", 12345)
	var d: Dictionary = VehicleForge.build_variant("suv", 12345)
	if c["id"] != d["id"]:
		failures.append("vehicle build_variant not deterministic for same seed")
	print("determinism check: same seed -> same id (weapons + vehicles)")

	# --- Round-trip: get_variant(id) rebuilds the same variant. ---
	var rt: Dictionary = WeaponForge.get_variant(String(a["id"]))
	if rt.is_empty() or String(rt["id"]) != String(a["id"]) or float(rt["damage"]) != float(a["damage"]):
		failures.append("weapon get_variant round-trip failed for %s" % a["id"])
	var rt2: Dictionary = VehicleForge.get_variant(String(c["id"]))
	if rt2.is_empty() or String(rt2["id"]) != String(c["id"]) or float(rt2["top_speed"]) != float(c["top_speed"]):
		failures.append("vehicle get_variant round-trip failed for %s" % c["id"])
	print("id round-trip check: get_variant(build_variant(seed)) == same variant")

	# --- Base-variant sanity: all-standard rifle == WeaponsData rifle. ---
	var std_rifle: Dictionary = WeaponForge.build_variant_from_indices("rifle", [0, 0, 0, 0, 0])
	var base_rifle: Dictionary = WeaponsData.get_weapon("rifle")
	if float(std_rifle["damage"]) != float(base_rifle["damage"]) or int(std_rifle["mag"]) != int(base_rifle["mag"]) or float(std_rifle["range"]) != float(base_rifle["range"]):
		failures.append("standard rifle variant does not match WeaponsData rifle")
	print("base check: all-standard rifle == WeaponsData rifle (dmg %s, mag %s, range %s)" % [std_rifle["damage"], std_rifle["mag"], std_rifle["range"]])

	# --- Fairness guard: no weapon variant exceeds 125% base DPS. ---
	var worst_ratio: float = 0.0
	var worst_id: String = ""
	for v in w_all:
		var fam: String = String(v["family"])
		if fam == "grenade":
			continue
		var base: Dictionary = WeaponsData.get_weapon(fam) if WeaponsData.WEAPONS.has(fam) else {}
		if base.is_empty():
			# New families (sniper/lmg) have no WeaponsData base;
			# their DPS cap is checked against the forge base instead.
			var fb: Dictionary = WeaponForge.FAMILY_BASE[fam]
			var base_dps: float = float(fb["dmg"]) * float(fb["pellets"]) / float(fb["fr"])
			var ratio: float = float(v["dps"]) / base_dps
			if ratio > worst_ratio:
				worst_ratio = ratio
				worst_id = String(v["id"])
			continue
		var base_dps2: float = float(base["damage"]) * float(base["pellets"]) / float(base["fire_rate"])
		var ratio2: float = float(v["dps"]) / base_dps2
		if ratio2 > worst_ratio:
			worst_ratio = ratio2
			worst_id = String(v["id"])
	print("max DPS ratio vs family base across all %d weapon variants: %.3f (%s, cap 1.25)" % [w_all.size(), worst_ratio, worst_id])
	if worst_ratio > 1.251:
		failures.append("DPS guard breached: ratio %.3f at %s" % [worst_ratio, worst_id])

	# --- Sample variants: 3 weapons + 3 vehicles, full stats. ---
	print("")
	print("--- SAMPLE WEAPON VARIANTS (full stats) ---")
	_print_weapon(WeaponForge.build_variant("rifle", 12345))
	_print_weapon(WeaponForge.build_variant("sniper", 777))
	_print_weapon(WeaponForge.build_variant("grenade", 42))
	print("")
	print("--- SAMPLE VEHICLE VARIANTS (full stats) ---")
	_print_vehicle(VehicleForge.build_variant("suv", 12345))
	_print_vehicle(VehicleForge.build_variant("tank", 99))
	_print_vehicle(VehicleForge.build_variant("plane", 7))

	# --- random_variant with a match seed (reproducible stream). ---
	var rng: RandomNumberGenerator = ForgeRegistry.make_rng(20261202)
	var rv: Dictionary = WeaponForge.random_variant(rng)
	var rv2: Dictionary = VehicleForge.random_variant(rng)
	print("")
	print("random_variant(match seed 20261202): weapon=%s vehicle=%s" % [rv["id"], rv2["id"]])

	print("")
	if failures.is_empty():
		print("FORGE TEST: ALL CHECKS PASSED")
	else:
		print("FORGE TEST: %d FAILURE(S):" % failures.size())
		for f in failures:
			print("  FAIL: %s" % f)
		quit(1)
		return
	quit(0)


func _print_weapon(v: Dictionary) -> void:
	print("  id=%s" % v["id"])
	print("    name=%s | family=%s | rarity=%s | throwable=%s" % [v["name"], v["family"], v["rarity"], v["throwable"]])
	print("    damage=%.1f pellets=%d fire_rate=%.3fs mag=%d reload=%.2fs range=%.1fm spread=%.4f dps=%.1f" % [v["damage"], v["pellets"], v["fire_rate"], v["mag"], v["reload_time"], v["range"], v["spread"], v["dps"]])
	print("    recoil_kick=%.4f recoil_yaw=%.4f muzzle=%.1f auto=%s pitch=%.1f loud=%.1f" % [v["recoil_kick"], v["recoil_yaw"], v["muzzle_scale"], v["auto"], v["pitch"], v["loud"]])
	if String(v["family"]) == "grenade":
		print("    radius=%.1fm fuse=%.2fs" % [v["radius"], v["fuse"]])
	print("    icon=%s" % v["icon"])
	var m: Dictionary = v["model"]
	print("    model: base_glb=%s fallback_glb=%s has_real_base=%s has_part_meshes=%s colour=%s" % [m["base_glb"], m["fallback_glb"], m["has_real_base"], m["has_part_meshes"], m["colour_name"]])
	print("    part_meshes=%s" % [m["part_meshes"]])


func _print_vehicle(v: Dictionary) -> void:
	print("  id=%s" % v["id"])
	print("    name=%s | body=%s | role=%s | drivable=%s | rarity=%s" % [v["name"], v["body"], v["role"], v["drivable"], v["rarity"]])
	print("    top_speed=%.1f accel=%.1f handling=%.2f brake=%.1f health=%.0f seats=%d wheel_radius=%.2f reverse=%.1f" % [v["top_speed"], v["acceleration"], v["handling"], v["brake"], v["health"], v["seats"], v["wheel_radius"], v["reverse_max_speed"]])
	print("    icon=%s" % v["icon"])
	var m: Dictionary = v["model"]
	print("    model: base_glb=%s fallback_glb=%s has_real_base=%s has_part_meshes=%s colour=%s" % [m["base_glb"], m["fallback_glb"], m["has_real_base"], m["has_part_meshes"], m["colour_name"]])
	print("    part_meshes=%s" % [m["part_meshes"]])
