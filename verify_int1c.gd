extends SceneTree
func _global_height(label: String, node: Node3D) -> void:
	root.add_child(node)
	# let the tree settle one frame so global transforms are valid
	await process_frame
	var gmin := Vector3(999, 999, 999)
	var gmax := Vector3(-999, -999, -999)
	var stack: Array = [node]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				var a: AABB = mi.get_aabb()
				var ga: AABB = mi.global_transform * a
				gmin = gmin.min(ga.position)
				gmax = gmax.max(ga.position + ga.size)
		for c in n.get_children():
			stack.append(c)
	print("GLOBAL ", label, ": y=[", snappedf(gmin.y, 0.02), ",", snappedf(gmax.y, 0.02), "] height=", snappedf(gmax.y - gmin.y, 0.02))

func _init() -> void:
	_global_height("civilian_man", ModelLoader.load_civilian("man"))
	_global_height("civilian_woman", ModelLoader.load_civilian("woman"))
	_global_height("civilian_elder", ModelLoader.load_civilian("elder"))
	_global_height("falcon", ModelLoader.load_character("falcon"))
	quit(0)
