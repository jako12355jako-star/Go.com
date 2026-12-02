extends CharacterBody3D
## AI bot. Wanders to random points, seeks the nearest visible
## player within range, shoots with inaccuracy, takes damage
## and dies. No navigation mesh — direct steering on the flat
## play area, with real-cover search, obstacle sidestepping and
## river/swamp avoidance (see below).
##
## COVER (real, not an offset): on first use each match the bots
## build a shared cache of the world's real cover objects by
## scanning the Map node for their colliders — house footprints
## (group "house"), large boulders / large bushes (sphere
## colliders with an effective radius >= ~0.8 m; dunes and
## mountains are excluded by size) and crates / barrels
## (breakable.gd bodies). A bot in a fight picks the cached
## cover object that lies between it and the threat, moves to
## the object's far side, and peeks out sideways to shoot.
## Destroyed crates/barrels drop out of the cache because the
## cached node is no longer valid.
##
## MOVEMENT: a short ray probe ahead plus a stuck detector
## (no progress toward the target for 0.5 s while trying to
## move) trigger a sidestep waypoint around the obstacle instead
## of pushing into a house wall or rock. Destinations are
## clamped inside the playable bounds, nudged out of house
## footprints, and kept out of the river / swamp unless the bot
## is chasing a target that is in the water.
##
## LEARNING: adaptive profile from NpcLearning (local only,
## user://npc_profiles.cfg — rush/camp, hide spots, snipe vs
## close kills, deaths/wins, behaviour weights, per-bot
## personality). See scripts/npc_learning.gd.
##
## CALLOUTS: scripted synthetic callouts only — "Enemy
## spotted!", "Reloading!", "Cover me!", "Need help!".
## NEVER any live-microphone recording or learning from live
## mic audio.
##
## BEHAVIOUR TREE (INT4, Beehave 2.9.3, MIT): the high-level
## mode decision — retreat / combat / patrol — is a real
## Beehave tree built in _build_beehave_tree() (Selector over
## [Hurt -> Retreat], [HasTarget -> Combat], Patrol; leaves in
## scripts/bt_bot_*.gd). The tree DECIDES the mode each physics
## frame (bot.gd ticks it manually in _physics_process via
## _bt_decide); the execution (cover search, peek, flank,
## shooting, stuck detours) stays in this file. If the addon
## is ever removed, _bt_tree stays null and _bt_decide() makes
## the identical decision with plain code — the bot never
## breaks. The Beehave plugin is enabled in project.godot
## (autoloads BeehaveGlobalDebugger/Metrics) so trees register
## with the visual debugger; runtime behaviour is the same
## with or without the editor attached.

const PLAY_RADIUS := 175.0
const COVER_SEARCH_RANGE := 45.0
const COVER_REPICK_TIME := 6.0
const STUCK_CHECK_TIME := 0.5
const STUCK_MIN_PROGRESS := 0.5
const DETOUR_TIME := 3.0

# River (x in [162, 188]) and swamp (x in [-175, -125],
# z in [100, 140]) — same rectangles as player.gd.
const RIVER_MIN_X := 162.0
const RIVER_MAX_X := 188.0
const SWAMP_MIN_X := -175.0
const SWAMP_MAX_X := -125.0
const SWAMP_MIN_Z := 100.0
const SWAMP_MAX_Z := 140.0

# Shared cover cache: one scan per match, reused by all bots.
# Entry: {"pos": Vector3, "radius": float, "quality": float,
# "kind": String, "node": Node} — "node" is null for houses
# (the whole footprint is the cover, not one body).
static var _cover_cache: Array = []
static var _cover_cache_built: bool = false

var bot_name: String = "Bot"
var team_id: int = 0
var health: float = 100.0
var alive: bool = true

var _speed: float = 4.5
var _gravity: float = 14.0
var _target_point: Vector3 = Vector3.ZERO
var _retarget_timer: float = 0.0
var _shoot_timer: float = 0.0
var _target: Node = null
var _profile: Dictionary = {}
var _flank_offset: Vector3 = Vector3.ZERO
var _flank_timer: float = 0.0
var _retreating: bool = false
var _callout_timer: float = 0.0
var _spotted_target: bool = false
var _shots_fired: int = 0
var _body_mesh: MeshInstance3D = null
var _name_tag: Label3D = null

# Real-cover state.
var _cover_point: Vector3 = Vector3.ZERO
var _cover_timer: float = 0.0
var _peek_side: float = 1.0
var _peek_timer: float = 0.0

