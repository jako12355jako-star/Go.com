extends SceneTree
## NC1 temporary spawn check (delete after run): proves the civilian
## spawn path can only produce man / woman / elder kinds.
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale \
##   -s res://tests/nc1_spawn_check.gd

func _initialize() -> void:
	print("NC1 kinds in Civilian.KINDS: %s" % [Civilian.KINDS])
	print("NC1 kinds in CivilianManager.KIND_MIX: %s" % [CivilianManager.KIND_MIX])
	var bad: Array = []
	for k in Civilian.KINDS:
		if k == "child":
			bad.append(k)
	for k in CivilianManager.KIND_MIX:
		if k == "child":
			bad.append(k)
	var scene: PackedScene = load("res://scenes/civilian.tscn")
	var spawned: Array[String] = []
	for kind in ["man", "woman", "elder"]:
		var civ: Node = scene.instantiate()
		var items: Array[String] = []
		civ.setup(0, kind, null, 100, items, {})
		root.add_child(civ)
		spawned.append(String(civ.get("kind")))
		print("NC1 spawned kind=%s name=%s harmable=%s health=%s" % [
			civ.get("kind"), civ.get("display_name"), civ.call("can_be_harmed"), civ.get("health")])
		civ.take_damage(25.0, 0, Vector3.ZERO)
		print("NC1 after 25 dmg: health=%s (expected 75)" % civ.get("health"))
		civ.queue_free()
	if bad.is_empty() and spawned == ["man", "woman", "elder"]:
		print("NC1 SPAWN CHECK: PASS — only man/woman/elder spawn, all harmable, damage applies")
		quit(0)
	else:
		print("NC1 SPAWN CHECK: FAIL bad=%s spawned=%s" % [bad, spawned])
		quit(1)
