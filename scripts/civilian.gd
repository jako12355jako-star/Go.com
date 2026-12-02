extends CharacterBody3D
class_name Civilian
## Civilian NPC — man / woman / elder (civilian clothes,
## never soldiers). Original assets only; no copied game content.
##
## NO-CHILDREN RULE (user order 2026-12-02, non-negotiable):
## children do not exist in this game at all — civilians are
## adult men and women only (elders count as adults). There is
## no child kind, no child model and no child guard anywhere in
## this file: the old child-protection boundary was replaced by
## the rule that children simply do not exist.
##   * The harm path (shooting / loot) only ever runs for
##     members of group "civilian_harmable" / can_be_harmed().
##   * The interact prompt NEVER offers a harm option for anyone
##     (see civilian_manager.gd — E is Talk/Help only).
##   * Civilians are NOT in group "player", so world.gd's grenade /
##     rocket splash (explode_grenade iterates group "player" only)
##     and the shrinking-zone damage can never hit any civilian.
##     Bots also only target group "player", so they never target
##     civilians directly.
##   * Civilians can be helped / protected / escorted, and
##     helping one earns a reward from their family.
##
## VISUALS: real Blender .glb civilian models are loaded when they
## exist at res://assets/models/civilian_<kind>.glb (built by the
## models specialist). Until they land, _build_placeholder_rig()
## builds a distinct articulated multi-part civilian rig from
## Godot primitives (different height / build / clothes / head
## cover per kind — NOT a bare capsule and NOT a cube soldier).
## That fallback is clearly marked PLACEHOLDER in code and in the
## C1 report; the integration step swaps in the real .glb files
## and nothing else changes (same node, same API).
##
## FOLLOWER COMBAT: a follower shoots with _follower_shoot(),
## which reuses bot.gd's exact shooting model (same 12.0 damage,
## same ~45% hit chance, same eye-height raycast, same
## take_damage / .rpc() call path — see bot.gd _bot_shoot).
## The whole bot AI is NOT duplicated and NOT driven as a hidden
## Bot node: bot.gd hard-targets the nearest node in group
## "player" (which includes the local player) and drives its own
## CharacterBody3D, so composing a Bot as a follower would make
## it attack its own player. A true composition needs a bot.gd
## ally flag — documented for the integration specialist in the
## C1 report instead of faking it here.

signal died(civ: Civilian, attacker_id: int)
signal loot_dropped(civ: Civilian, loot: Dictionary)
signal help_started(civ: Civilian, helper: Node)
signal escort_completed(civ: Civilian, helper: Node)

enum State { IDLE, AT_HOME, WANDERING, SCARED, FOLLOWING, ESCORTED_SAFE, DEAD }

const KIND_MAN := "man"
const KIND_WOMAN := "woman"
const KIND_ELDER := "elder"
const KINDS: Array[String] = [KIND_MAN, KIND_WOMAN, KIND_ELDER]

# Distinct civilian names (original, no game characters).
const NAMES: Dictionary = {
	KIND_MAN: ["Omar", "Khalid", "Rashid", "Salem", "Nasser"],
	KIND_WOMAN: ["Amina", "Layla", "Maryam", "Fatima", "Hessa"],
	KIND_ELDER: ["Abu Omar", "Hajj Salem", "Umm Khalid", "Abu Rashid"],
}

# Civilian .glb models (models specialist). Missing file -> the
# clearly-marked primitive placeholder rig below, never a crash.
const MODEL_PATHS: Dictionary = {
	KIND_MAN: "res://assets/models/civilian_man.glb",
	KIND_WOMAN: "res://assets/models/civilian_woman.glb",
	KIND_ELDER: "res://assets/models/civilian_elder.glb",
}

# Height / walk speed per kind (adults only).
const KIND_HEIGHT: Dictionary = {
	KIND_MAN: 1.8, KIND_WOMAN: 1.68, KIND_ELDER: 1.62,
}
const WALK_SPEED := 2.2
const FOLLOW_SPEED := 4.2
const FLEE_SPEED := 4.6

var civilian_id: int = 0
var kind: String = KIND_MAN
var display_name: String = "Civilian"
var home_house: Node3D = null
var home_position: Vector3 = Vector3.ZERO
var state: int = State.IDLE
var health: float = 100.0
var alive: bool = true
var is_follower: bool = false
## What this civilian carries (harm path).
var carried_money: int = 0
var carried_items: Array[String] = []
## What helping this civilian earns (one of money / weapon / map).
var help_reward: Dictionary = {}
var follow_target: Node = null
var escort_destination: Vector3 = Vector3.ZERO
var dropped_loot: Dictionary = {}