# Obstacle / stuck state.
var _detour_point: Vector3 = Vector3.ZERO
var _detour_timer: float = 0.0
var _detour_cooldown: float = 0.0
var _probe_timer: float = 0.0
var _last_check_pos: Vector3 = Vector3.ZERO
var _stuck_timer: float = 0.0

# Beehave tree (INT4): null when the addon is absent — the bot
# then decides with plain code in _bt_decide(). When present,
# the tree is ticked manually every physics frame (MANUAL
# process thread, so no double-tick from the tree itself).
var _bt_tree: Node = null


func _ready() -> void:
	# Adaptive profile: learned weights + per-bot personality.
	if NpcLearning != null:
		var idx: int = 0
		if name.begins_with("Bot_") and name.trim_prefix("Bot_").is_valid_int():
			idx = int(name.trim_prefix("Bot_"))
		_profile = NpcLearning.weights_for_bot(idx)
		# First move: check a hiding spot the player used before.
		var spot: Vector3 = _profile.get("check_spot", Vector3.ZERO)
		if spot != Vector3.ZERO:
			_target_point = spot
	add_to_group("bot")
	add_to_group("player") # Bots count as players for alive-count / zone.
	collision_layer = 4
	collision_mask = 1 | 8
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	col.shape = shape
	add_child(col)
	# INT1 (2026-12-02): real Rocketbox soldier first (variant cycles
	# Falcon/Viper/Titan by bot index, for visual variety); the capsule
	# body + sphere head + box gun below are the fallback when the .glb
	# is missing or broken. _body_mesh stays null on the GLB path, so
	# the damage red-flash is skipped by its existing null guard.
	var bot_idx: int = 0
	if name.begins_with("Bot_") and name.trim_prefix("Bot_").is_valid_int():
		bot_idx = int(name.trim_prefix("Bot_"))
	var bot_variant: String = ["falcon", "viper", "titan"][bot_idx % 3]
	var glb: Node3D = ModelLoader.load_character(bot_variant)
	if glb != null:
		add_child(glb)
		var mount: Node3D = ModelLoader.get_gun_mount(glb)
		var rifle: Node3D = ModelLoader.load_weapon("rifle")
		if mount != null and rifle != null:
			rifle.name = "Gun"
			mount.add_child(rifle)
	else:
		_body_mesh = MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.38
		cap.height = 1.5
		_body_mesh.mesh = cap
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.6, 0.25, 0.2)
		_body_mesh.material_override = mat
		_body_mesh.position = Vector3(0, 0.95, 0)
		add_child(_body_mesh)
		var head := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.26
		sphere.height = 0.52
		head.mesh = sphere
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color(0.8, 0.6, 0.4)
		head.material_override = skin
		head.position = Vector3(0, 1.85, 0)
		add_child(head)
		var gun := MeshInstance3D.new()
		var gun_box := BoxMesh.new()
		gun_box.size = Vector3(0.09, 0.12, 0.7)
		gun.mesh = gun_box
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color(0.1, 0.1, 0.1)
		gun.material_override = dark
		gun.position = Vector3(0.35, 1.25, 0.35)
		add_child(gun)
	_name_tag = Label3D.new()
	_name_tag.text = bot_name
	_name_tag.font_size = 64
	_name_tag.pixel_size = 0.008
	_name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_tag.position = Vector3(0, 2.35, 0)
	_name_tag.modulate = Color(1.0, 0.6, 0.5)
	add_child(_name_tag)
	_last_check_pos = global_position
	_ensure_cover_cache() # So _pick_random_point can avoid houses.
	_pick_random_point()
	_build_beehave_tree() # Behaviour-tree mode decider (or null).


func set_bot_name(p_name: String) -> void:
	bot_name = p_name
	if _name_tag != null:
		_name_tag.text = bot_name


func _pick_random_point() -> void:
	_target_point = _sanitize_target(
		Vector3(randf_range(-170.0, 170.0), 0.0, randf_range(-170.0, 170.0)), false)
	_retarget_timer = randf_range(4.0, 8.0)


# ------------------------------------------------------------------
# Beehave behaviour tree (INT4) — mode decider
# ------------------------------------------------------------------

