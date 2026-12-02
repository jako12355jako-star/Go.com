extends Node3D
class_name CivilianManager
## Spawns and runs the civilian NPC system for Dust Valley.
##
## READS HOUSES AT RUNTIME (never hardcoded): house nodes are
## taken from group "house" (built by map.gd) and loot/vehicle
## positions from the live Map node / group "vehicle".
##
## TWO PLAYER PATHS:
##   (a) HARM / ROB. Shooting a civilian
##       (player.gd hitscan -> civilian.take_damage) can kill
##       them; on death the manager grants what they carried
##       (coins + item pickups spawned at the body). No children
##       exist in the game (user order 2026-12-02) — civilians
##       are adult men and women only, elders included.
##   (b) HELP / PROTECT — E (the existing "interact" action,
##       same key / USE touch button as pickups and vehicles;
##       touch_controls.gd is NOT edited) near a civilian starts
##       Talk/Help: the civilian follows the player home. Reach
##       home with the player nearby and the escort completes:
##       a reward (hidden money / a weapon / a treasure map) plus
##       a 50% chance the civilian becomes a follower (max 2)
##       who fights bots beside the player.
##
## MINIMAP CONTRACT (minimap.gd is NOT edited — integration reads
## this): get_minimap_markers() returns an Array of dicts:
##   civilian: {"type":"civilian","pos":Vector3,"kind":String,
##              "is_follower":bool,"state":String,
##              "alive":bool,"id":int}
##   escort destination: {"type":"escort_home","pos":Vector3,
##              "label":String}
##   treasure: {"type":"treasure","kind":"weapon"/"car"/"tank",
##              "pos":Vector3,"label":String,"drivable":bool,
##              "found":bool}  (from treasure_map.gd)
## Suggested minimap drawing: civilian = cyan dot,
## follower = green dot, escort home = green diamond,
## treasure weapon = gold star, car = white car dot, tank point =
## grey square labelled "heavy vehicle".
##
## HUD: this manager owns its own FollowerHud (follower_hud.gd)
## and its own prompt / objective / popup labels, so no edit to
## world.gd or minimap.gd is needed for the civilian UI to work.
## The only wiring the integration step still has to do is the
## CivilianManager node in scenes/world.tscn (already added by
## C1 — see report) and, optionally, the minimap hook above.
##
## MONEY: the game has no currency field on the player, so
## civilian money is tracked here as player_coins (shown in the
## follower HUD) and a money reward also grants XP through
## Progression.add_xp(). A weapon reward grants the weapon +
## reserve ammo through the player's owned_weapons /
## reserve_ammo fields.

const CivilianScene := preload("res://scenes/civilian.tscn")
const TreasureMapScript := preload("res://scripts/treasure_map.gd")
const FollowerHudScript := preload("res://scripts/follower_hud.gd")
const PickupScript := preload("res://scripts/pickup.gd")

const TARGET_CIVILIANS := 12
const MIN_CIVILIANS := 8
const MAX_CIVILIANS := 14
const MAX_FOLLOWERS := 2
const INTERACT_RANGE := 3.0
const ESCORT_HOME_RANGE := 3.0
const ESCORT_PLAYER_RANGE := 14.0
const FOLLOWER_CHANCE := 0.5

# Kind mix: man / woman / elder only — no children exist.
const KIND_MIX: Array[String] = [
	"man", "woman", "elder", "man",
	"woman", "elder", "man", "woman",
	"elder", "woman", "man", "elder",
]
const CARRIED_ITEMS: Array[String] = [
	"health", "armour", "grenade", "weapon_smg", "health", "armour",
]
const REWARD_WEAPONS: Array[String] = ["smg", "shotgun", "pistol"]

var civilians: Array = []
var followers: Array = []
var player_coins: int = 0
var last_reward: Dictionary = {}
var last_reward_text: String = ""
var treasure_map: Node = null
var follower_hud: CanvasLayer = null

