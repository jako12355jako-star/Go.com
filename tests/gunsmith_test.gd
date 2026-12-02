extends SceneTree
## Headless proof for the gunsmith (AN2b). Run:
##   ~/godot/godot --headless --path ~/workspace/battle-royale \
##     -s res://tests/gunsmith_test.gd
## Exit 0 = all checks PASS, 1 = any FAIL. Prints GUNSMITH_TEST
## lines for the report. Uses _initialize() + _process frames
## (never _init() — Engine.get_main_loop() is null there; see
## docs/audit-wiring.md § Open question).
##
## Checks: the Attachments API (list_attachments_for, stats_for,
## validate_slot), per-slot attach/detach on a sniper with the
## measured stat changes printed, the scope-on-sniper reference
## flow (zoom 1x -> 8x, aim FOV, recoil), the 1.2 s attach
## animation timing + poses, 3D part mounting on a gun node,
## forge-variant mapping (create_for_variant), quick-equip,
## WeaponsData.with_attachments, and the gunsmith UI scene
## (instantiate + equip through the UI).

var _frame: int = 0
var _results: Dictionary = {}
var _failures: Array[String] = []
var _ui: GunsmithUI = null
var _ui_scene: PackedScene = null


func _check(name: String, ok: bool, detail: String) -> void:
	_results[name] = ok
	var mark: String = "PASS" if ok else "FAIL"
	print("GUNSMITH_TEST [%s] %s — %s" % [mark, name, detail])
	if not ok:
		_failures.append(name)


func _near(a: float, b: float, eps: float = 0.001) -> bool:
	return absf(a - b) <= eps


func _initialize() -> void:
	print("GUNSMITH_TEST setup: headless gunsmith proof starting")
	_ui_scene = load("res://scenes/gunsmith.tscn") as PackedScene


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		1:
			_run_api_checks()
		2:
			_run_slot_checks()
		3:
			_run_scope_sniper_checks()
		4:
			_run_animation_checks()
		5:
			_run_mount_checks()
		6:
			_run_forge_and_quick_checks()
		7:
			_run_weapons_checks()
		8:
			_open_ui()
		10:
			_run_ui_checks()
		12:
			_finish()
	return false


func _run_api_checks() -> void:
	# list_attachments_for: sniper gets all 10 slots' parts.
	var sniper_list: Array = Attachments.list_attachments_for("sniper")
	var slots_seen: Dictionary = {}
	for a in sniper_list:
		slots_seen[String(a["slot"])] = true
	_check("api_list_sniper_slots", slots_seen.size() == 10,
		"sniper attachments cover %d/10 slots (%d parts)" % [slots_seen.size(), sniper_list.size()])
	_check("api_list_rocket_empty", Attachments.list_attachments_for("rocket").is_empty(),
		"rocket has no gunsmith attachments")
	# stats_for: 8x scope deltas.
	var st: Dictionary = Attachments.stats_for("scope_8x")
	_check("api_stats_8x", _near(float(st.get("zoom_mult", 0.0)), 8.0) and _near(float(st.get("range_mult", 0.0)), 1.35),
		"scope_8x stats: zoom x%.1f, range x%.2f, reload %+.2fs, ADS x%.2f" % [float(st.get("zoom_mult", 0.0)), float(st.get("range_mult", 0.0)), float(st.get("reload_add", 0.0)), float(st.get("ads_mult", 0.0))])
	_check("api_stats_unknown", Attachments.stats_for("nope").is_empty(),
		"stats_for(unknown) = {}")
	# validate_slot: the four failure modes + one success.
	var v1: Dictionary = Attachments.validate_slot("sniper", "scope", "scope_8x")
	_check("api_validate_ok", bool(v1["ok"]), "sniper+scope+scope_8x ok")
	var v2: Dictionary = Attachments.validate_slot("pistol", "scope", "scope_8x")
	_check("api_validate_wrong_family", not bool(v2["ok"]), "8x on pistol rejected: %s" % String(v2["reason"]))
	var v3: Dictionary = Attachments.validate_slot("sniper", "scope", "mag_extended")
	_check("api_validate_wrong_slot", not bool(v3["ok"]), "mag in scope slot rejected: %s" % String(v3["reason"]))
	var v4: Dictionary = Attachments.validate_slot("rocket", "scope", "scope_reddot")
	_check("api_validate_no_slots", not bool(v4["ok"]), "scope on rocket rejected: %s" % String(v4["reason"]))
	var v5: Dictionary = Attachments.validate_slot("sniper", "laser", "laser_tactical")
	_check("api_validate_dict_weapon", bool(Attachments.validate_slot({"family": "sniper"}, "laser", "laser_tactical")["ok"]),
		"validate_slot accepts a variant dict as the weapon")
	_check("api_validate_bad_slot", not bool(Attachments.validate_slot("sniper", "wing", "scope_8x")["ok"]),
		"unknown slot rejected")
	_check("api_defaults_10", Attachments.default_loadout("sniper").size() == 10,
		"sniper default loadout has 10 slots")