## Build the mode-decision tree (Selector over [Hurt ->
## Retreat], [HasTarget -> Combat], Patrol). All scripts are
## loaded dynamically and every load is guarded: if the addon
## (or a leaf) is missing, _bt_tree stays null and _bt_decide()
## falls back to the identical plain-code decision — the bot
## never breaks. The tree is ticked MANUALLY from
## _physics_process (process_thread MANUAL), so it never
## double-ticks; the visual debugger still works when the
## Beehave plugin is enabled (see project.godot).
func _build_beehave_tree() -> void:
	var paths: Dictionary = {
		"tree": "res://addons/beehave/nodes/beehave_tree.gd",
		"selector": "res://addons/beehave/nodes/composites/selector.gd",
		"sequence": "res://addons/beehave/nodes/composites/sequence.gd",
		"hurt": "res://scripts/bt_bot_hurt.gd",
		"retreat": "res://scripts/bt_bot_retreat.gd",
		"has_target": "res://scripts/bt_bot_has_target.gd",
		"combat": "res://scripts/bt_bot_combat.gd",
		"patrol": "res://scripts/bt_bot_patrol.gd",
	}
	var scripts: Dictionary = {}
	for key in paths:
		var path: String = String(paths[key])
		if not FileAccess.file_exists(path):
			return # Beehave (or a leaf) absent: legacy decisions.
		var scr: GDScript = load(path)
		if scr == null:
			return
		scripts[key] = scr
	_bt_tree = (scripts["tree"] as GDScript).new()
	_bt_tree.name = "BeehaveTree"
	_bt_tree.actor = self
	_bt_tree.process_thread = 2 # MANUAL — bot.gd ticks it.
	var root_sel: Node = (scripts["selector"] as GDScript).new()
	_bt_tree.add_child(root_sel)
	var seq_retreat: Node = (scripts["sequence"] as GDScript).new()
	root_sel.add_child(seq_retreat)
	seq_retreat.add_child((scripts["hurt"] as GDScript).new())
	seq_retreat.add_child((scripts["retreat"] as GDScript).new())
	var seq_combat: Node = (scripts["sequence"] as GDScript).new()
	root_sel.add_child(seq_combat)
	seq_combat.add_child((scripts["has_target"] as GDScript).new())
	seq_combat.add_child((scripts["combat"] as GDScript).new())
	root_sel.add_child((scripts["patrol"] as GDScript).new())
	add_child(_bt_tree)


## Should this bot be retreating? The predicate the Hurt leaf
## asks. Entry: HP below the learned threshold while a target
## exists; stay: already retreating (hysteresis — bot.gd only
## clears _retreating above 60 HP). No target, no retreat.
func bt_should_retreat() -> bool:
	if _target == null:
		return false
	if _retreating:
		return true
	return health < float(_profile.get("retreat_health", 25.0))


func bt_has_target() -> bool:
	return _target != null


## Tick the tree (when present) and return the decided mode:
## "retreat" / "combat" / "patrol". Without the tree, the
## identical decision in plain code. Invariant enforced here:
## retreat/combat are only returned with a live target, so the
## target block in _physics_process can dereference _target.
func _bt_decide() -> String:
	if _bt_tree == null:
		if bt_should_retreat():
			return "retreat"
		if _target != null:
			return "combat"
		return "patrol"
	_bt_tree.tick()
	var mode: String = String(_bt_tree.blackboard.get_value("bt_mode", "patrol"))
	if (mode == "retreat" or mode == "combat") and _target == null:
		return "patrol"
	if mode != "retreat" and mode != "combat" and mode != "patrol":
		return "patrol"
	return mode


# ------------------------------------------------------------------
# Real-cover search
# ------------------------------------------------------------------

func _map_node() -> Node:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return null
	return scene.get_node_or_null("Map")