var _rng := RandomNumberGenerator.new()
var _map_node: Node = null
var _prompt_label: Label = null
var _objective_label: Label = null
var _popup_label: Label = null
var _popup_timer: float = 0.0
var _escort_beacon: Node3D = null
var _escort_beacon_label: Label3D = null
var _active_escort: Node = null
var _hud_dirty: bool = true
var _spawned: bool = false


func _ready() -> void:
	_rng.seed = 20261202
	_build_ui()
	_build_escort_beacon()
	treasure_map = TreasureMapScript.new()
	treasure_map.name = "TreasureMap"
	add_child(treasure_map)
	follower_hud = FollowerHudScript.new()
	follower_hud.name = "FollowerHud"
	add_child(follower_hud)
	# Houses are built by map.gd in its _ready, which runs
	# before this node's _ready (Map is the earlier sibling in
	# world.tscn). Retry deferred once if the map is not ready.
	call_deferred("_spawn_when_ready")


func _map() -> Node:
	if _map_node != null and is_instance_valid(_map_node):
		return _map_node
	var scene: Node = get_tree().current_scene
	if scene != null:
		_map_node = scene.get_node_or_null("Map")
	if _map_node == null:
		_map_node = get_parent().get_node_or_null("Map") if get_parent() != null else null
	return _map_node


func _spawn_when_ready() -> void:
	if _spawned:
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return # Not inside the tree yet; the deferred call from _ready retries.
	var houses: Array = tree.get_nodes_in_group("house")
	if houses.is_empty():
		# Map not built yet (e.g. manager added before the map):
		# one retry a moment later, then give up with an error
		# instead of spawning civilians in empty space.
		var timer := get_tree().create_timer(0.5)
		timer.timeout.connect(_spawn_when_ready_retry)
		return
	_spawn_civilians(houses)


func _spawn_when_ready_retry() -> void:
	if _spawned:
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var houses: Array = tree.get_nodes_in_group("house")
	if houses.is_empty():
		push_error("CivilianManager: no houses found — no civilians spawned")
		return
	_spawn_civilians(houses)


## Spawn 8–14 civilians in/near houses, read from the live map.
## Kinds follow KIND_MIX (shuffled): man / woman / elder only.
## Houses are shared: some hold 2 civilians, some 1, some 0.
func _spawn_civilians(houses: Array) -> void:
	_spawned = true
	var kinds: Array[String] = KIND_MIX.duplicate()
	kinds.shuffle()
	var count: int = clampi(TARGET_CIVILIANS, MIN_CIVILIANS, MAX_CIVILIANS)
	count = mini(count, kinds.size())
	var house_list: Array = houses.duplicate()
	house_list.shuffle()
	for i in range(count):
		var house: Node = house_list[i % house_list.size()]
		if not (house is Node3D):
			continue
		var kind: String = kinds[i]
		var civ: Node = CivilianScene.instantiate()
		civ.name = "Civilian_%d" % i
		var home_pos: Vector3 = (house as Node3D).global_position
		# Stand just outside the front of the house (door side
		# is +Z in map.gd) or beside it — never inside a wall.
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var spawn_pos: Vector3 = home_pos + Vector3(side * randf_range(3.5, 5.5), 0, randf_range(4.0, 6.0))
		spawn_pos.y = 0.0
		var money: int = _rng.randi_range(50, 200)
		var items: Array[String] = [CARRIED_ITEMS[_rng.randi_range(0, CARRIED_ITEMS.size() - 1)]]
		var reward: Dictionary = _roll_help_reward()
		civ.setup(i, kind, house, money, items, reward)
		add_child(civ)
		civ.global_position = spawn_pos
		civ.home_position = home_pos
		civilians.append(civ)
		civ.died.connect(_on_civilian_died)
		civ.help_started.connect(_on_help_started)
		civ.escort_completed.connect(_on_escort_completed)
	_hud_dirty = true