var _rig: Node3D = null
var _body_mat: StandardMaterial3D = null
var _name_tag: Label3D = null
var _wander_target: Vector3 = Vector3.ZERO
var _wander_timer: float = 0.0
var _scared_timer: float = 0.0
var _follower_shoot_timer: float = 0.0
var _last_attacker_id: int = 0
var _bob_phase: float = 0.0


func _ready() -> void:
	add_to_group("civilian")
	add_to_group("civilian_harmable")
	if display_name == "Civilian" or display_name == "":
		var pool: Array = NAMES.get(kind, ["Civilian"])
		display_name = String(pool[civilian_id % pool.size()])
	if home_house != null and home_house is Node3D:
		home_position = (home_house as Node3D).global_position
	_build_collision()
	_load_model_or_placeholder()
	_build_name_tag()
	_wander_target = global_position
	_wander_timer = randf_range(1.0, 3.0)


func setup(p_id: int, p_kind: String, p_home: Node3D, p_money: int, p_items: Array[String], p_reward: Dictionary) -> void:
	civilian_id = p_id
	kind = p_kind
	home_house = p_home
	carried_money = p_money
	carried_items.clear()
	carried_items.assign(p_items)
	help_reward = p_reward.duplicate()


## The harm path runs for living civilians. Every caller checks
## this; take_damage() below checks it again as a second wall.
func can_be_harmed() -> bool:
	return alive


func state_name() -> String:
	match state:
		State.IDLE: return "idle"
		State.AT_HOME: return "at-home"
		State.WANDERING: return "wandering"
		State.SCARED: return "scared"
		State.FOLLOWING: return "following"
		State.ESCORTED_SAFE: return "escorted-safe"
		State.DEAD: return "dead"
	return "idle"


func _build_collision() -> void:
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = KIND_HEIGHT.get(kind, 1.8)
	col.shape = shape
	col.position = Vector3(0, float(KIND_HEIGHT.get(kind, 1.8)) * 0.5, 0)
	add_child(col)
	# Layer 16 = civilian. Mask 1 = world only: civilians never
	# collide with players/bots (they are not obstacles), but the
	# player's hitscan raycast (mask 0xFFFFFFFF) still hits them
	# so the take_damage() guard is exercised, not bypassed.
	collision_layer = 16
	collision_mask = 1


func _load_model_or_placeholder() -> void:
	var path: String = String(MODEL_PATHS.get(kind, ""))
	if path != "" and FileAccess.file_exists(path):
		var packed: PackedScene = load(path) as PackedScene
		if packed != null:
			var model: Node = packed.instantiate()
			model.name = "CivilianModel"
			add_child(model)
			_rig = model as Node3D
			return
	# PLACEHOLDER (until the real civilian .glb files land):
	# distinct articulated civilian rig, NOT a cube soldier.
	_build_placeholder_rig()


func _mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	return mat


