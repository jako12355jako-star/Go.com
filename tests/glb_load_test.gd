extends SceneTree
## .glb load proof (F1, 2026-12-02). Run:
##   ~/godot/godot --headless --path ~/workspace/battle-royale \
##     -s res://tests/glb_load_test.gd
## Exit 0 = PASS (every .glb loads and instantiates non-empty),
## 1 = FAIL (a file fails to load or instantiates empty).
## Prints one GLB line per file: mesh count + child count.
## Loadability is NOT usage — which files the game actually
## uses is recorded in docs/audit-wiring.md (ModelLoader has
## no game callers; only the 3 civilian .glb files are loaded
## by live game code, via civilian.gd).

const MODELS: Array[String] = [
	"barrel.glb",
	"character_falcon.glb",
	"character_titan.glb",
	"character_viper.glb",
	"civilian_elder.glb",
	"civilian_man.glb",
	"civilian_woman.glb",
	"crate.glb",
	"house.glb",
	"tree_pine.glb",
	"tree_round.glb",
	"vehicle_pickup.glb",
	"vehicle_suv.glb",
	"weapon_pistol.glb",
	"weapon_rifle.glb",
	"weapon_rocket.glb",
	"weapon_shotgun.glb",
	"weapon_smg.glb",
]

var _frame: int = 0
var _failed: Array[String] = []


func _count_meshes(root: Node) -> int:
	var n: int = 0
	if root is MeshInstance3D and (root as MeshInstance3D).mesh != null:
		n += 1
	for c in root.get_children():
		n += _count_meshes(c)
	return n


func _initialize() -> void:
	print("GLB load test: %d files in res://assets/models/" % MODELS.size())


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 2:
		for file_name in MODELS:
			var path: String = "res://assets/models/" + file_name
			var res: Resource = load(path)
			if res == null:
				_failed.append(file_name + " (load returned null)")
				print("GLB %s: FAIL load returned null" % file_name)
				continue
			if not (res is PackedScene):
				_failed.append(file_name + " (not a PackedScene: %s)" % res.get_class())
				print("GLB %s: FAIL not a PackedScene (%s)" % [file_name, res.get_class()])
				continue
			var inst: Node = (res as PackedScene).instantiate()
			root.add_child(inst)
			var meshes: int = _count_meshes(inst)
			var children: int = inst.get_child_count()
			var ok: bool = meshes >= 1
			if not ok:
				_failed.append(file_name + " (instantiates with 0 meshes)")
			print("GLB %s: %s -- meshes=%d children=%d" % [file_name, "PASS" if ok else "FAIL", meshes, children])
			inst.queue_free()
		if _failed.is_empty():
			print("GLB RESULT: PASS (all %d .glb files load and instantiate with >= 1 mesh)" % MODELS.size())
			quit(0)
		else:
			print("GLB RESULT: FAIL failed=%s" % [_failed])
			quit(1)
	return false