func _ensure_cover_cache() -> void:
	if _cover_cache_built:
		return
	_cover_cache_built = true
	_cover_cache.clear()
	var map_node: Node = _map_node()
	if map_node == null:
		return
	# Houses: one entry per house footprint. The bot uses the
	# far side of the whole house, not a single wall segment,
	# so it never tries to stand inside a wall.
	for house in get_tree().get_nodes_in_group("house"):
		if house is Node3D:
			_cover_cache.append({
				"pos": (house as Node3D).global_position,
				"radius": 5.0, "quality": 1.0, "kind": "house",
				"node": house,
			})
	# Everything else: walk the Map tree and read colliders.
	var stack: Array[Node] = [map_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node == map_node:
			continue
		if node is StaticBody3D:
			_register_cover_body(node as StaticBody3D, node.get_parent())


func _register_cover_body(body: StaticBody3D, parent: Node) -> void:
	if body.name == "Ground":
		return
	var shape_node: CollisionShape3D = null
	for child in body.get_children():
		if child is CollisionShape3D:
			shape_node = child
			break
	if shape_node == null or shape_node.shape == null:
		return
	var shape: Shape3D = shape_node.shape
	if shape is SphereShape3D:
		# Boulders, large bushes, dunes, mountains, satellite
		# peaks all use sphere colliders. Effective horizontal
		# radius separates real cover from terrain: dunes and
		# mountains are > 6 m, small rocks have no collider at
		# all, large boulders (>= 1.0 m) and large bushes land
		# in ~0.8–6 m.
		var eff: float = (shape as SphereShape3D).radius * maxf(body.scale.x, body.scale.z)
		if eff < 0.8 or eff > 6.0:
			return
		# Bushes are squashed (y scale 0.5–0.7) and only
		# crouch-high; boulders are taller. Height is a rough
		# quality signal, not a filter.
		var height: float = (shape as SphereShape3D).radius * 2.0 * body.scale.y
		var quality: float = 0.85 if height >= 1.4 else 0.45
		_cover_cache.append({
			"pos": body.global_position, "radius": eff,
			"quality": quality, "kind": "rock" if height >= 1.4 else "bush",
			"node": body,
		})
	elif shape is BoxShape3D or shape is CylinderShape3D:
		# Crates (1.2 m box) and barrels (0.9 m cylinder) are
		# direct children of the Map; house wall segments are
		# children of a House node and are covered by the house
		# entry above, and the ground box is far larger.
		if parent != _map_node():
			return
		var size: Vector3 = Vector3(0.9, 1.1, 0.9)
		if shape is BoxShape3D:
			size = (shape as BoxShape3D).size
		if size.x > 2.0 or size.z > 2.0:
			return
		_cover_cache.append({
			"pos": body.global_position, "radius": maxf(size.x, size.z) * 0.5 + 0.3,
			"quality": 0.35, "kind": "crate", "node": body,
		})


func _cover_entry_valid(entry: Dictionary) -> bool:
	var node: Node = entry.get("node") as Node
	if node == null:
		return false
	if not is_instance_valid(node):
		return false
	# A broken crate/barrel is queue_free()d by breakable.gd, so
	# it leaves the tree (then is freed) and must never be
	# picked as cover again.
	if entry.get("kind", "") == "crate" and not node.is_inside_tree():
		return false
	return true


func _ray_blocked(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, [self])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var hit_pos: Vector3 = hit.get("position", to)
	return hit_pos.distance_to(from) < from.distance_to(to) - 0.3


## Best real cover between this bot and the threat, or
## Vector3.ZERO when nothing suitable is in range. The
## returned point is on the cover's far side from the threat.
func _find_cover(threat_pos: Vector3) -> Vector3:
	_ensure_cover_cache()
	var to_threat: Vector3 = threat_pos - global_position
	to_threat.y = 0.0
	var threat_dist: float = to_threat.length()
	if threat_dist < 3.0:
		return Vector3.ZERO
	var dir: Vector3 = to_threat / threat_dist
	var best_score: float = INF
	var best_entry: Dictionary = {}
	for entry in _cover_cache:
		if not _cover_entry_valid(entry):
			continue
		var cover_pos: Vector3 = entry["pos"]
		cover_pos.y = 0.0
		var radius: float = float(entry["radius"])
		# Skip houses the bot is already inside / hugging: the
		# far-side point would mean pushing through a wall.
		if entry.get("kind", "") == "house" and global_position.distance_to(cover_pos) < radius + 1.5:
			continue
		var rel: Vector3 = cover_pos - global_position
		rel.y = 0.0
		var along: float = rel.dot(dir)
		if along < 2.0 or along > threat_dist - 1.0:
			continue # Not between bot and threat.
		var lateral: Vector3 = rel - dir * along
		if lateral.length() > radius + 2.5:
			continue # Too far off the line of fire.
		if along > COVER_SEARCH_RANGE:
			continue
		# Nearer, better aligned, bigger / taller cover wins.
		var score: float = along * 0.6 + lateral.length() * 1.5 - float(entry["quality"]) * 6.0 - radius * 0.5
		if score < best_score:
			best_score = score
			best_entry = entry
	if best_entry.is_empty():
		return Vector3.ZERO
	var cover_pos2: Vector3 = best_entry["pos"]
	cover_pos2.y = 0.0
	var away: Vector3 = (cover_pos2 - threat_pos)
	away.y = 0.0
	away = away.normalized()
	var point: Vector3 = cover_pos2 + away * (float(best_entry["radius"]) + 1.2)
	point.y = 0.0
	# Sanity check: at crouch height the threat's line to this
	# point should be blocked by the cover (or the point must
	# sit almost dead-centre behind it). Rejects cover that
	# looks aligned on paper but does not actually block fire.
	var eye: Vector3 = threat_pos + Vector3(0, 1.0, 0)
	var rel2: Vector3 = cover_pos2 - global_position
	rel2.y = 0.0
	var lateral2: float = (rel2 - dir * rel2.dot(dir)).length()
	if not _ray_blocked(eye, point + Vector3(0, 1.0, 0)) and lateral2 > float(best_entry["radius"]) * 0.5:
		return Vector3.ZERO
	return _sanitize_target(point, false)


# ------------------------------------------------------------------
# Bounds / water / house avoidance
# ------------------------------------------------------------------

func _in_river_or_swamp(pos: Vector3) -> bool:
	if pos.x > RIVER_MIN_X and pos.x < RIVER_MAX_X and absf(pos.z) < 200.0:
		return true
	if pos.x > SWAMP_MIN_X and pos.x < SWAMP_MAX_X and pos.z > SWAMP_MIN_Z and pos.z < SWAMP_MAX_Z:
		return true
	return false


func _push_out_of_water(pos: Vector3) -> Vector3:
	var out: Vector3 = pos
	if out.x > RIVER_MIN_X and out.x < RIVER_MAX_X and absf(out.z) < 200.0:
		# River runs north–south: step out to the west bank
		# (the playable side), never east into the far bank.
		out.x = RIVER_MIN_X - 1.5
	if out.x > SWAMP_MIN_X and out.x < SWAMP_MAX_X and out.z > SWAMP_MIN_Z and out.z < SWAMP_MAX_Z:
		# Swamp: out through the nearest edge.
		var to_west: float = out.x - SWAMP_MIN_X
		var to_east: float = SWAMP_MAX_X - out.x
		var to_south: float = out.z - SWAMP_MIN_Z
		var to_north: float = SWAMP_MAX_Z - out.z
		var m: float = minf(minf(to_west, to_east), minf(to_south, to_north))
		if m == to_west:
			out.x = SWAMP_MIN_X - 1.5
		elif m == to_east:
			out.x = SWAMP_MAX_X + 1.5
		elif m == to_south:
			out.z = SWAMP_MIN_Z - 1.5
		else:
			out.z = SWAMP_MAX_Z + 1.5
	return out


## Clamp a destination inside the playable bounds, out of
## house footprints and (unless chasing) out of river/swamp.
## `chasing` is true only when the bot has a live target that
## is itself in the water — walking in after a target is
## allowed, wandering in is not.
func _sanitize_target(point: Vector3, chasing: bool) -> Vector3:
	_ensure_cover_cache() # House footprints are needed below.
	var out: Vector3 = point
	out.y = 0.0
	var flat := Vector2(out.x, out.z)
	if flat.length() > PLAY_RADIUS:
		flat = flat.normalized() * PLAY_RADIUS
		out.x = flat.x
		out.z = flat.y
	# Nudge out of house footprints (cached house entries).
	for entry in _cover_cache:
		if entry.get("kind", "") != "house":
			continue
		var hpos: Vector3 = entry["pos"]
		var d: float = Vector2(out.x - hpos.x, out.z - hpos.z).length()
		if d < float(entry["radius"]) + 0.8:
			var push: Vector2 = Vector2(out.x - hpos.x, out.z - hpos.z)
			if push.length() < 0.01:
				push = Vector2(1, 0)
			push = push.normalized() * (float(entry["radius"]) + 1.5)
			out.x = hpos.x + push.x
			out.z = hpos.z + push.y
	if not chasing and _in_river_or_swamp(out):
		out = _push_out_of_water(out)
	# Re-clamp after the nudges.
	flat = Vector2(out.x, out.z)
	if flat.length() > PLAY_RADIUS:
		flat = flat.normalized() * PLAY_RADIUS
		out.x = flat.x
		out.z = flat.y
	return out


# ------------------------------------------------------------------
# Obstacle handling: probe + stuck detector + sidestep detour
# ------------------------------------------------------------------

func _probe_blocked(dir: Vector3, distance: float) -> bool:
	var from: Vector3 = global_position + Vector3(0, 0.9, 0)
	var to: Vector3 = from + dir * distance
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, [self])
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _start_detour(desired_dir: Vector3) -> void:
	if _detour_cooldown > 0.0:
		return
	var perp := Vector3(-desired_dir.z, 0, desired_dir.x)
	# Try a random side first, then the other side: pick the
	# side whose waypoint is reachable (clear ray), in bounds
	# and out of the water.
	var sides: Array[float] = [1.0, -1.0]
	if randf() <= 0.5:
		sides = [-1.0, 1.0]
	for side in sides:
		var point: Vector3 = global_position + perp * 5.0 * side + desired_dir * 2.5
		point.y = 0.0
		if _in_river_or_swamp(point):
			continue
		if Vector2(point.x, point.z).length() > PLAY_RADIUS:
			continue
		if _ray_blocked(global_position + Vector3(0, 0.9, 0), point + Vector3(0, 0.9, 0)):
			continue
		_detour_point = _sanitize_target(point, false)
		_detour_timer = DETOUR_TIME
		_detour_cooldown = DETOUR_TIME + 1.0
		_stuck_timer = 0.0
		_last_check_pos = global_position
		return
	# Both sides blocked (e.g. wedged in a corner): back up
	# a step instead of pushing forward forever.
	_detour_point = _sanitize_target(global_position - desired_dir * 4.0, false)
	_detour_timer = 1.2
	_detour_cooldown = DETOUR_TIME + 1.0
	_stuck_timer = 0.0
	_last_check_pos = global_position


