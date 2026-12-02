extends Node3D
## INT4 Beehave wiring test (headless only, not part of the game).
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale
##        res://tests/int4_beehave_test.tscn --quit-after 400
## Spawns a REAL Bot (bot.gd) + a target player and checks the
## Beehave tree actually decides the bot's mode:
##   (a) tree exists as a child of the bot, actor is the bot,
##       blackboard is live;
##   (b) full health + target in range -> bt_mode "combat";
##   (c) health dropped to 10 -> bt_mode "retreat";
##   (d) health restored to 100 -> retreat clears, "combat" again;
##   (e) target removed -> bt_mode "patrol".
## Prints PASS/FAIL lines; quits itself at the end.

const BotScript := preload("res://scripts/bot.gd")
const PlayerScript := preload("res://scripts/player.gd")

var _frame: int = 0
var _phase: int = 0
var _bot: Node = null
var _target: Node = null
var _results: Array[String] = []

func _mode() -> String:
	if _bot == null or not is_instance_valid(_bot):
		return "<no bot>"
	var tree: Node = _bot.get("_bt_tree")
	if tree == null:
		return "<no tree>"
	var bb: Node = tree.get("blackboard")
	if bb == null:
		return "<no blackboard>"
	return String(bb.call("get_value", "bt_mode", "<unset>"))

func _check(label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_results.append("PASS " + label + (" (" + detail + ")" if detail != "" else ""))
	else:
		_results.append("FAIL " + label + (" (" + detail + ")" if detail != "" else ""))

func _ready() -> void:
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(200, 1, 200)
	col.shape = shape
	col.position = Vector3(0, -0.5, 0)
	ground.add_child(col)
	add_child(ground)
	_bot = BotScript.new()
	_bot.name = "Bot_0"
	add_child(_bot)
	_bot.global_position = Vector3(0, 1.0, 0)
	_target = PlayerScript.new()
	_target.name = "TestPlayer"
	add_child(_target)
	_target.global_position = Vector3(0, 1.0, 10.0)
	print("[BT-TEST] setup done; bot tree=", str(_bot.get("_bt_tree")))

func _physics_process(_delta: float) -> void:
	_frame += 1
	if _phase == 0 and _frame >= 30:
		_phase = 1
		var tree: Node = _bot.get("_bt_tree")
		_check("tree built as bot child", tree != null and is_instance_valid(tree) and tree.get_parent() == _bot)
		if tree != null:
			_check("tree actor is the bot", tree.get("actor") == _bot)
			_check("tree root has 3 branches (retreat/combat/patrol)", tree.get_child_count() == 1 and tree.get_child(0).get_child_count() == 3)
			_check("blackboard live", tree.get("blackboard") != null)
		_check("mode combat at full health + target", _mode() == "combat", "mode=" + _mode())
		print("[BT-TEST] (b) mode=", _mode(), " health=", str(_bot.get("health")))
		_bot.set("health", 10.0)
	elif _phase == 1 and _frame >= 60:
		_phase = 2
		_check("mode retreat at 10 HP", _mode() == "retreat", "mode=" + _mode())
		print("[BT-TEST] (c) mode=", _mode(), " health=", str(_bot.get("health")), " retreating=", str(_bot.get("_retreating")))
		_bot.set("health", 100.0)
	elif _phase == 2 and _frame >= 120:
		_phase = 3
		_check("retreat clears at 100 HP, combat again", _mode() == "combat" and not bool(_bot.get("_retreating")), "mode=" + _mode() + " retreating=" + str(_bot.get("_retreating")))
		print("[BT-TEST] (d) mode=", _mode(), " retreating=", str(_bot.get("_retreating")))
		_target.queue_free()
		_target = null
	elif _phase == 3 and _frame >= 180:
		_phase = 4
		_check("mode patrol with no target", _mode() == "patrol", "mode=" + _mode())
		print("[BT-TEST] (e) mode=", _mode())
		var failed: int = 0
		for r in _results:
			print("[BT-TEST] " + r)
			if r.begins_with("FAIL"):
				failed += 1
		print("[BT-TEST] SUMMARY: %d passed, %d failed" % [_results.size() - failed, failed])
		get_tree().quit()