func _run_slot_checks() -> void:
	# Per-slot attach/detach on a sniper, with measured numbers.
	var g: Gunsmith = Gunsmith.create_for_family("sniper")
	var base: Dictionary = g.effective_weapon()
	print("GUNSMITH_TEST sniper base: dmg %.0f, range %.0f, fr %.2f, mag %d, reload %.2f, spread %.3f, kick %.3f, zoom x%.1f" % [
		float(base["damage"]), float(base["range"]), float(base["fire_rate"]), int(base["mag"]),
		float(base["reload_time"]), float(base["spread"]), float(base["recoil_kick"]), float(base["zoom"])])
	var cases: Array = [
		["scope", "scope_8x"], ["barrel", "barrel_suppressor"],
		["muzzle", "muzzle_flash_hider"], ["grip", "grip_vertical"],
		["magazine", "mag_extended"], ["stock", "stock_cheek"],
		["rear_grip", "rear_grip_stippled"], ["laser", "laser_tactical"],
		["ammunition", "ammo_stopping"], ["perk", "perk_fmj"],
	]
	for c in cases:
		var slot: String = c[0]
		var att: String = c[1]
		var res: Dictionary = g.attach(slot, att)
		var eff: Dictionary = g.effective_weapon()
		var ok: bool = bool(res["ok"]) and g.get_attachment(slot) == att
		_check("slot_attach_" + slot, ok,
			"%s -> %s (zoom x%.1f, range %.0f, kick %.4f, mag %d, reload %.2f)" % [
				slot, att, float(eff["zoom"]), float(eff["range"]),
				float(eff["recoil_kick"]), int(eff["mag"]), float(eff["reload_time"])])
		var det: Dictionary = g.detach(slot)
		var back: Dictionary = g.effective_weapon()
		var ok_back: bool = bool(det["ok"]) and g.get_attachment(slot) == Attachments.default_for_slot(slot) and _near(float(back["range"]), float(base["range"]))
		_check("slot_detach_" + slot, ok_back,
			"%s detached, range back to %.0f" % [slot, float(back["range"])])
	# Damage never changes, whatever is mounted.
	for c in cases:
		g.attach(c[0], c[1])
	var full: Dictionary = g.effective_weapon()
	_check("slot_damage_never_changes", _near(float(full["damage"]), float(base["damage"])),
		"damage %.0f with all 10 slots filled (base %.0f)" % [float(full["damage"]), float(base["damage"])])