func _build_placeholder_rig() -> void:
	# PLACEHOLDER RIG — replace with civilian_<kind>.glb when the
	# models specialist delivers it. Distinct per kind: height,
	# build, clothes colour, head cover / beard / cane / cap.
	var h: float = float(KIND_HEIGHT.get(kind, 1.8))
	var s: float = h / 1.8
	_rig = Node3D.new()
	_rig.name = "PlaceholderRig"
	add_child(_rig)
	var skin := Color(0.8, 0.6, 0.42)
	var shirt := Color(0.75, 0.68, 0.55)
	var pants := Color(0.3, 0.28, 0.25)
	var accent := Color(0.5, 0.35, 0.2)
	match kind:
		KIND_WOMAN:
			shirt = Color(0.55, 0.25, 0.45) # long dress
			accent = Color(0.85, 0.75, 0.6) # headscarf
		KIND_ELDER:
			shirt = Color(0.9, 0.88, 0.8) # white robe
			pants = Color(0.9, 0.88, 0.8)
			accent = Color(0.7, 0.7, 0.7) # grey beard
	# Torso: capsule core in civilian clothes (robe/dress/shirt).
	var torso := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.34 * s
	cap.height = 0.95 * s
	torso.mesh = cap
	_body_mat = _mat(shirt)
	torso.material_override = _body_mat
	torso.position = Vector3(0, 0.95 * s, 0)
	_rig.add_child(torso)
	# Head + face.
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.24 * s
	sphere.height = 0.48 * s
	head.mesh = sphere
	head.material_override = _mat(skin)
	head.position = Vector3(0, 1.62 * s, 0)
	_rig.add_child(head)
	for sx in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var e_sphere := SphereMesh.new()
		e_sphere.radius = 0.03 * s
		e_sphere.height = 0.06 * s
		eye.mesh = e_sphere
		eye.material_override = _mat(Color(0.05, 0.05, 0.05))
		eye.position = Vector3(sx * 0.08 * s, 1.65 * s, 0.21 * s)
		_rig.add_child(eye)
	# Kind markers: woman's headscarf, elder's beard + cane,
	# man's headcloth band.
	if kind == KIND_WOMAN:
		var scarf := MeshInstance3D.new()
		var sc_sphere := SphereMesh.new()
		sc_sphere.radius = 0.27 * s
		sc_sphere.height = 0.54 * s
		scarf.mesh = sc_sphere
		scarf.material_override = _mat(accent)
		scarf.scale = Vector3(1.0, 0.75, 1.0)
		scarf.position = Vector3(0, 1.7 * s, -0.03 * s)
		_rig.add_child(scarf)
	elif kind == KIND_ELDER:
		var beard := MeshInstance3D.new()
		var b_box := BoxMesh.new()
		b_box.size = Vector3(0.2 * s, 0.22 * s, 0.08 * s)
		beard.mesh = b_box
		beard.material_override = _mat(accent)
		beard.position = Vector3(0, 1.48 * s, 0.2 * s)
		_rig.add_child(beard)
		var cane := MeshInstance3D.new()
		var c_cyl := CylinderMesh.new()
		c_cyl.top_radius = 0.03
		c_cyl.bottom_radius = 0.03
		c_cyl.height = 1.0 * s
		cane.mesh = c_cyl
		cane.material_override = _mat(Color(0.4, 0.27, 0.15))
		cane.position = Vector3(0.42 * s, 0.5 * s, 0.15 * s)
		_rig.add_child(cane)
	else:
		var band := MeshInstance3D.new()
		var b_cyl := CylinderMesh.new()
		b_cyl.top_radius = 0.25 * s
		b_cyl.bottom_radius = 0.25 * s
		b_cyl.height = 0.06 * s
		band.mesh = b_cyl
		band.material_override = _mat(Color(0.95, 0.95, 0.9))
		band.position = Vector3(0, 1.7 * s, 0)
		_rig.add_child(band)
	# Arms + legs (civilian, unarmed — no gun, no vest).
	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var a_box := BoxMesh.new()
		a_box.size = Vector3(0.13 * s, 0.6 * s, 0.15 * s)
		arm.mesh = a_box
		arm.material_override = _mat(shirt)
		arm.position = Vector3(side * 0.44 * s, 1.05 * s, 0)
		_rig.add_child(arm)
		var leg := MeshInstance3D.new()
		var l_box := BoxMesh.new()
		l_box.size = Vector3(0.2 * s, 0.7 * s, 0.22 * s)
		leg.mesh = l_box
		leg.material_override = _mat(pants)
		leg.position = Vector3(side * 0.16 * s, 0.35 * s, 0)
		_rig.add_child(leg)


func _build_name_tag() -> void:
	_name_tag = Label3D.new()
	_name_tag.name = "NameTag"
	var h: float = float(KIND_HEIGHT.get(kind, 1.8))
	_name_tag.text = "%s (%s)" % [display_name, kind]
	_name_tag.font_size = 64
	_name_tag.pixel_size = 0.008
	_name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_tag.position = Vector3(0, h + 0.45, 0)
	_name_tag.modulate = Color(0.9, 0.95, 1.0)
	add_child(_name_tag)


# ------------------------------------------------------------------
# DAMAGE — harm / rob path (adults only: no children exist).
# ------------------------------------------------------------------

## Civilians CAN take damage (harm/rob path). Works for bullets
## (player.gd calls take_damage / take_damage.rpc on the hit
## collider) and for any other caller, on every peer.
@rpc("any_peer", "call_local")
func take_damage(amount: float, attacker_id: int, hit_pos: Vector3 = Vector3.ZERO) -> void:
	if not alive:
		return
	_last_attacker_id = attacker_id
	health -= amount
	if _body_mat != null:
		_body_mat.albedo_color = Color(1.0, 0.25, 0.2)
		var timer := get_tree().create_timer(0.12)
		timer.timeout.connect(_restore_body_color)
	_spawn_damage_number(amount, hit_pos)
	# Being shot scares an adult civilian — they flee.
	if health > 0.0:
		state = State.SCARED
		_scared_timer = 2.5
	if health <= 0.0:
		health = 0.0
		die(attacker_id)