# ------------------------------------------------------------------
# Main loop
# ------------------------------------------------------------------

func _nearest_player() -> Node:
	var best: Node = null
	var best_dist: float = 55.0 # Seek / sight range.
	for node in get_tree().get_nodes_in_group("player"):
		if node == self:
			continue
		if node is Node3D and bool(node.get("alive")):
			var d: float = global_position.distance_to((node as Node3D).global_position)
			if d < best_dist:
				best_dist = d
				best = node
	return best


func _physics_process(delta: float) -> void:
	if not alive:
		return
	_retarget_timer -= delta
	_shoot_timer -= delta
	_callout_timer -= delta
	_flank_timer -= delta
	_cover_timer -= delta
	_peek_timer -= delta
	_detour_timer -= delta
	_detour_cooldown -= delta
	_probe_timer -= delta
	_target = _nearest_player()
	# Beehave mode decision (INT4): the tree decides retreat /
	# combat / patrol; the branches below execute the mode.
	# One decision per frame — the sub-branches never re-decide.
	var bt_mode: String = _bt_decide()
	# First sighting: scripted callout ("enemy spotted").
	if _target != null and not _spotted_target:
		_spotted_target = true
		if _callout_timer <= 0.0:
			_callout_timer = 8.0
			Sfx.play_3d("callout_spotted", global_position)
	elif _target == null:
		_spotted_target = false
	var move_target: Vector3 = _target_point
	var chasing_in_water: bool = false
	if bt_mode == "retreat" or bt_mode == "combat":
		var target_pos: Vector3 = (_target as Node3D).global_position
		chasing_in_water = _in_river_or_swamp(target_pos)
		# Retreat entry (INT4): the tree decided "retreat"
		# (hurt below the learned threshold, or already
		# retreating). Fall back to real cover between bot and
		# threat when there is one, otherwise run away — and
		# call out. The exit (HP > 60) is inside the block below.
		if bt_mode == "retreat" and not _retreating:
			_retreating = true
			if _callout_timer <= 0.0:
				_callout_timer = 8.0
				Sfx.play_3d("callout_retreat", global_position)
		if _retreating:
			var cover: Vector3 = _find_cover(target_pos)
			if cover != Vector3.ZERO:
				move_target = cover
			else:
				move_target = global_position + (global_position - target_pos).normalized() * 25.0
				move_target.y = 0.0
			if health < 15.0 and _callout_timer <= 0.0:
				_callout_timer = 8.0
				Sfx.play_3d("callout_help", global_position)
			if health > 60.0:
				_retreating = false
				_cover_point = Vector3.ZERO
		elif float(_profile.get("hold_angle", 0.3)) > 0.6 and _target_is_rushing(_target):
			# Player rushes -> hold this angle and wait for them.
			move_target = global_position
		elif float(_profile.get("use_cover", 0.3)) > 0.35:
			# Cover user: pick a real cover object between bot
			# and threat, move to its far side, then peek out
			# sideways (alternating sides) to shoot from it.
			# Re-pick every few seconds so the bot follows a
			# moving threat instead of camping one rock.
			if _cover_timer <= 0.0 or _cover_point == Vector3.ZERO:
				_cover_timer = COVER_REPICK_TIME
				_cover_point = _find_cover(target_pos)
			if _cover_point != Vector3.ZERO:
				if global_position.distance_to(_cover_point) > 2.0:
					move_target = _cover_point
				else:
					if _peek_timer <= 0.0:
						_peek_timer = 2.5
						_peek_side = -_peek_side
					var threat_dir: Vector3 = (target_pos - global_position)
					threat_dir.y = 0.0
					threat_dir = threat_dir.normalized()
					var side_dir := Vector3(-threat_dir.z, 0, threat_dir.x)
					move_target = _cover_point + side_dir * 1.8 * _peek_side
			else:
				move_target = _flank_target(target_pos)
		elif float(_profile.get("flank", 0.3)) > 0.45:
			move_target = _flank_target(target_pos)
		else:
			move_target = target_pos
	if _retarget_timer <= 0.0 and _target == null:
		_pick_random_point()
		_cover_point = Vector3.ZERO
	# Sanitize the destination (bounds / houses / water),
	# unless chasing a target that is in the water.
	move_target = _sanitize_target(move_target, chasing_in_water)
	# Obstacle handling: a detour waypoint overrides the
	# destination while it is active.
	var desired_dir: Vector3 = move_target - global_position
	desired_dir.y = 0.0
	if _detour_timer > 0.0 and _detour_point != Vector3.ZERO:
		desired_dir = _detour_point - global_position
		desired_dir.y = 0.0
		if desired_dir.length() < 1.0:
			_detour_timer = 0.0
		else:
			move_target = _detour_point
	elif desired_dir.length() > 3.0 and _probe_timer <= 0.0:
		# Probe ahead: a wall / rock directly in the path, or
		# water ahead while not chasing, means sidestep now
		# instead of walking into it and getting stuck.
		_probe_timer = 0.4
		var dir_n: Vector3 = desired_dir.normalized()
		var ahead: Vector3 = global_position + dir_n * 2.5
		if _probe_blocked(dir_n, 2.5) or (not chasing_in_water and _in_river_or_swamp(ahead)):
			_start_detour(dir_n)
			desired_dir = _detour_point - global_position
			desired_dir.y = 0.0
			move_target = _detour_point
	# Stuck detector: trying to move but making no progress.
	_stuck_timer += delta
	if _stuck_timer >= STUCK_CHECK_TIME:
		_stuck_timer = 0.0
		var moved: float = global_position.distance_to(_last_check_pos)
		_last_check_pos = global_position
		if desired_dir.length() > 3.0 and moved < STUCK_MIN_PROGRESS and _detour_timer <= 0.0:
			_start_detour(desired_dir.normalized())
			move_target = _detour_point
	var to_target: Vector3 = move_target - global_position
	to_target.y = 0.0
	if to_target.length() > 1.5:
		var dir: Vector3 = to_target.normalized()
		velocity.x = dir.x * _speed
		velocity.z = dir.z * _speed
		# Face the movement / target direction.
		rotation.y = atan2(-dir.x, -dir.z)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	# Face the target while in cover / holding, so the bot
	# shoots over the cover instead of at its own feet.
	if _target != null and to_target.length() <= 1.5:
		var face: Vector3 = (_target as Node3D).global_position - global_position
		face.y = 0.0
		if face.length() > 0.1:
			rotation.y = atan2(-face.x, -face.z)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = -0.5
	move_and_slide()
	# Shoot at the target with inaccuracy (bots are deliberately
	# worse shots than a player).
	if _target != null and _shoot_timer <= 0.0:
		# Aggressive bots shoot faster; cover-users pause longer.
		var base_interval: float = lerpf(1.4, 0.7, float(_profile.get("aggression", 0.5)))
		_shoot_timer = randf_range(base_interval * 0.8, base_interval * 1.3)
		_bot_shoot(_target)


