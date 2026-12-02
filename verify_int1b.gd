extends SceneTree
func _check(label: String, node: Node3D) -> void:
	root.add_child(node)
	var skel: Skeleton3D = null
	var stack: Array = [node]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is Skeleton3D:
			skel = n as Skeleton3D
			break
		for c in n.get_children():
			stack.append(c)
	if skel == null:
		print("FAIL ", label, ": no skeleton")
		return
	var head_i: int = skel.find_bone("Bip01 Head")
	var pel_i: int = skel.find_bone("Bip01 Pelvis")
	var foot_i: int = skel.find_bone("Bip01 L Foot")
	var head_y: float = skel.get_bone_global_pose(head_i).origin.y if head_i >= 0 else -1.0
	var pel_y: float = skel.get_bone_global_pose(pel_i).origin.y if pel_i >= 0 else -1.0
	var foot_y: float = skel.get_bone_global_pose(foot_i).origin.y if foot_i >= 0 else -1.0
	# global bone pos (node is at origin, unscaled, in tree)
	var head_g: Vector3 = skel.to_global(skel.get_bone_global_pose(head_i).origin) if head_i >= 0 else Vector3.ZERO
	print("BONES ", label, ": head_y=", snappedf(head_g.y, 0.02), " pelvis_y=", snappedf(skel.to_global(skel.get_bone_global_pose(pel_i).origin).y, 0.02), " foot_y=", snappedf(skel.to_global(skel.get_bone_global_pose(foot_i).origin).y, 0.02))

func _init() -> void:
	_check("civilian_man", ModelLoader.load_civilian("man"))
	_check("civilian_woman", ModelLoader.load_civilian("woman"))
	_check("civilian_elder", ModelLoader.load_civilian("elder"))
	_check("falcon", ModelLoader.load_character("falcon"))
	quit(0)