func _restore_body_color() -> void:
	if _body_mat != null and alive:
		_body_mat.albedo_color = Color(0.75, 0.68, 0.55)


func _spawn_damage_number(amount: float, at_pos: Vector3) -> void:
	var world: Node = get_tree().current_scene
	if world == null:
		return
	var label := Label3D.new()
	label.text = str(int(amount))
	label.font_size = 96
	label.pixel_size = 0.006
	label.modulate = Color(1.0, 0.45, 0.1)
	label.outline_size = 12
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	world.add_child(label)
	label.global_position = (at_pos if at_pos != Vector3.ZERO else global_position + Vector3(0, 1.6, 0))
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y + 1.0, 0.7)
	tween.tween_property(label, "modulate:a", 0.0, 0.7)
	tween.chain().tween_callback(label.queue_free)


## Drops everything they carried.
func die(attacker_id: int) -> void:
	if not alive:
		return
	alive = false
	state = State.DEAD
	dropped_loot = {"money": carried_money, "items": carried_items.duplicate()}
	# Fallen body: lie the rig down, stop colliding.
	if _rig != null:
		_rig.rotation.x = PI * 0.5
		_rig.position.y = 0.25
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	died.emit(self, attacker_id)
	loot_dropped.emit(self, dropped_loot)


# ------------------------------------------------------------------
# HELP / ESCORT (works for every kind)
# ------------------------------------------------------------------

## E / USE near a civilian: Talk / Help. Starts the escort — the
## civilian follows the player to their home. There is NO harm
## option in this interaction, for any kind.
func start_help(helper: Node) -> bool:
	if not alive or state == State.DEAD or state == State.ESCORTED_SAFE:
		return false
	if state == State.FOLLOWING and follow_target == helper:
		return false
	follow_target = helper
	escort_destination = home_position
	state = State.FOLLOWING
	help_started.emit(self, helper)
	return true


func stop_following() -> void:
	if state == State.FOLLOWING:
		state = State.AT_HOME if global_position.distance_to(home_position) < 4.0 else State.IDLE
	follow_target = null
	is_follower = false


## True when the escort is done: the civilian is at home and the
## helper is close by. Checked by the manager every frame.
func escort_arrived(helper: Node) -> bool:
	if state != State.FOLLOWING or follow_target == null:
		return false
	if global_position.distance_to(home_position) > 3.0:
		return false
	if helper != null and helper is Node3D:
		if global_position.distance_to((helper as Node3D).global_position) > 14.0:
			return false
	return true


func complete_escort(helper: Node) -> Dictionary:
	if not escort_arrived(helper):
		return {}
	state = State.ESCORTED_SAFE
	follow_target = null
	escort_completed.emit(self, helper)
	return help_reward.duplicate()


func get_interact_prompt() -> String:
	if not alive:
		return ""
	if state == State.FOLLOWING:
		if is_follower:
			return "%s is following you — escort them home" % display_name
		return "Escorting %s — lead them home" % display_name
	if state == State.ESCORTED_SAFE:
		return "%s is safe at home — thank you" % display_name
	return "[E] Talk to %s (%s) — offer help" % [display_name, kind]


func get_minimap_marker_data() -> Dictionary:
	return {
		"pos": global_position,
		"kind": kind,
		"is_follower": is_follower,
		"state": state_name(),
		"alive": alive,
		"home_pos": home_position,
		"id": civilian_id,
	}


# ------------------------------------------------------------------
# MOVEMENT / BEHAVIOUR
# ------------------------------------------------------------------

func _nearest_bot(max_dist: float) -> Node:
	var best: Node = null
	var best_dist: float = max_dist
	for node in get_tree().get_nodes_in_group("bot"):
		if node is Node3D and bool(node.get("alive")):
			var d: float = global_position.distance_to((node as Node3D).global_position)
			if d < best_dist:
				best_dist = d
				best = node
	return best