func _roll_help_reward() -> Dictionary:
	var roll: float = randf()
	if roll < 0.4:
		return {"type": "money", "amount": _rng.randi_range(80, 250)}
	elif roll < 0.7:
		return {"type": "weapon", "weapon_id": REWARD_WEAPONS[_rng.randi_range(0, REWARD_WEAPONS.size() - 1)]}
	else:
		return {"type": "map"}


# ------------------------------------------------------------------
# UI (self-contained: prompt pill, escort objective, popups)
# ------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CivilianUI"
	layer.layer = 6
	add_child(layer)
	# Interaction prompt: centre pill (50%, 68%) per the HUD
	# reference — context-only, hidden unless a civilian is near.
	_prompt_label = _make_ui_label("", 18)
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.position = Vector2(-260, -230)
	_prompt_label.size = Vector2(520, 40)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.visible = false
	layer.add_child(_prompt_label)
	# Escort objective: top-centre, below the zone timer.
	_objective_label = _make_ui_label("", 18)
	_objective_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_objective_label.position = Vector2(-300, 48)
	_objective_label.size = Vector2(600, 30)
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.visible = false
	layer.add_child(_objective_label)
	# Reward / event popup: centre, above the prompt.
	_popup_label = _make_ui_label("", 22)
	_popup_label.set_anchors_preset(Control.PRESET_CENTER)
	_popup_label.position = Vector2(-320, -60)
	_popup_label.size = Vector2(640, 40)
	_popup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_label.visible = false
	layer.add_child(_popup_label)


func _make_ui_label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label


func _build_escort_beacon() -> void:
	# 3D marker at the escort destination (the civilian's home):
	# a tall gold beacon + a floating "SAFE HOME" tag.
	_escort_beacon = Node3D.new()
	_escort_beacon.name = "EscortBeacon"
	_escort_beacon.visible = false
	add_child(_escort_beacon)
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.6
	cyl.bottom_radius = 0.6
	cyl.height = 8.0
	beam.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.2, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.material_override = mat
	beam.position = Vector3(0, 4, 0)
	_escort_beacon.add_child(beam)
	_escort_beacon_label = Label3D.new()
	_escort_beacon_label.text = "SAFE HOME"
	_escort_beacon_label.font_size = 96
	_escort_beacon_label.pixel_size = 0.01
	_escort_beacon_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_escort_beacon_label.modulate = Color(1.0, 0.85, 0.2)
	_escort_beacon_label.position = Vector3(0, 5.0, 0)
	_escort_beacon.add_child(_escort_beacon_label)


func show_popup(text: String, seconds: float = 3.0) -> void:
	if _popup_label == null:
		return
	_popup_label.text = text
	_popup_label.visible = true
	_popup_timer = seconds


func _world() -> Node:
	return get_tree().current_scene


## Autoload access without a compile-time dependency (same
## reason as civilian.gd _net_active): Sfx / Progression /
## Network are looked up at runtime, nil-safe when absent.
func _sfx_play_2d(event: String) -> void:
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return
	var sfx: Node = tree.root.get_node_or_null("Sfx")
	if sfx != null:
		sfx.play_2d(event)


func _progression_call(method: String, arg: int = 0) -> void:
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return
	var prog: Node = tree.root.get_node_or_null("Progression")
	if prog != null and prog.has_method(method):
		if method == "add_xp":
			prog.call(method, arg)
		else:
			prog.call(method)


func _net_active() -> bool:
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return false
	var net: Node = tree.root.get_node_or_null("Network")
	return net != null and bool(net.call("is_multiplayer_active"))


func _local_player() -> Node:
	var world: Node = _world()
	if world != null and world.get("local_player") != null:
		var lp: Node = world.get("local_player")
		if lp != null and is_instance_valid(lp):
			return lp
	for node in get_tree().get_nodes_in_group("player"):
		if node.has_method("is_local_player") and node.is_local_player():
			return node
	return null


