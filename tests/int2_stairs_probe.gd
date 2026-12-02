extends SceneTree
var _frame: int = 0
func _initialize() -> void:
	print("STAIRS probe v2")
func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 2:
		var res: Resource = load("res://assets/models/furniture/stairs.glb")
		var inst: Node = (res as PackedScene).instantiate()
		root.add_child(inst)
		var mi: MeshInstance3D = null
		for c in inst.get_children():
			if c is MeshInstance3D:
				mi = c
		if mi != null and mi.mesh != null:
			var arr: Array = mi.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			# Mesh spans x 0..1.82, z -0.79..0: mean y in low-x vs high-x bins.
			var lo_y: float = 0.0
			var lo_n: int = 0
			var hi_y: float = 0.0
			var hi_n: int = 0
			for p in v:
				if p.x < 0.6:
					lo_y += p.y
					lo_n += 1
				elif p.x > 1.2:
					hi_y += p.y
					hi_n += 1
			print("STAIRS x<0.6 mean_y=", lo_y / maxf(lo_n, 1), " (n=", lo_n, ")  x>1.2 mean_y=", hi_y / maxf(hi_n, 1), " (n=", hi_n, ")")
			print("STAIRS verdict: rises toward ", "+X" if (hi_y / maxf(hi_n, 1)) > (lo_y / maxf(lo_n, 1)) else "-X")
		quit(0)
	return false
