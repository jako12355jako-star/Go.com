extends SceneTree
var _frame: int = 0
var _files: Array[String] = [
	"res://assets/models/furniture/table.glb",
	"res://assets/models/furniture/chair.glb",
	"res://assets/models/furniture/bedSingle.glb",
	"res://assets/models/furniture/loungeSofa.glb",
	"res://assets/models/furniture/kitchenFridge.glb",
	"res://assets/models/furniture/lampRoundFloor.glb",
	"res://assets/models/furniture/televisionModern.glb",
	"res://assets/models/furniture/rugRectangle.glb",
	"res://assets/models/furniture/toilet.glb",
	"res://assets/models/furniture/stairs.glb",
	"res://assets/models/nature/tree_palm.glb",
	"res://assets/models/nature/tree_palmTall.glb",
	"res://assets/models/nature/cactus_tall.glb",
	"res://assets/models/nature/rock_largeA.glb",
	"res://assets/models/nature/rock_tallA.glb",
	"res://assets/models/nature/plant_bush.glb",
	"res://assets/models/nature/fence_simple.glb",
]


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


func _initialize() -> void:
	print("AABB probe: %d files" % _files.size())


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 2:
		for path in _files:
			var res: Resource = load(path)
			if res == null or not (res is PackedScene):
				print("AABB %s: FAIL load" % path)
				continue
			var inst: Node = (res as PackedScene).instantiate()
			root.add_child(inst)
			var r: Array = _aabb_rec2(inst, Transform3D.IDENTITY, AABB(), true)
			var box: AABB = r[0]
			print("AABB %s: pos=%s size=%s" % [path, str(box.position), str(box.size)])
			inst.queue_free()
		print("AABB DONE")
		quit(0)
	return false