func _nearest_civilian(player: Node, max_dist: float) -> Node:
	var best: Node = null
	var best_dist: float = max_dist
	for civ in civilians:
		if civ == null or not is_instance_valid(civ):
			continue
		if not bool(civ.get("alive")):
			continue
		if str(civ.call("state_name")) == "escorted-safe":
			continue
		if player is Node3D and civ is Node3D:
			var d: float = (player as Node3D).global_position.distance_to((civ as Node3D).global_position)
			if d < best_dist:
				best_dist = d
				best = civ
	return best


func _process(delta: float) -> void:
	if _popup_timer > 0.0:
		_popup_timer -= delta
		if _popup_timer <= 0.0 and _popup_label != null:
			_popup_label.visible = false
	var player: Node = _local_player()
	if player == null:
		_set_prompt("")
		_set_objective("")
		return
	# E / USE: Talk / Help the nearest civilian. (player.gd
	# also reads this action for pickups/vehicles — a civilian
	# within range takes the Help, which is the documented
	# interaction; harm is never on this key.)
	if Input.is_action_just_pressed("interact"):
		var near: Node = _nearest_civilian(player, INTERACT_RANGE)
		if near != null:
			start_help(near, player)
	# Prompt + objective for the nearest civilian / active escort.
	var nearest: Node = _nearest_civilian(player, INTERACT_RANGE)
	if nearest != null and nearest.has_method("get_interact_prompt"):
		_set_prompt(String(nearest.get_interact_prompt()))
	else:
		_set_prompt("")
	_update_escort_objective(player)
	_check_escorts(player)
	_update_follower_hud()
	# Treasure markers found: walking up to one marks it found.
	if treasure_map != null and bool(treasure_map.get("revealed")) and player is Node3D:
		var found: Dictionary = treasure_map.mark_found_near((player as Node3D).global_position, 5.0)
		if not found.is_empty():
			show_popup("Treasure found: %s" % String(found.get("label", "cache")))
			_sfx_play_2d("pickup")


func _set_prompt(text: String) -> void:
	if _prompt_label == null:
		return
	_prompt_label.text = text
	_prompt_label.visible = text != ""


func _set_objective(text: String) -> void:
	if _objective_label == null:
		return
	_objective_label.text = text
	_objective_label.visible = text != ""


# ------------------------------------------------------------------
# HELP / ESCORT
# ------------------------------------------------------------------

## Start Talk/Help for a civilian. Returns false when the
## civilian cannot be helped (dead / already safe).
func start_help(civ: Node, helper: Node) -> bool:
	if civ == null or not is_instance_valid(civ):
		return false
	if not civ.has_method("start_help"):
		return false
	var ok: bool = civ.start_help(helper)
	if ok:
		_active_escort = civ
		if _escort_beacon != null:
			_escort_beacon.visible = true
			_escort_beacon.global_position = Vector3(civ.get("home_position").x, 0, civ.get("home_position").z)
		show_popup("Escort %s home — follow the gold beacon" % String(civ.get("display_name")))
	return ok


func _on_help_started(civ: Node, _helper: Node) -> void:
	_active_escort = civ
	_hud_dirty = true


func _update_escort_objective(player: Node) -> void:
	if _active_escort == null or not is_instance_valid(_active_escort):
		_set_objective("")
		if _escort_beacon != null:
			_escort_beacon.visible = false
		return
	var civ: Node = _active_escort
	if str(civ.call("state_name")) != "following":
		_set_objective("")
		if _escort_beacon != null:
			_escort_beacon.visible = false
		_active_escort = null
		return
	var dist: float = 0.0
	if player is Node3D and civ is Node3D:
		dist = (civ as Node3D).global_position.distance_to((player as Node3D).global_position)
	var threat: String = ""
	for bot in get_tree().get_nodes_in_group("bot"):
		if bot is Node3D and bool(bot.get("alive")) and (bot as Node3D).global_position.distance_to((civ as Node3D).global_position) < 12.0:
			threat = " — Bot nearby! Protect them!"
			break
	_set_objective("Escort %s home (%.0fm away)%s" % [
		String(civ.get("display_name")),
		(civ as Node3D).global_position.distance_to(Vector3(civ.get("home_position").x, 0, civ.get("home_position").z)),
		threat,
	])
	# Keep the beacon on the escort's home.
	if _escort_beacon != null:
		_escort_beacon.visible = true
		_escort_beacon.global_position = Vector3(civ.get("home_position").x, 0, civ.get("home_position").z)


