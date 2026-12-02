extends SceneTree
## TEMP probe (W2b): dump node names of the 6 adult .glb files.
## Deleted after use. Run: godot --headless --path ~/workspace/battle-royale --import
##   then: godot --headless --path ~/workspace/battle-royale -s res://tests/_probe_nodes.gd

func _dump(node: Node, depth: int) -> void:
	print("  ", "  ".repeat(depth), node.name, " (", node.get_class(), ")")
	for c in node.get_children():
		_dump(c, depth + 1)


func _initialize() -> void:
	for path in [
		"res://assets/models/character_falcon.glb",
		"res://assets/models/character_viper.glb",
		"res://assets/models/character_titan.glb",
		"res://assets/models/civilian_man.glb",
		"res://assets/models/civilian_woman.glb",
		"res://assets/models/civilian_elder.glb",
	]:
		print("=== ", path, " exists=", FileAccess.file_exists(path))
		var packed: PackedScene = load(path) as PackedScene
		if packed == null:
			print("  LOAD FAILED")
			continue
		var inst: Node = packed.instantiate()
		_dump(inst, 0)
		inst.queue_free()
	quit(0)