func _run_scope_sniper_checks() -> void:
	# The reference flow: scope_8x on the sniper, measured.
	var g: Gunsmith = Gunsmith.create_for_family("sniper")
	var base: Dictionary = g.effective_weapon()
	g.attach("scope", "scope_8x")
	var eff: Dictionary = g.effective_weapon()
	print("GUNSMITH_TEST scope-on-sniper: zoom %.1f -> %.1f, aim FOV %.2f -> %.2f deg, range %.0f -> %.0f (raw %.0f), spread %.3f -> %.3f, reload %.2f -> %.2f, ADS x%.2f, move x%.2f" % [
		float(base["zoom"]), float(eff["zoom"]),
		Attachments.aim_fov_for(Attachments.default_loadout("sniper")), g.aim_fov(),
		float(base["range"]), float(eff["range"]), float(eff["range_raw"]),
		float(base["spread"]), float(eff["spread"]),
		float(base["reload_time"]), float(eff["reload_time"]),
		float(eff["ads_mult"]), float(eff["move_mult"])])
	_check("scope_zoom_8x", _near(float(eff["zoom"]), 8.0), "zoom x%.1f (was x%.1f)" % [float(eff["zoom"]), float(base["zoom"])])
	_check("scope_aim_fov", _near(g.aim_fov(), 6.25), "aim FOV %.2f deg (50 / 8)" % g.aim_fov())
	_check("scope_range", _near(float(eff["range_raw"]), 351.0) and _near(float(eff["range"]), 300.0),
		"range raw %.0f clamped to %.0f (forge 20..300 m clamp)" % [float(eff["range_raw"]), float(eff["range"])])
	_check("scope_spread_clamped", _near(float(eff["spread"]), 0.001),
		"spread %.3f - 0.008 clamped to %.3f" % [float(base["spread"]), float(eff["spread"])])
	_check("scope_reload", _near(float(eff["reload_time"]), 3.05), "reload %.2f s (2.8 + 0.25)" % float(eff["reload_time"]))
	_check("scope_ads_slower", _near(float(eff["ads_mult"]), 1.10), "ADS x%.2f (spec: -10%% ADS speed)" % float(eff["ads_mult"]))
	# Recoil check with the full recoil-reducing set on the sniper.
	g.attach("barrel", "barrel_suppressor")
	g.attach("grip", "grip_vertical")
	g.attach("stock", "stock_cheek")
	var eff2: Dictionary = g.effective_weapon()
	var expect_kick: float = 0.060 * 0.85 * 0.85 * 0.88
	_check("scope_recoil_stack", _near(float(eff2["recoil_kick"]), expect_kick, 0.0005),
		"kick %.4f (0.060 x 0.85 x 0.85 x 0.88 = %.4f)" % [float(eff2["recoil_kick"]), expect_kick])


func _run_animation_checks() -> void:
	var phases: Array = Gunsmith.attach_animation_phases("scope")
	var total: float = float(phases[phases.size() - 1]["t_end"]) - float(phases[0]["t_start"])
	_check("anim_duration_1_2s", _near(total, Gunsmith.ATTACH_DURATION),
		"attach animation is %.2f s (%d phases)" % [total, phases.size()])
	var names: Array = []
	for p in phases:
		names.append(String(p["name"]))
	_check("anim_phases", names == ["lower", "mount", "lock", "raise"],
		"phases: %s" % ", ".join(names))
	var p0: Dictionary = Gunsmith.attach_animation_pose(0.0, "scope")
	var p_mid: Dictionary = Gunsmith.attach_animation_pose(0.5, "scope")
	var p_end: Dictionary = Gunsmith.attach_animation_pose(1.2, "scope")
	_check("anim_pose_start", String(p0["phase"]) == "lower" and (p0["gun_offset"] as Vector3).is_equal_approx(Vector3.ZERO),
		"t=0: phase '%s', gun at rest" % String(p0["phase"]))
	_check("anim_pose_mount", String(p_mid["phase"]) == "mount" and bool(p_mid["part_visible"]),
		"t=0.5: phase '%s', part visible, travelling to seat" % String(p_mid["phase"]))
	_check("anim_pose_end", String(p_end["phase"]) == "raise" and _near(float(p_end["overlay_flash"]), 0.0),
		"t=1.2: phase '%s', gun back at rest, overlay flash done" % String(p_end["phase"]))
	var p_flash: Dictionary = Gunsmith.attach_animation_pose(1.05, "scope")
	_check("anim_scope_flash", float(p_flash["overlay_flash"]) > 0.0,
		"t=1.05: scope overlay flash %.2f" % float(p_flash["overlay_flash"]))
	var flow: Array = Gunsmith.scope_on_sniper_flow()
	_check("anim_flow_steps", flow.size() == 9, "scope-on-sniper flow has %d steps" % flow.size())