func _check_escorts(player: Node) -> void:
	if player == null:
		return
	for civ in civilians.duplicate():
		if civ == null or not is_instance_valid(civ):
			continue
		if not civ.has_method("escort_arrived"):
			continue
		if civ.escort_arrived(player):
			_complete_escort(civ, player)


func _complete_escort(civ: Node, helper: Node) -> void:
	var reward: Dictionary = civ.complete_escort(helper)
	if reward.is_empty():
		return
	if _active_escort == civ:
		_active_escort = null
	if _escort_beacon != null:
		_escort_beacon.visible = false
	last_reward = reward
	_grant_help_reward(civ, helper, reward)
	_on_escort_completed(civ, helper)


func _on_escort_completed(civ: Node, _helper: Node) -> void:
	_hud_dirty = true


## Apply one help reward. Money: coins + XP (no currency field
## exists on the player). Weapon: grant + 30 reserve ammo.
## Map: reveal the treasure map markers.
func _grant_help_reward(civ: Node, helper: Node, reward: Dictionary) -> void:
	var rtype: String = String(reward.get("type", "money"))
	last_reward_text = ""
	match rtype:
		"money":
			var amount: int = int(reward.get("amount", 100))
			player_coins += amount
			_progression_call("add_xp", amount / 2)
			last_reward_text = "%s thanked you: +%d coins (+%d XP)" % [String(civ.get("display_name")), amount, amount / 2]
		"weapon":
			var weapon_id: String = String(reward.get("weapon_id", "smg"))
			if helper != null and helper.get("owned_weapons") != null:
				var owned: Array = helper.get("owned_weapons")
				if not owned.has(weapon_id):
					owned.append(weapon_id)
				var reserve: Dictionary = helper.get("reserve_ammo")
				reserve[weapon_id] = int(reserve.get(weapon_id, 0)) + 30
			last_reward_text = "%s thanked you: a %s (+30 ammo)" % [String(civ.get("display_name")), weapon_id]
		"map":
			if treasure_map != null and treasure_map.has_method("reveal_for"):
				treasure_map.reveal_for(civ, _map())
			last_reward_text = "%s thanked you: a treasure map! Check the minimap — weapon, car and heavy-vehicle points marked." % String(civ.get("display_name"))
		_:
			last_reward_text = "%s thanked you!" % String(civ.get("display_name"))
	show_popup(last_reward_text, 4.0)
	_sfx_play_2d("pickup")
	var world: Node = _world()
	if world != null and world.has_method("add_kill_feed"):
		world.add_kill_feed(last_reward_text)
	# Follower: a helped civilian may join the player and fight
	# alongside them (cap MAX_FOLLOWERS).
	_maybe_add_follower(civ, helper)
	_hud_dirty = true


func _maybe_add_follower(civ: Node, helper: Node) -> void:
	if followers.size() >= MAX_FOLLOWERS:
		return
	if randf() > FOLLOWER_CHANCE:
		return
	# Re-join as a follower: follow the player again, this time
	# as a companion rather than an escortee.
	followers.append(civ)
	civ.set("is_follower", true)
	civ.set("state", 4) # State.FOLLOWING
	civ.set("follow_target", helper)
	civ.set("escort_destination", Vector3.ZERO)
	_active_escort = null
	show_popup("%s is now following you and will fight beside you!" % String(civ.get("display_name")), 4.0)
	_hud_dirty = true


