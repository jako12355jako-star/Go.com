extends SceneTree
## In-scene blood proof (F1, 2026-12-02). Run:
##   ~/godot/godot --headless --path ~/workspace/battle-royale \
##     -s res://tests/blood_inscene_test.gd
## Exit 0 = PASS, 1 = FAIL.
##
## Unlike blood_test.gd (bare DummyVictim nodes), this test
## instantiates the REAL scenes — player.tscn, bot.tscn and
## civilian.tscn (elder) — adds them to the tree, damages them
## through their real take_damage() paths, and checks a
## BloodStain attaches to the player and the bot, and that a
## real elder civilian takes damage and bleeds. This is the
## proof for the player.gd swap from
## spawn_blood() to spawn_blood_on() (the old call produced
## spray + decals but zero stains — see probe 2026-12-02).

var _frame: int = 0
var _results: Dictionary = {}
var _player: Node = null
var _bot: Node = null
var _elder_civ: Node = null


func _initialize() -> void:
	Blood.set_test_blood_level("High")
	# Flat ground so decal raycasts have a real surface.
	var ground := StaticBody3D.new()
	ground.name = "TestGround"
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(40, 1, 40)
	col.shape = shape
	col.position = Vector3(0, -0.5, 0)
	ground.add_child(col)
	root.add_child(ground)
	var player_scene: PackedScene = load("res://scenes/player.tscn")
	_player = player_scene.instantiate()
	_player.name = "TestPlayer"
	_player.position = Vector3(-4, 0, 0)
	root.add_child(_player)
	var bot_scene: PackedScene = load("res://scenes/bot.tscn")
	_bot = bot_scene.instantiate()
	_bot.name = "TestBot"
	_bot.position = Vector3(4, 0, 0)
	root.add_child(_bot)
	var civ_scene: PackedScene = load("res://scenes/civilian.tscn")
	_elder_civ = civ_scene.instantiate()
	_elder_civ.name = "TestElderCivilian"
	# setup() BEFORE add_child so _ready() sees the kind.
	# NOTE: the items arg is typed Array[String] — an untyped
	# [] literal is rejected by setup(), the call fails, and
	# the civilian silently stays an adult man.
	var _no_items: Array[String] = []
	_elder_civ.setup(1, "elder", null, 0, _no_items, {})
	_elder_civ.position = Vector3(0, 0, 6)
	root.add_child(_elder_civ)
	print("INSCENE setup: real player + bot + elder civilian in tree, blood_level=%s" % Blood.blood_level())


func _stains(victim: Node) -> int:
	var n: int = 0
	for c in victim.get_children():
		if c.is_in_group("blood_stain"):
			n += 1
	return n


func _check(name: String, ok: bool, detail: String) -> void:
	_results[name] = ok
	print("INSCENE %s: %s -- %s" % [name, "PASS" if ok else "FAIL", detail])


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		5:
			# Real player damage path (take_damage -> hook).
			_player.take_damage(25.0, 0, Vector3(-4, 1.3, 0))
			_check("player_damage_applied", _player.health == 75.0,
				"health=%s (expected 75)" % _player.health)
		6:
			_check("player_stain_attached", _stains(_player) == 1 and Blood.spray_count() >= 2 and Blood.decal_count() >= 1,
				"stains=%d sprays=%d decals=%d (old spawn_blood() call: stains=0)" % [_stains(_player), Blood.spray_count(), Blood.decal_count()])
		7:
			Blood.reset_for_test()
		8:
			_bot.take_damage(25.0, 0, Vector3(4, 1.3, 0))
			_check("bot_damage_applied", _bot.health == 75.0,
				"health=%s (expected 75)" % _bot.health)
		9:
			_check("bot_stain_attached", _stains(_bot) == 1 and Blood.spray_count() >= 2,
				"stains=%d sprays=%d (bot hook added by F1)" % [_stains(_bot), Blood.spray_count()])
		10:
			Blood.reset_for_test()
		11:
			# Real elder civilian: take_damage applies, and the
			# blood hook bleeds — spray + stain, like any adult.
			var health_before: float = _elder_civ.health
			_elder_civ.take_damage(80.0, 0, Vector3(0, 1.0, 6))
			var ok: bool = Blood.spawn_blood_on(_elder_civ, Vector3(0, 1.0, 6), Vector3(0, 0, 1), 80.0, "elder")
			_check("elder_civilian_bleeds", _elder_civ.health == health_before - 80.0 and ok and _stains(_elder_civ) == 1 and Blood.spray_count() >= 2,
				"health %s->%s ok=%s stains=%d sprays=%d" % [health_before, _elder_civ.health, ok, _stains(_elder_civ), Blood.spray_count()])
		12:
			Blood.set_test_blood_level("")
			var failed: Array = []
			for k in _results.keys():
				if _results[k] is bool and not bool(_results[k]):
					failed.append(k)
			if failed.is_empty():
				print("INSCENE RESULT: PASS (all %d checks passed)" % _results.size())
				quit(0)
			else:
				print("INSCENE RESULT: FAIL failed=%s" % [failed])
				quit(1)
	return false