func _physics_process(delta: float) -> void:
	if not alive:
		return
	_follower_shoot_timer -= delta
	# Combat nearby scares civilians who are not being escorted.
	if state != State.FOLLOWING and state != State.ESCORTED_SAFE:
		var threat: Node = _nearest_bot(12.0)
		if threat != null:
			state = State.SCARED
			_scared_timer = 2.0
	var move_target: Vector3 = Vector3.ZERO
	var speed: float = 0.0
	match state:
		State.SCARED:
			_scared_timer -= delta
			var bot: Node = _nearest_bot(20.0)
			if bot != null and bot is Node3D:
				var away: Vector3 = global_position - (bot as Node3D).global_position
				away.y = 0.0
				move_target = global_position + away.normalized() * 10.0
			else:
				move_target = home_position
			speed = FLEE_SPEED
			if _scared_timer <= 0.0:
				state = State.AT_HOME if global_position.distance_to(home_position) < 4.0 else State.WANDERING
		State.FOLLOWING:
			if follow_target == null or not is_instance_valid(follow_target):
				stop_following()
			else:
				var target_pos: Vector3 = (follow_target as Node3D).global_position
				var dist: float = global_position.distance_to(target_pos)
				if dist > 2.4:
					move_target = target_pos
					# Hurry to catch up when far behind.
					speed = FOLLOW_SPEED if dist < 9.0 else 5.5
				else:
					velocity.x = 0.0
					velocity.z = 0.0
				# Followers fight back: a follower shoots the
				# nearest bot that threatens the player (bot shooting
				# model, see _follower_shoot).
				if is_follower:
					_try_follower_shoot()
		State.WANDERING, State.IDLE:
			_wander_timer -= delta
			if _wander_timer <= 0.0 or global_position.distance_to(_wander_target) < 1.0:
				_wander_timer = randf_range(4.0, 8.0)
				var ang: float = randf() * TAU
				var r: float = randf_range(1.5, 5.5)
				_wander_target = home_position + Vector3(cos(ang) * r, 0, sin(ang) * r)
				_wander_target.y = 0.0
			move_target = _wander_target
			speed = WALK_SPEED
			state = State.WANDERING
		State.AT_HOME, State.ESCORTED_SAFE, State.DEAD:
			velocity.x = 0.0
			velocity.z = 0.0
	if move_target != Vector3.ZERO and speed > 0.0:
		var to_target: Vector3 = move_target - global_position
		to_target.y = 0.0
		if to_target.length() > 0.8:
			var dir: Vector3 = to_target.normalized()
			velocity.x = dir.x * speed
			velocity.z = dir.z * speed
			rotation.y = atan2(-dir.x, -dir.z)
			_bob_phase += delta * speed * 2.0
			if _rig != null:
				_rig.position.y = absf(sin(_bob_phase)) * 0.04
		else:
			velocity.x = 0.0
			velocity.z = 0.0
	if not is_on_floor():
		velocity.y -= 14.0 * delta
	else:
		velocity.y = -0.5
	move_and_slide()


## Follower shooting — bot.gd's shooting model, reused by value:
## bot._bot_shoot fires from eye height, hits with ~45% chance,
## deals 12.0 damage through take_damage / take_damage.rpc().
## Only the target selection differs: a follower shoots BOTS
## (group "bot"), never players. Fires at most once per second.
func _try_follower_shoot() -> void:
	if _follower_shoot_timer > 0.0:
		return
	var target: Node = _nearest_bot(28.0)
	if target == null or not (target is Node3D):
		return
	# Line of sight: the bot must be visible from eye height.
	var from: Vector3 = global_position + Vector3(0, 1.4, 0)
	var to: Vector3 = (target as Node3D).global_position + Vector3(0, 1.3, 0)
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, [self])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.get("collider") != target:
		return
	_follower_shoot_timer = 1.0
	_follower_shoot(target)


func _follower_shoot(target: Node) -> void:
	var from: Vector3 = global_position + Vector3(0, 1.4, 0)
	var to: Vector3 = (target as Node3D).global_position + Vector3(0, 1.3, 0)
	var dir: Vector3 = (to - from).normalized()
	# Same hit chance as bot.gd _bot_shoot: 0.45 base.
	if randf() > 0.45:
		dir += Vector3(randf_range(-0.12, 0.12), randf_range(-0.05, 0.08), randf_range(-0.12, 0.12))
		dir = dir.normalized()
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 60.0, 0xFFFFFFFF, [self])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if collider == target and collider.has_method("take_damage"):
		if _net_active():
			collider.take_damage.rpc(12.0, multiplayer.get_unique_id(), hit.get("position", to))
		else:
			collider.take_damage(12.0, multiplayer.get_unique_id(), hit.get("position", to))


## Autoload access without a compile-time dependency: the
## autoloads exist in the real game, but a headless `-s` test
## runs without them, and a direct `Network` identifier would
## fail to compile there. Look the node up at runtime instead.
func _net_active() -> bool:
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return false
	var net: Node = tree.root.get_node_or_null("Network")
	return net != null and bool(net.call("is_multiplayer_active"))