func remove_follower(civ: Node) -> void:
	followers.erase(civ)
	if civ != null and is_instance_valid(civ):
		civ.set("is_follower", false)
		if civ.has_method("stop_following"):
			civ.stop_following()
	_hud_dirty = true


# ------------------------------------------------------------------
# HARM / ROB (adults only — no children exist in the game)
# ------------------------------------------------------------------

func _on_civilian_died(civ: Node, attacker_id: int) -> void:
	_hud_dirty = true
	followers.erase(civ)
	if _active_escort == civ:
		_active_escort = null
	var loot: Dictionary = civ.get("dropped_loot")
	if loot.is_empty():
		return
	# Only the local player's kill pays out to the local player.
	var local_id: int = multiplayer.get_unique_id()
	var is_local_kill: bool = attacker_id == local_id or not _net_active()
	if not is_local_kill:
		return
	var money: int = int(loot.get("money", 0))
	player_coins += money
	# Items become real pickups at the body so the player (or
	# anyone) collects them with E, like normal loot.
	for item in loot.get("items", []):
		_spawn_loot_pickup(String(item), (civ as Node3D).global_position)
	var text: String = "You took %d coins from %s" % [money, String(civ.get("display_name"))]
	if not loot.get("items", []).is_empty():
		text += " (+%s left on the ground)" % ", ".join(loot.get("items", []))
	show_popup(text, 3.0)
	_sfx_play_2d("pickup")
	var world: Node = _world()
	if world != null and world.has_method("add_kill_feed"):
		world.add_kill_feed(text)
	_progression_call("add_loot")


func _spawn_loot_pickup(p_type: String, at_pos: Vector3) -> void:
	var pickup: Node3D = PickupScript.new()
	var parent: Node = _world()
	if parent == null:
		parent = self
	parent.add_child(pickup)
	pickup.global_position = at_pos + Vector3(randf_range(-0.8, 0.8), 0.6, randf_range(-0.8, 0.8))
	var amount: int = 30
	if p_type == "health" or p_type == "armour":
		amount = 50
	elif p_type == "grenade":
		amount = 1
	pickup.setup(p_type, amount)


# ------------------------------------------------------------------
# FOLLOWER HUD + MINIMAP DATA (read-only for other systems)
# ------------------------------------------------------------------

func _update_follower_hud() -> void:
	if follower_hud == null or not _hud_dirty:
		return
	_hud_dirty = false
	# Prune freed / dead followers.
	for f in followers.duplicate():
		if f == null or not is_instance_valid(f) or not bool(f.get("alive")):
			followers.erase(f)
	if follower_hud.has_method("update_followers"):
		follower_hud.update_followers(followers, player_coins)


func get_followers() -> Array:
	return followers.duplicate()


func get_civilians() -> Array:
	return civilians.duplicate()


func get_player_coins() -> int:
	return player_coins


## Minimap contract — see the header. minimap.gd is NOT edited;
## the integration step reads this (or draws the markers from
## the civilian nodes' get_minimap_marker_data() directly).
func get_minimap_markers() -> Array:
	var out: Array = []
	for civ in civilians:
		if civ == null or not is_instance_valid(civ):
			continue
		if not bool(civ.get("alive")):
			continue
		var data: Dictionary = civ.get_minimap_marker_data()
		data["type"] = "civilian"
		out.append(data)
	if _active_escort != null and is_instance_valid(_active_escort):
		out.append({
			"type": "escort_home",
			"pos": Vector3(_active_escort.get("home_position").x, 0, _active_escort.get("home_position").z),
			"label": "Escort home",
		})
	if treasure_map != null and bool(treasure_map.get("revealed")):
		for m in treasure_map.get_markers():
			var tm: Dictionary = (m as Dictionary).duplicate()
			tm["type"] = "treasure"
			out.append(tm)
	return out
