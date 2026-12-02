extends SceneTree
## Headless proof for scripts/blood.gd (P3). Run:
##   ~/godot/godot --headless --path ~/workspace/battle-royale \
##     -s res://tests/blood_test.gd
## Exit 0 = PASS, 1 = FAIL. Prints BLOOD_TEST lines for the report.
## One case per frame: Blood.reset_for_test() uses queue_free(),
## which only frees at end of frame, so a reset frame must pass
## before the next case counts nodes.

class DummyVictim extends Node3D:
	var kind: String = "adult"
	func can_be_harmed() -> bool:
		return true

var _frame: int = 0
var _results: Dictionary = {}
var _pistol_amounts: Array = []
var _adult: DummyVictim
var _elder: DummyVictim


func _initialize() -> void:
	# Flat ground (Dust Valley ground is y = 0) so decal
	# raycasts have a real surface to hit.
	var ground := StaticBody3D.new()
	ground.name = "TestGround"
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(40, 1, 40)
	col.shape = shape
	col.position = Vector3(0, -0.5, 0)
	ground.add_child(col)
	root.add_child(ground)
	_adult = DummyVictim.new()
	_adult.name = "AdultVictim"
	_adult.kind = "adult"
	root.add_child(_adult)
	_elder = DummyVictim.new()
	_elder.name = "ElderVictim"
	_elder.kind = "elder"
	root.add_child(_elder)
	print("BLOOD_TEST setup: ground + adult/elder dummies in tree")


func _count(group: String) -> int:
	return get_nodes_in_group(group).size()


func _spray_amounts() -> Array:
	var out: Array = []
	for n in get_nodes_in_group("blood_spray"):
		out.append(int((n as GPUParticles3D).amount))
	return out


