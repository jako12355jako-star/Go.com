extends SceneTree
## F3 Blood Polish proof (2026-12-02). Run:
##   ~/godot/godot --headless --path ~/workspace/battle-royale \
##     -s res://tests/blood_polish_test.gd
## Exit 0 = PASS, 1 = FAIL. Prints BLOOD_POLISH lines.
##
## Covers only what F3 changed (the original 8 checks still
## live in tests/blood_test.gd, 5 in blood_inscene_test.gd):
##   * splat texture is dark cinematic red, not bright cartoon red
##   * spray counts scaled by weapon/damage inside the 29-64 range
##   * heavy hits leave a second satellite decal; decals persist 25 s
##   * body stain sits at the hit height ON the torso surface
##     (not at the body centre, where it was occluded)
##   * Blood.spawn_blood_for_civilian() bleeds adult civilians and
##     refuses null victims / blood Off

class DummyVictim extends Node3D:
	var kind: String = "adult"
	func can_be_harmed() -> bool:
		return true

class DummyCivilian extends Node3D:
	var kind: String = "civilian_man"
	func can_be_harmed() -> bool:
		return true

var _frame: int = 0
var _results: Dictionary = {}
var _pistol_main: int = -1
var _adult: DummyVictim
var _adult_civ: DummyCivilian
var _elder_civ: DummyCivilian


func _initialize() -> void:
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
	root.add_child(_adult)
	_adult_civ = DummyCivilian.new()
	_adult_civ.name = "AdultCivilian"
	_adult_civ.kind = "civilian_man"
	_adult_civ.add_to_group("civilian")
	_adult_civ.add_to_group("civilian_harmable")
	root.add_child(_adult_civ)
	_elder_civ = DummyCivilian.new()
	_elder_civ.name = "ElderCivilian"
	_elder_civ.kind = "civilian_elder"
	_elder_civ.add_to_group("civilian")
	_elder_civ.add_to_group("civilian_harmable")
	root.add_child(_elder_civ)
	print("BLOOD_POLISH setup: ground + adult / adult civilian / elder civilian in tree")


func _count(group: String) -> int:
	return get_nodes_in_group(group).size()


func _spray_amounts() -> Array:
	var out: Array = []
	for n in get_nodes_in_group("blood_spray"):
		out.append(int((n as GPUParticles3D).amount))
	return out


func _stains(victim: Node) -> Array:
	var out: Array = []
	for c in victim.get_children():
		if c.is_in_group("blood_stain"):
			out.append(c)
	return out


