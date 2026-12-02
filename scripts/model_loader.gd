extends RefCounted
class_name ModelLoader
## Loads the original Blender .glb models for Desert Storm.
##
## All models are built by assets/models/src/build_models.py (Blender 4.0.2
## headless, original geometry — no branded cars, no copied game assets).
## See assets/models/README.md for the full inventory + integration spec.
##
## CONTRACT:
##   * Every loader returns an instanced Node3D, or null if the file is
##     missing/broken. NEVER crashes: callers keep their existing primitive
##     builder as the fallback, e.g.:
##         var body: Node3D = ModelLoader.load_character("viper")
##         if body == null:
##             _build_body()  # old primitive builder, unchanged
##         else:
##             add_child(body)
##   * All models are authored at 1 unit = 1 metre, origin at ground centre.
##   * Characters face +Z (Godot), vehicles nose toward -Z (vehicle.gd
##     forward), weapons muzzle toward +Z, houses door toward +Z.
##   * Limb pivots (ArmL/ArmR/LegL/LegR) and wheel pivots
##     (WheelFL/WheelFR/WheelRL/WheelRR) are Empty nodes inside the GLB;
##     use find_node() / get_wheel_pivots() to reach them.
##   * Civilians: load_civilian("man"|"woman"|"elder") — ADULTS ONLY.
##     User order 2026-12-02: children do not exist in this game at all;
##     no child models, no child characters, no child-scale models.

const MODEL_DIR := "res://assets/models/"

const CHARACTERS: Dictionary = {
	"falcon": "character_falcon.glb",
	"viper": "character_viper.glb",
	"titan": "character_titan.glb",
}
const VEHICLES: Dictionary = {
	"suv": "vehicle_suv.glb",
	"pickup": "vehicle_pickup.glb",
}
const WEAPONS: Dictionary = {
	"rifle": "weapon_rifle.glb",
	"pistol": "weapon_pistol.glb",
	"shotgun": "weapon_shotgun.glb",
	"smg": "weapon_smg.glb",
	"rocket": "weapon_rocket.glb",
}
const TREES: Dictionary = {
	"round": "tree_round.glb",
	"pine": "tree_pine.glb",
}
const PROPS: Dictionary = {
	"crate": "crate.glb",
	"barrel": "barrel.glb",
}
const CIVILIANS: Dictionary = {
	"man": "civilian_man.glb",
	"woman": "civilian_woman.glb",
	"elder": "civilian_elder.glb",
}

## INT1 (2026-12-02) — menu hero soldier (F2 menu rebuild, target
## image inside-01). Microsoft Rocketbox avatar Military_Male_04
## ("sm005"), MIT — see docs/attribution-int1.md. Real rigged human:
## 1.85 m, 7,636 verts, 80-bone Bip01 skeleton (full finger chains,
## face bones: eyes/jaw/lips/cheeks/brows/nose), ACU digital camo,
## helmet with night-vision mount, tactical vest + pouches, knee pad,
## combat knife, boots; 1024 px colour + normal textures embedded.
## Faces +Z, origin at ground centre, same contract as above.
## A "GunMount" Empty sits at Godot (0.35, 1.25, 0.35) — parent the
## rifle (res://assets/models/weapon_rifle.glb) there; the Rocketbox
## soldier ships with a combat knife, not a rifle.
## No animations are baked into this file yet — the 15-clip Quaternius
## UAL bake (idle/walk/run/sprint/crouch/jump/aim/fire/reload/death/hit)
## is in progress (see docs/attribution-int1.md); the fighter GLBs
## (character_falcon/viper/titan.glb) will carry the baked clips.
const MENU_SOLDIER_PATH := "res://assets/models/characters/menu_soldier.glb"

## Generic load: returns an instanced Node3D, or null on any failure.
static func load_model(file_name: String) -> Node3D:
	var path: String = MODEL_DIR + file_name
	if not ResourceLoader.exists(path):
		push_warning("ModelLoader: missing model file: " + path)
		return null
	var res: Resource = load(path)
	if res == null:
		push_warning("ModelLoader: failed to load resource: " + path)
		return null
	if res is PackedScene:
		var node: Node = (res as PackedScene).instantiate()
		if node is Node3D:
			return node as Node3D
		push_warning("ModelLoader: " + path + " did not instance a Node3D")
		if node != null:
			node.queue_free()
		return null
	push_warning("ModelLoader: " + path + " is not a PackedScene")
	return null

static func has_model(file_name: String) -> bool:
	return ResourceLoader.exists(MODEL_DIR + file_name)

## --- typed loaders (unknown key -> default variant, never null-crash) ---
static func load_character(variant: String) -> Node3D:
	var key: String = variant.to_lower()
	if not CHARACTERS.has(key):
		key = "viper"
	return load_model(CHARACTERS[key])