func _check(name: String, ok: bool, detail: String) -> void:
	_results[name] = ok
	print("BLOOD_TEST %s: %s -- %s" % [name, "PASS" if ok else "FAIL", detail])


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		5:
			# (a) Adult, rifle damage 25, High: spray + decal.
			Blood.set_test_blood_level("High")
			var ok: bool = Blood.spawn_blood(Vector3(0, 1.2, 0), Vector3(0, 0, 1), 25.0, "adult")
			_pistol_amounts = []
			_check("adult_rifle", ok and _count("blood_spray") >= 2 and _count("blood_decal") >= 1,
				"ok=%s sprays=%d decals=%d amounts=%s" % [ok, _count("blood_spray"), _count("blood_decal"), _spray_amounts()])
		6:
			Blood.reset_for_test()
		7:
			# Scaling: pistol 15 must spawn fewer particles than rocket 80.
			Blood.set_test_blood_level("High")
			Blood.spawn_blood(Vector3(0, 1.2, 0), Vector3(0, 0, 1), 15.0, "adult")
			var pistol: Array = _spray_amounts()
			Blood.reset_for_test()
			# NOTE: reset is queue_free (end of frame) — the rocket
			# spawn below runs next frame, so counts stay clean.
			_pistol_amounts = pistol
			_check("pistol_amounts", pistol.size() >= 1, "pistol spray amounts=%s" % [pistol])
		8:
			Blood.set_test_blood_level("High")
			Blood.spawn_blood(Vector3(0, 1.2, 0), Vector3(0, 0, 1), 80.0, "adult")
			var rocket: Array = _spray_amounts()
			var pistol: Array = _pistol_amounts
			_check("scaling_rocket_gt_pistol", rocket.size() >= 1 and pistol.size() >= 1 and int(rocket[0]) > int(pistol[0]),
				"rocket amounts=%s pistol amounts=%s" % [rocket, pistol])
		9:
			Blood.reset_for_test()
		10:
			# (b) Elder kind strings bleed like any adult kind
			# (no-children rule 2026-12-02: no child kinds exist).
			Blood.set_test_blood_level("High")
			var ok1: bool = Blood.spawn_blood(Vector3(0, 1.2, 0), Vector3(0, 0, 1), 80.0, "elder")
			var ok2: bool = Blood.spawn_blood(Vector3(0, 1.2, 0), Vector3(0, 0, 1), 80.0, "civilian_elder")
			_check("elder_kind_bleeds", ok1 and ok2 and _count("blood_spray") >= 2 and _count("blood_decal") >= 1,
				"ok1=%s ok2=%s sprays=%d decals=%d" % [ok1, ok2, _count("blood_spray"), _count("blood_decal")])
		11:
			# (b2) Elder victim node bleeds via spawn_blood_on.
			var ok3: bool = Blood.spawn_blood_on(_elder, Vector3(0, 1.2, 0), Vector3(0, 0, 1), 80.0, "adult")
			var stains: int = 0
			for c in _elder.get_children():
				if c.is_in_group("blood_stain"):
					stains += 1
			_check("elder_node_bleeds", ok3 and _count("blood_spray") >= 2 and _count("blood_decal") >= 1 and stains == 1,
				"ok3=%s sprays=%d decals=%d stains=%d" % [ok3, _count("blood_spray"), _count("blood_decal"), stains])
		12:
			Blood.reset_for_test()
		13:
			# (c) Blood Off: adult hit spawns nothing.
			Blood.set_test_blood_level("Off")
			var ok4: bool = Blood.spawn_blood(Vector3(0, 1.2, 0), Vector3(0, 0, 1), 80.0, "adult")
			var ok5: bool = Blood.spawn_blood_on(_adult, Vector3(0, 1.2, 0), Vector3(0, 0, 1), 80.0, "adult")
			_check("off_spawns_nothing", (not ok4) and (not ok5) and _count("blood_spray") == 0 and _count("blood_decal") == 0,
				"ok4=%s ok5=%s sprays=%d decals=%d" % [ok4, ok5, _count("blood_spray"), _count("blood_decal")])
		14:
			Blood.reset_for_test()
		15:
			# (d) Low: spray only — no decals, no body stain.
			Blood.set_test_blood_level("Low")
			var ok6: bool = Blood.spawn_blood_on(_adult, Vector3(0, 1.2, 0), Vector3(0, 0, 1), 25.0, "adult")
			var stains2: int = 0
			for c in _adult.get_children():
				if c.is_in_group("blood_stain"):
					stains2 += 1
			_check("low_spray_only", ok6 and _count("blood_spray") >= 2 and _count("blood_decal") == 0 and stains2 == 0,
				"ok6=%s sprays=%d decals=%d stains=%d" % [ok6, _count("blood_spray"), _count("blood_decal"), stains2])
		16:
			Blood.reset_for_test()
		17:
			# (e) High + victim node: body stain attached, moves with victim.
			Blood.set_test_blood_level("High")
			var ok7: bool = Blood.spawn_blood_on(_adult, Vector3(0, 1.2, 0), Vector3(0, 0, 1), 25.0, "adult")
			var stains3: int = 0
			for c in _adult.get_children():
				if c.is_in_group("blood_stain"):
					stains3 += 1
			var w: float = Blood.amount_for_weapon("rifle")
			var wr: float = Blood.amount_for_weapon("rocket")
			_check("high_stain_and_amounts", ok7 and stains3 == 1 and _count("blood_decal") >= 1 and w == 25.0 and wr == 80.0,
				"ok7=%s stains=%d decals=%d rifle=%s rocket=%s" % [ok7, stains3, _count("blood_decal"), w, wr])
		18:
			Blood.set_test_blood_level("")
			var failed: Array = []
			for k in _results.keys():
				if _results[k] is bool and not bool(_results[k]):
					failed.append(k)
			if failed.is_empty():
				print("BLOOD_TEST RESULT: PASS (all %d checks passed)" % _results.size())
				quit(0)
			else:
				print("BLOOD_TEST RESULT: FAIL failed=%s" % [failed])
				quit(1)
	return false