func _check(name: String, ok: bool, detail: String) -> void:
	_results[name] = ok
	print("BLOOD_POLISH %s: %s -- %s" % [name, "PASS" if ok else "FAIL", detail])


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		5:
			# (1) Texture colour: dark cinematic red — average
			# non-transparent red in (0.25, 0.65), strongly
			# red-dominant (r > 6x green/blue). The old bright
			# texture averaged r ~ 0.85.
			var img: Image = Image.load_from_file("res://assets/particles/blood.png")
			var tr: float = 0.0
			var tg: float = 0.0
			var tb: float = 0.0
			var n: int = 0
			for y in range(img.get_height()):
				for x in range(img.get_width()):
					var c: Color = img.get_pixel(x, y)
					if c.a > 0.16:
						tr += c.r
						tg += c.g
						tb += c.b
						n += 1
			var ar: float = tr / maxf(1.0, float(n))
			var ag: float = tg / maxf(1.0, float(n))
			var ab: float = tb / maxf(1.0, float(n))
			_check("texture_dark_red", n > 5000 and ar > 0.25 and ar < 0.65 and ar > 6.0 * ag and ar > 6.0 * ab,
				"pixels=%d avg RGB=(%.2f, %.2f, %.2f)" % [n, ar, ag, ab])
		6:
			Blood.reset_for_test()
		7:
			# (2) Spray scaling: pistol 15 -> main spray 30,
			# inside the kept 29-64 range.
			Blood.set_test_blood_level("High")
			Blood.spawn_blood(Vector3(0, 1.2, 0), Vector3(0, 0, 1), 15.0, "adult")
			var pistol: Array = _spray_amounts()
			_pistol_main = int(pistol[0]) if pistol.size() > 0 else -1
			Blood.reset_for_test()
			_check("pistol_spray_30", _pistol_main == 30, "main spray amount=%d (expected 30)" % _pistol_main)
		8:
			# Rocket 80 -> main spray capped at 64.
			Blood.set_test_blood_level("High")
			Blood.spawn_blood(Vector3(0, 1.2, 0), Vector3(0, 0, 1), 80.0, "adult")
			var rocket: Array = _spray_amounts()
			var rmain: int = int(rocket[0]) if rocket.size() > 0 else -1
			_check("rocket_spray_64", rmain == 64 and rmain > _pistol_main,
				"main spray amount=%d (expected 64, pistol was %d)" % [rmain, _pistol_main])
		9:
			Blood.reset_for_test()
		10:
			# (3) Heavy hit: main decal + satellite splatter.
			Blood.set_test_blood_level("High")
			Blood.spawn_blood(Vector3(0, 1.2, 0), Vector3(0, 0, 1), 80.0, "adult")
			_check("heavy_two_decals", Blood.decal_count() >= 2 and Blood.DECAL_LIFETIME >= 20.0,
				"decals=%d lifetime=%.0f (expected >=2, >=20 s)" % [Blood.decal_count(), Blood.DECAL_LIFETIME])
		11:
			Blood.reset_for_test()
		12:
			# (4) Stain at hit height, ON the torso surface:
			# side hit at (0.5, 1.1, 0) -> stain y ~1.1 and
			# pushed out to x ~0.48 (old: (0, 1.15, 0), dead
			# centre inside the torso, occluded from outside).
			Blood.set_test_blood_level("High")
			Blood.spawn_blood_on(_adult, Vector3(0.5, 1.1, 0), Vector3(0, 0, 1), 25.0, "adult")
			var st: Array = _stains(_adult)
			var ok: bool = st.size() == 1
			var detail: String = "stains=%d" % st.size()
			if ok:
				var p: Vector3 = (st[0] as Node3D).position
				ok = absf(p.y - 1.1) < 0.06 and p.x > 0.4
				detail = "stain pos=%s (expected y~1.1, x>0.4 on torso surface)" % p
			_check("stain_at_hit_on_surface", ok, detail)
		13:
			Blood.reset_for_test()
		14:
			# (5) Civilian helper: adult civilian bleeds.
			Blood.set_test_blood_level("High")
			var ok2: bool = Blood.spawn_blood_for_civilian(_adult_civ, Vector3(0, 1.2, 0), Vector3(0, 0, 1), 25.0)
			_check("civilian_adult_bleeds", ok2 and Blood.spray_count() >= 2 and _stains(_adult_civ).size() == 1,
				"ok=%s sprays=%d stains=%d (F1 gap: adults bled nothing)" % [ok2, Blood.spray_count(), _stains(_adult_civ).size()])
		15:
			Blood.reset_for_test()
		16:
			# (6) Civilian helper: elder civilian bleeds too.
			Blood.set_test_blood_level("High")
			var ok3: bool = Blood.spawn_blood_for_civilian(_elder_civ, Vector3(0, 1.0, 0), Vector3(0, 0, 1), 80.0)
			_check("civilian_elder_bleeds", ok3 and Blood.spray_count() >= 2 and _stains(_elder_civ).size() == 1,
				"ok=%s sprays=%d decals=%d stains=%d" % [ok3, Blood.spray_count(), Blood.decal_count(), _stains(_elder_civ).size()])
		17:
			# (7) Helper guards: null victim + blood Off.
			var ok_null: bool = Blood.spawn_blood_for_civilian(null, Vector3(0, 1.2, 0), Vector3(0, 0, 1), 25.0)
			Blood.set_test_blood_level("Off")
			var ok_off: bool = Blood.spawn_blood_for_civilian(_adult_civ, Vector3(0, 1.2, 0), Vector3(0, 0, 1), 25.0)
			_check("civilian_helper_guards", (not ok_null) and (not ok_off) and Blood.spray_count() == 0,
				"null ok=%s off ok=%s sprays=%d (both must refuse)" % [ok_null, ok_off, Blood.spray_count()])
		18:
			Blood.set_test_blood_level("")
			var failed: Array = []
			for k in _results.keys():
				if _results[k] is bool and not bool(_results[k]):
					failed.append(k)
			if failed.is_empty():
				print("BLOOD_POLISH RESULT: PASS (all %d checks passed)" % _results.size())
				quit(0)
			else:
				print("BLOOD_POLISH RESULT: FAIL failed=%s" % [failed])
				quit(1)
	return false