## INT1 menu hero soldier (see MENU_SOLDIER_PATH above). Returns the
## instanced soldier Node3D, or null if the file is missing/broken.
## Same never-crash contract as the other loaders. F2 usage:
##   var soldier: Node3D = ModelLoader.load_menu_soldier()
##   var mount: Node3D = ModelLoader.get_gun_mount(soldier)
##   mount.add_child(ModelLoader.load_weapon("rifle"))
static func load_menu_soldier() -> Node3D:
	if not ResourceLoader.exists(MENU_SOLDIER_PATH):
		push_warning("ModelLoader: missing menu soldier: " + MENU_SOLDIER_PATH)
		return null
	var res: Resource = load(MENU_SOLDIER_PATH)
	if res == null or not (res is PackedScene):
		push_warning("ModelLoader: failed to load menu soldier: " + MENU_SOLDIER_PATH)
		return null
	var node: Node = (res as PackedScene).instantiate()
	if node is Node3D:
		return node as Node3D
	push_warning("ModelLoader: menu soldier did not instance a Node3D")
	if node != null:
		node.queue_free()
	return null

static func load_vehicle(kind: String) -> Node3D:
	var key: String = kind.to_lower()
	if not VEHICLES.has(key):
		key = "suv"
	return load_model(VEHICLES[key])

static func load_weapon(kind: String) -> Node3D:
	var key: String = kind.to_lower()
	if not WEAPONS.has(key):
		key = "rifle"
	return load_model(WEAPONS[key])

static func load_house() -> Node3D:
	return load_model("house.glb")

static func load_tree(kind: String) -> Node3D:
	var key: String = kind.to_lower()
	if not TREES.has(key):
		key = "round"
	return load_model(TREES[key])

static func load_prop(kind: String) -> Node3D:
	var key: String = kind.to_lower()
	if not PROPS.has(key):
		key = "crate"
	return load_model(PROPS[key])

static func load_civilian(kind: String) -> Node3D:
	var key: String = kind.to_lower()
	if not CIVILIANS.has(key):
		key = "man"
	return load_model(CIVILIANS[key])

## --- node lookup helpers ---
static func find_node(root: Node, node_name: String) -> Node:
	if root == null:
		return null
	if root.name == node_name:
		return root
	for child in root.get_children():
		var found: Node = find_node(child, node_name)
		if found != null:
			return found
	return null

## Wheel pivots of a loaded vehicle, in order [FL, FR, RL, RR].
## Each is the Empty that the wheel meshes hang under; spin the wheel
## meshes (children) and steer the front pivots, exactly like the old
## _wheel_nodes / _front_pivots arrays in vehicle.gd.
static func get_wheel_pivots(vehicle_root: Node) -> Array:
	var out: Array = []
	for pname in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		out.append(find_node(vehicle_root, pname))
	return out

## Limb pivot of a loaded character/civilian ("ArmL", "ArmR", "LegL", "LegR").
static func get_limb_pivot(character_root: Node, pivot_name: String) -> Node3D:
	var n: Node = find_node(character_root, pivot_name)
	return n as Node3D

## Muzzle reference of a loaded weapon ("Muzzle" Empty at the barrel tip).
## Use for muzzle flash / tracer start instead of a hardcoded offset.
static func get_muzzle(weapon_root: Node) -> Node3D:
	var n: Node = find_node(weapon_root, "Muzzle")
	return n as Node3D

## Gun mount of a loaded character ("GunMount" Empty at the old gun
## position, Godot (0.35, 1.25, 0.35)). Parent the loaded weapon there.
static func get_gun_mount(character_root: Node) -> Node3D:
	var n: Node = find_node(character_root, "GunMount")
	return n as Node3D

## INT1 — AnimationPlayer of a loaded character (the baked UAL clips
## live on it once the bake lands). Null when the file has no clips
## yet — callers must treat that as "play nothing", never crash.
static func get_character_animation_player(character_root: Node) -> AnimationPlayer:
	if character_root == null:
		return null
	for child in character_root.get_children():
		if child is AnimationPlayer:
			return child as AnimationPlayer
		var deep: AnimationPlayer = get_character_animation_player(child)
		if deep != null:
			return deep
	return null

## INT1 — play a baked clip (e.g. "Idle_Loop", "Walk_Loop") on a loaded
## character. Returns true when the clip exists and started.
static func play_character_animation(character_root: Node, clip_name: String) -> bool:
	var player: AnimationPlayer = get_character_animation_player(character_root)
	if player == null or not player.has_animation(clip_name):
		return false
	player.play(clip_name)
	return true

## Inventory: which model files actually exist on disk right now.
static func available_models() -> Array:
	var out: Array = []
	var all: Array = []
	all.append_array(CHARACTERS.values())
	all.append_array(VEHICLES.values())
	all.append_array(WEAPONS.values())
	all.append_array(TREES.values())
	all.append_array(PROPS.values())
	all.append_array(CIVILIANS.values())
	all.append("house.glb")
	for f in all:
		if has_model(f):
			out.append(f)
	return out
