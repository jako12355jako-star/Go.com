extends SceneTree
func _report(label: String, node: Node3D) -> void:
	if node == null:
		print("FAIL ", label, ": null")
		return
	var meshes := 0
	var skels := 0
	var bones := 0
	var anim: AnimationPlayer = null
	var stack: Array = [node]
	var min_y := 999.0
	var max_y := -999.0
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is Skeleton3D:
			skels += 1
			bones = (n as Skeleton3D).get_bone_count()
		if n is MeshInstance3D:
			meshes += 1
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				var aabb: AABB = mi.get_aabb()
				min_y = minf(min_y, aabb.position.y)
				max_y = maxf(max_y, aabb.position.y + aabb.size.y)
		if n is AnimationPlayer:
			anim = n as AnimationPlayer
		for c in n.get_children():
			stack.append(c)
	var mount: Node3D = ModelLoader.get_gun_mount(node)
	print("OK ", label, ": meshes=", meshes, " skeletons=", skels, " bones=", bones,
		" height_y=[", snappedf(min_y, 0.01), ",", snappedf(max_y, 0.01), "]",
		" gunmount=", mount != null,
		" anims=", anim.get_animation_list() if anim != null else "none")

func _init() -> void:
	_report("falcon", ModelLoader.load_character("falcon"))
	_report("viper", ModelLoader.load_character("viper"))
	_report("titan", ModelLoader.load_character("titan"))
	_report("civilian_man", ModelLoader.load_civilian("man"))
	_report("civilian_woman", ModelLoader.load_civilian("woman"))
	_report("civilian_elder", ModelLoader.load_civilian("elder"))
	_report("menu_soldier", ModelLoader.load_menu_soldier())
	quit(0)
