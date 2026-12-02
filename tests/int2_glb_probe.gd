extends SceneTree
## INT2 .glb probe: loads every new asset (Kenney Furniture Kit,
## Kenney Nature Kit) and prints the
## combined local-space AABB size per file, so house furniture
## placement uses real scales (not guesses). Run:
##   ~/godot/godot --headless --path ~/workspace/battle-royale \
##     -s res://tests/int2_glb_probe.gd
## Exit 0 = all files load with >= 1 mesh.

var _frame: int = 0
var _failed: Array[String] = []
var _files: Array[String] = []


func _collect(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		_failed.append(dir + " (cannot open)")
		return
	d.list_dir_begin()
	var f: String = d.get_next()
	while f != "":
		if f.ends_with(".glb"):
			_files.append(dir + "/" + f)
		f = d.get_next()
	d.list_dir_end()


# Returns [AABB, first: bool] — GDScript has no out-params.
func _aabb_rec2(node: Node, xform: Transform3D, box: AABB, first: bool) -> Array:
	var cur_box: AABB = box
	var cur_first: bool = first
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			var world: AABB = xform * mi.mesh.get_aabb()
			if cur_first:
				cur_box = world
				cur_first = false
			else:
				cur_box = cur_box.merge(world)
	var node_xform: Transform3D = xform
	if node is Node3D:
		node_xform = xform * (node as Node3D).transform
	for c in node.get_children():
		var res: Array = _aabb_rec2(c, node_xform, cur_box, cur_first)
		cur_box = res[0]
		cur_first = res[1]
	return [cur_box, cur_first]


func _count_meshes(root: Node) -> int:
	var n: int = 0
	if root is MeshInstance3D and (root as MeshInstance3D).mesh != null:
		n += 1
	for c in root.get_children():
		n += _count_meshes(c)
	return n


func _initialize() -> void:
	_collect("res://assets/models/furniture")
	_collect("res://assets/models/nature")
	_files.sort()
	print("INT2 GLB probe: %d files" % _files.size())


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 2:
		for path in _files:
			var res: Resource = load(path)
			if res == null or not (res is PackedScene):
				_failed.append(path + " (load failed)")
				print("GLB %s: FAIL load" % path)
				continue
			var inst: Node = (res as PackedScene).instantiate()
			root.add_child(inst)
			var meshes: int = _count_meshes(inst)
			var res2: Array = _aabb_rec2(inst, Transform3D.IDENTITY, AABB(), true)
			var box: AABB = res2[0]
			var ok: bool = meshes >= 1
			if not ok:
				_failed.append(path + " (0 meshes)")
			print("GLB %s: %s meshes=%d size=%s" % [path, "PASS" if ok else "FAIL", meshes, str(box.size)])
			inst.queue_free()
		if _failed.is_empty():
			print("INT2 GLB RESULT: PASS (all %d files)" % _files.size())
			quit(0)
		else:
			print("INT2 GLB RESULT: FAIL %s" % [_failed])
			quit(1)
	return false