## Fallback when no real cover is in range: the old
## perpendicular flank offset, refreshed every few seconds
## so the bot circles the player. Cover search runs first.
func _flank_target(target_pos: Vector3) -> Vector3:
	if _flank_timer <= 0.0:
		_flank_timer = 4.0
		var to_target: Vector3 = (target_pos - global_position)
		to_target.y = 0.0
		if to_target.length() < 0.1:
			to_target = Vector3(0, 0, 1)
		var side: Vector3 = Vector3(-to_target.normalized().z, 0, to_target.normalized().x)
		_flank_offset = side * randf_range(8.0, 18.0) * (1.0 if randf() > 0.5 else -1.0)
	return target_pos + _flank_offset


func _target_is_rushing(target: Node) -> bool:
	if target == null or not (target is Node):
		return false
	var v: Vector3 = target.get("velocity")
	return Vector2(v.x, v.z).length() > 7.0


func _bot_shoot(target: Node) -> void:
	if target == null or not is_instance_valid(target):
		return
	# Bots reload after 10 shots: pause and call it out.
	_shots_fired += 1
	if _shots_fired >= 10:
		_shots_fired = 0
		_shoot_timer = 1.6
		Sfx.play_3d("callout_reloading", global_position)
		return
	var from: Vector3 = global_position + Vector3(0, 1.5, 0)
	var to: Vector3 = (target as Node3D).global_position + Vector3(0, 1.3, 0)
	var dir: Vector3 = (to - from).normalized()
	# Inaccuracy: base ~45% of bot shots land, plus the learned
	# aim skill (up to +25%) — bots get better across matches.
	var hit_chance: float = 0.45 + float(_profile.get("aim_skill", 0.15)) * 0.4
	if randf() > hit_chance:
		dir += Vector3(randf_range(-0.12, 0.12), randf_range(-0.05, 0.08), randf_range(-0.12, 0.12))
		dir = dir.normalized()
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 60.0, 0xFFFFFFFF, [self])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if collider == target and collider.has_method("take_damage"):
		var hit_pos: Vector3 = hit.get("position", to)
		if Network != null and Network.is_multiplayer_active():
			collider.take_damage.rpc(12.0, multiplayer.get_unique_id(), hit_pos)
		else:
			collider.take_damage(12.0, multiplayer.get_unique_id(), hit_pos)