func _run_mount_checks() -> void:
	var gun := Node3D.new()
	gun.name = "TestGun"
	root.add_child(gun)
	var g: Gunsmith = Gunsmith.create_for_family("sniper")
	g.attach("scope", "scope_8x")
	g.attach("barrel", "barrel_suppressor")
	g.attach("grip", "grip_vertical")
	g.attach("magazine", "mag_extended")
	g.attach("stock", "stock_cheek")
	g.attach("muzzle", "muzzle_brake")
	g.attach("rear_grip", "rear_grip_stippled")
	g.attach("laser", "laser_tactical")
	var mounted: Array = g.mount_on(gun)
	# 8 visible parts (ammo + perk have no mesh by design).
	_check("mount_visible_parts", mounted.size() == 8,
		"%d visible parts mounted on the gun node: %s" % [mounted.size(), ", ".join(mounted)])
	var attach_nodes: int = 0
	for child in gun.get_children():
		if String(child.name).begins_with("Attach_"):
			attach_nodes += 1
	_check("mount_node_names", attach_nodes == 8,
		"%d children named Attach_<slot> under the gun" % attach_nodes)
	var scope_node: Node3D = gun.get_node_or_null("Attach_scope")
	_check("mount_scope_position", scope_node != null and (scope_node as MeshInstance3D).position.is_equal_approx(Vector3(0, 0.12, 0.02)),
		"scope part sits at its rail offset %s" % str((scope_node as MeshInstance3D).position) if scope_node != null else "scope node missing")
	Gunsmith.unmount_from(gun)
	var left: int = 0
	for child in gun.get_children():
		if String(child.name).begins_with("Attach_"):
			left += 1
	_check("mount_unmount", left == 0, "unmount removed all parts (%d left)" % left)
	gun.queue_free()


func _run_forge_and_quick_checks() -> void:
	# create_for_variant: the function the audit said existed
	# only in comments.
	var v: Dictionary = WeaponForge.build_variant_from_indices("sniper", [1, 1, 1, 3, 2])
	# indices: barrel long, stock tactical, mag extended, scope 8x, colour crimson.
	var g: Gunsmith = Gunsmith.create_for_variant(v)
	_check("forge_variant_maps", g.get_attachment("barrel") == "barrel_extended" and g.get_attachment("stock") == "stock_cheek" and g.get_attachment("magazine") == "mag_extended" and g.get_attachment("scope") == "scope_8x",
		"forge sniper variant -> barrel %s, stock %s, mag %s, scope %s" % [g.get_attachment("barrel"), g.get_attachment("stock"), g.get_attachment("magazine"), g.get_attachment("scope")])
	_check("forge_variant_base_stats", _near(float(g.effective_weapon()["damage"]), float(v["damage"])),
		"forge damage %.0f kept as the gunsmith base" % float(v["damage"]))
	var g2: Gunsmith = Gunsmith.create_for_family("rocket")
	_check("forge_rocket_no_slots", not g2.has_slots() and not bool(g2.attach("scope", "scope_reddot")["ok"]),
		"rocket gunsmith has no slots; attach fails")
	# Quick equip: fills an empty slot, refuses a filled one.
	var g3: Gunsmith = Gunsmith.create_for_family("sniper")
	var q1: Dictionary = g3.quick_equip("scope_8x")
	_check("quick_equip_empty", bool(q1["ok"]) and g3.get_attachment("scope") == "scope_8x",
		"quick-equip scope_8x into empty slot")
	var q2: Dictionary = g3.quick_equip("scope_4x")
	_check("quick_equip_filled", not bool(q2["ok"]) and bool(q2["skipped"]),
		"quick-equip refuses a filled slot: %s" % String(q2["reason"]))
	# Save round-trip.
	var g4: Gunsmith = Gunsmith.from_save(g3.to_save())
	_check("save_roundtrip", g4.get_attachment("scope") == "scope_8x",
		"loadout survives to_save/from_save")
	# apply_to_player on a fake player (Rig/Gun node only).
	var fake_player := Node3D.new()
	fake_player.name = "FakePlayer"
	var rig := Node3D.new()
	rig.name = "Rig"
	var gun_mesh := MeshInstance3D.new()
	gun_mesh.name = "Gun"
	rig.add_child(gun_mesh)
	fake_player.add_child(rig)
	root.add_child(fake_player)
	var applied: Dictionary = g3.apply_to_player(fake_player, "sniper")
	_check("apply_to_player", bool(applied["ok"]) and int((applied["mounted"] as Array).size()) == 1 and fake_player.has_meta("gunsmith_effective_sniper"),
		"apply_to_player mounted %d part(s), stored effective stats as metadata" % int((applied["mounted"] as Array).size()))
	var back: Dictionary = Gunsmith.effective_for_player(fake_player, "sniper")
	_check("effective_for_player", _near(float(back.get("zoom", 0.0)), 8.0),
		"effective_for_player returns the scoped stats (zoom x%.1f)" % float(back.get("zoom", 0.0)))
	fake_player.queue_free()


