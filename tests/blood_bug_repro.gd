extends SceneTree
## Corrected repro for the coordinator's blood_bug_repro mystery
## (F1, 2026-12-02). Run:
##   ~/godot/godot --headless --path ~/workspace/battle-royale \
##     -s res://tests/blood_bug_repro.gd
## Exit 0 = PASS, 1 = FAIL.
##
## ANSWER TO THE OPEN QUESTION (proven by this file):
## The old repro ran its code in _init(). In -s SceneTree mode
## the script instance IS the main loop, and during _init()
## Engine.get_main_loop() is still null — so the old line 8
## (`tree.current_scene` on a null tree) threw a SCRIPT ERROR
## and _init() aborted before quit() was ever called, which is
## why the process HUNG until SIGTERM. Any guarded variant that
## survived _init() then called Blood.spawn_blood(), which also
## reads Engine.get_main_loop() — still null that early — and
## returns false with sprays=0 and NO error, exactly as the
## coordinator saw. It was a -s _init() artefact, NOT a
## blood_level/settings problem and NOT a spawn_blood bug:
## blood_level() printed High even in the broken run.
## Proof: this file does the SAME calls from _initialize() /
## _process() (where the main loop exists) and they succeed.
## blood_test.gd works for the same reason (it uses
## _initialize() + _process frames, never _init()).

class DummyVictim extends Node3D:
	var kind: String = "adult"
	func can_be_harmed() -> bool:
		return true

var _frame: int = 0
var _init_main_loop_null: bool = false
var _results: Dictionary = {}
var _victim: DummyVictim


func _init() -> void:
	# The ONLY thing _init() may safely do: observe, guarded.
	# Engine.get_main_loop() is null here — dereferencing it
	# (as the old repro did) errors and aborts _init(), so
	# quit() is never reached and the process hangs.
	_init_main_loop_null = Engine.get_main_loop() == null
	print("REPRO _init: Engine.get_main_loop() == null -> %s (expected true: the loop is not registered yet)" % _init_main_loop_null)


func _initialize() -> void:
	print("REPRO _initialize: Engine.get_main_loop() == null -> %s (expected false)" % (Engine.get_main_loop() == null))
	print("REPRO _initialize: current_scene=%s root=%s" % [current_scene, root])
	var ground := StaticBody3D.new()
	ground.name = "TestGround"
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(40, 1, 40)
	col.shape = shape
	col.position = Vector3(0, -0.5, 0)
	ground.add_child(col)
	root.add_child(ground)
	_victim = DummyVictim.new()
	_victim.name = "PlainNode3DVictim"
	root.add_child(_victim)
	Blood.set_test_blood_level("High")
	print("REPRO blood_level=%s" % Blood.blood_level())


func _check(name: String, ok: bool, detail: String) -> void:
	_results[name] = ok
	print("REPRO %s: %s -- %s" % [name, "PASS" if ok else "FAIL", detail])


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		3:
			# Same calls the old _init() repro made, now from a
			# frame where the main loop exists.
			var ok1: bool = Blood.spawn_blood(Vector3(0, 1.2, 0), Vector3(0, 0, 1), 25.0, "player")
			_check("init_artefact_plain_victim", _init_main_loop_null and ok1 and Blood.spray_count() >= 2,
				"_init loop was null=%s, spawn_blood ok=%s sprays=%d (old repro: ok=false sprays=0)" % [_init_main_loop_null, ok1, Blood.spray_count()])
		4:
			Blood.reset_for_test()
		5:
			var ok2: bool = Blood.spawn_blood_on(_victim, Vector3(0, 1.2, 0), Vector3(0, 0, 1), 25.0, "player")
			var stains: int = 0
			for c in _victim.get_children():
				if c.is_in_group("blood_stain"):
					stains += 1
			_check("spawn_blood_on_plain_victim", ok2 and stains == 1 and Blood.spray_count() >= 2,
				"ok=%s sprays=%d stains=%d (old repro: ok=false sprays=0)" % [ok2, Blood.spray_count(), stains])
		6:
			Blood.set_test_blood_level("")
			var failed: Array = []
			for k in _results.keys():
				if _results[k] is bool and not bool(_results[k]):
					failed.append(k)
			if failed.is_empty():
				print("REPRO RESULT: PASS — old ok=false was the _init() artefact, not a blood bug")
				quit(0)
			else:
				print("REPRO RESULT: FAIL failed=%s" % [failed])
				quit(1)
	return false