@rpc("any_peer", "call_local")
func take_damage(amount: float, attacker_id: int, hit_pos: Vector3 = Vector3.ZERO) -> void:
	if not alive:
		return
	health -= amount
	# BLOOD HOOK (F1, 2026-12-02): same guarded dynamic load
	# as player.gd, kind "bot" — spray + decals + body stain
	# (High only). Never a hard reference to the Blood class,
	# so the project still imports if blood.gd is ever removed.
	# Bots carry no extra victim flags; the blood hook takes
	# the victim node as-is (coordinator fix 2026-12-02).
	var _blood_dir: Vector3 = (global_position + Vector3(0, 1.3, 0) - hit_pos).normalized() if hit_pos != Vector3.ZERO else Vector3(0, 1, 0)
	_spawn_blood_hook(hit_pos if hit_pos != Vector3.ZERO else global_position + Vector3(0, 1.3, 0), amount, _blood_dir)
	# Red flash so hits read clearly.
	if _body_mesh != null:
		var mat := _body_mesh.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(1.0, 0.2, 0.2)
			var timer := get_tree().create_timer(0.12)
			timer.timeout.connect(func() -> void: mat.albedo_color = Color(0.6, 0.25, 0.2))
	if health <= 0.0:
		die(attacker_id)


func die(attacker_id: int) -> void:
	if not alive:
		return
	alive = false
	health = 0.0
	var world: Node = get_tree().current_scene
	if world != null and world.has_method("on_player_died"):
		world.on_player_died(self, attacker_id)
	queue_free()


## BLOOD HOOK (F1, 2026-12-02) — call site: take_damage()
## above. Same guarded dynamic-load pattern as player.gd
## (kind "bot" here): calls Blood.spawn_blood_on(self, ...)
## so the spray + decals spawn and a body stain attaches to
## the bot (High only). Silent no-op while blood.gd is absent.
func _spawn_blood_hook(at_pos: Vector3, amount: float, direction: Vector3) -> void:
	if not FileAccess.file_exists("res://scripts/blood.gd"):
		return
	var blood_script: GDScript = load("res://scripts/blood.gd")
	if blood_script == null:
		return
	var has_spawn: bool = false
	var is_static: bool = false
	for m in blood_script.get_script_method_list():
		if String(m.get("name", "")) == "spawn_blood_on":
			has_spawn = true
			# MethodInfo flags: bit 0 (METHOD_FLAG_STATIC).
			is_static = (int(m.get("flags", 0)) & 1) != 0
	if has_spawn and is_static:
		blood_script.spawn_blood_on(self, at_pos, direction, amount, "bot")