func _run_weapons_checks() -> void:
	var loadout: Dictionary = {"scope": "scope_8x", "barrel": "barrel_suppressor", "magazine": "mag_extended"}
	var w: Dictionary = WeaponsData.with_attachments("sniper", loadout)
	_check("weapons_with_attachments", _near(float(w["zoom"]), 8.0) and int(w["mag"]) == 8 and _near(float(w["range"]), 300.0),
		"WeaponsData.with_attachments sniper: zoom x%.1f, mag %d, range %.0f" % [float(w["zoom"]), int(w["mag"]), float(w["range"])])
	_check("weapons_aim_fov", _near(WeaponsData.aim_fov_for("sniper", loadout), 6.25),
		"WeaponsData.aim_fov_for = %.2f deg" % WeaponsData.aim_fov_for("sniper", loadout))
	_check("weapons_base_untouched", _near(float(WeaponsData.get_weapon("sniper")["range"]), 260.0),
		"base sniper dict still range 260 (apply_deltas never mutates the base)")
	var gun := Node3D.new()
	gun.name = "WeaponsGun"
	root.add_child(gun)
	var mounted: Array = WeaponsData.mount_attachments(gun, loadout)
	_check("weapons_mount", mounted.size() == 3, "WeaponsData.mount_attachments mounted %d parts" % mounted.size())
	WeaponsData.unmount_attachments(gun)
	gun.queue_free()


func _open_ui() -> void:
	if _ui_scene == null:
		_check("ui_scene_loads", false, "gunsmith.tscn failed to load")
		return
	_ui = _ui_scene.instantiate() as GunsmithUI
	root.add_child(_ui)
	_ui.setup("sniper", {})
	_check("ui_scene_loads", _ui != null and _ui.get_gunsmith() != null,
		"gunsmith.tscn instantiated, gunsmith ready for sniper")


func _run_ui_checks() -> void:
	if _ui == null:
		_check("ui_equip", false, "UI never opened")
		return
	# Equip through the UI API (starts the 1.2 s preview anim).
	var ok: bool = _ui.equip("scope", "scope_8x")
	_check("ui_equip", ok, "UI equip scope_8x started the attach animation")
	# The stat bars exist and the loadout is recorded immediately
	# (the animation only delays the 3D mount, not the stats).
	_check("ui_loadout", _ui.current_loadout().get("scope", "") == "scope_8x",
		"UI loadout has scope_8x right after equip")
	_check("ui_stat_rows", _ui.get_node_or_null("Margin/Main/Content/Right/StatsList") != null,
		"stats list node exists in the scene")


func _finish() -> void:
	# The UI equip animation runs 1.2 s in _process; by frame 12
	# (headless, ~0.2 s of frames) it may still be running —
	# that is fine: the anim is proven by _run_animation_checks
	# and by the screenshot run, not by waiting here.
	var total: int = _results.size()
	var passed: int = 0
	for k in _results.keys():
		if bool(_results[k]):
			passed += 1
	print("GUNSMITH_TEST RESULT: %d/%d PASS" % [passed, total])
	if _failures.is_empty():
		print("GUNSMITH_TEST RESULT: PASS")
		quit(0)
	else:
		print("GUNSMITH_TEST RESULT: FAIL (%s)" % ", ".join(_failures))
		quit(1)
