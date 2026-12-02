extends Node
## S1 — Scene-match screenshot harness (MEASUREMENT ONLY).
##
## Drives the real game (main.tscn / world.tscn) into the closest
## reachable state for one of the 20 final-design scenes and saves a
## real in-game viewport PNG. NEVER edits game code: every state is
## reached through the game's own public API / public vars
## (teleports set in_plane=false + global_position, vehicle.enter(),
## player.deploy_parachute() / throw_grenade() / _shoot(), world zone
## vars, bot.take_damage(), main._select_character/_select_map).
## If a scene's system does not exist in the game (night, tank,
## market, helicopter, melee, revive) there is NO entry here — those
## scenes are BLOCKED, not faked; see docs/scene-match.md.
##
## Run ONE scene per process, under Xvfb (real GL rendering; plain
## --headless gives an empty viewport texture):
##   xvfb-run -a ~/godot/godot --rendering-driver opengl3 \
##     --path ~/workspace/battle-royale --resolution 1280x720 \
##     res://tests/scene_match.tscn -- --scene=02
## Output: res://screenshots/scene-XX-<name>.png
## Prints SCENE_SHOT_SAVED <path> on success, SCENE_MATCH_ERROR on failure.
##
## Timing: the cinematic intro flyover owns the camera for the first
## ~8.2 s of a world run, so world scenes drive at t=9.0 s and shoot
## after it blends back to the player camera. The plane flies until
## t=14 s, so the plane-drop shot is at 9.5 s and the landing shot
## at 16.0 s (parachute auto-deploys at 14 s).

const SCENES := {
	1: {"name": "main-menu", "kind": "menu", "drive": -1.0, "action": -1.0, "shot": 1.5},
	2: {"name": "combat", "kind": "world", "drive": 9.0, "action": 9.3, "shot": 9.6},
	3: {"name": "driving", "kind": "world", "drive": 9.0, "action": 9.1, "shot": 11.5},
	4: {"name": "plane-drop", "kind": "world", "drive": -1.0, "action": -1.0, "shot": 9.5},
	5: {"name": "character-select", "kind": "menu", "drive": 0.8, "action": -1.0, "shot": 1.6},
	6: {"name": "map-select", "kind": "menu", "drive": 0.8, "action": -1.0, "shot": 1.6},
	7: {"name": "looting", "kind": "world", "drive": 9.0, "action": -1.0, "shot": 9.6},
	9: {"name": "zone", "kind": "world", "drive": 9.0, "action": -1.0, "shot": 9.6},
	10: {"name": "sniper", "kind": "world", "drive": 9.0, "action": 10.5, "shot": 11.2},
	12: {"name": "victory", "kind": "world", "drive": 9.0, "action": -1.0, "shot": 10.2},
	13: {"name": "explosion", "kind": "world", "drive": 9.0, "action": 11.0, "shot": 13.15},
	14: {"name": "river", "kind": "world", "drive": 9.0, "action": 9.2, "shot": 10.2},
	15: {"name": "landing", "kind": "world", "drive": -1.0, "action": -1.0, "shot": 16.0},
	20: {"name": "final-circle", "kind": "world", "drive": 9.0, "action": -1.0, "shot": 9.6},
}

var _scene_id: int = 0
var _cfg: Dictionary = {}
var _t: float = 0.0
var _driven: bool = false
var _acted: bool = false
var _shot: bool = false
var _root: Node = null # loaded main.tscn / world.tscn instance
var _world: Node = null
var _player: Node = null
var _loaded: bool = false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if String(arg).begins_with("--scene="):
			_scene_id = int(String(arg).trim_prefix("--scene="))
	if not SCENES.has(_scene_id):
		printerr("SCENE_MATCH_ERROR unknown or missing --scene=N (have: ", SCENES.keys(), ")")
		get_tree().quit(1)
		return
	_cfg = SCENES[_scene_id]
	# Deferred: add_child() during our own _ready fails ("parent
	# node is busy setting up children") — load on the next frame.
	_load_scene.call_deferred()


func _load_scene() -> void:
	var path: String = "res://scenes/main.tscn" if String(_cfg["kind"]) == "menu" else "res://scenes/world.tscn"
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		printerr("SCENE_MATCH_ERROR cannot load ", path)
		get_tree().quit(1)
		return
	_root = packed.instantiate()
	# The loaded scene must be a direct child of the tree root for
	# set_current_scene() (SceneTree rejects any other parent).
	get_tree().root.add_child(_root)
	# Player/world code reads get_tree().current_scene (grenades,
	# pickups, bot death -> on_player_died). Point it at the real
	# loaded scene so those paths behave exactly as in the game.
	get_tree().current_scene = _root
	if String(_cfg["kind"]) == "world":
		_world = _root
		_player = _world.get("local_player") as Node
		if _player == null:
			printerr("SCENE_MATCH_ERROR world has no local_player")
			get_tree().quit(1)
			return
	_loaded = true
	print("SCENE_MATCH_START scene=", _scene_id, " ", String(_cfg["name"]),
		" player_at=", (_player as Node3D).global_position if _player != null else Vector3.ZERO)


func _process(delta: float) -> void:
	if not _loaded:
		return
	_t += delta
	if float(_cfg["drive"]) >= 0.0 and not _driven and _t >= float(_cfg["drive"]):
		_driven = true
		_drive()
	if float(_cfg["action"]) >= 0.0 and not _acted and _t >= float(_cfg["action"]):
		_acted = true
		_action()
	# Scene 2: the muzzle flash only lives 0.06 s, shorter than one
	# Xvfb frame at low fps — keep firing every frame until the shot
	# so the captured frame is guaranteed to have a lit flash.
	if _scene_id == 2 and _acted and not _shot and _player != null and _player.has_method("_shoot"):
		_player.call("_shoot")
	if not _shot and _t >= float(_cfg["shot"]):
		_shot = true
		_capture()
	if not _shot and _t > float(_cfg["shot"]) + 30.0:
		printerr("SCENE_MATCH_ERROR timeout waiting to shoot scene ", _scene_id)
		get_tree().quit(1)


# --- helpers -------------------------------------------------------

func _teleport(node: Node3D, pos: Vector3) -> void:
	# Out of the plane first: while in_plane, player physics
	# re-glues the player to the plane every physics frame.
	node.set("in_plane", false)
	node.set("plane_node", null)
	node.set("parachuting", false)
	node.set("velocity", Vector3.ZERO)
	node.global_position = pos


func _aim_at(player: Node3D, target: Vector3) -> void:
	var d: Vector3 = target - player.global_position
	player.rotation.y = atan2(-d.x, -d.z)
	var horiz: float = Vector2(d.x, d.z).length()
	var pitch: float = clampf(atan2(d.y, horiz), -1.2, 1.2)
	player.set("_pitch", pitch)


func _first_bot() -> Node:
	for n in get_tree().get_nodes_in_group("bot"):
		if n is Node3D and bool(n.get("alive")):
			return n
	return null


func _nearest_pickup(pos: Vector3) -> Node:
	var best: Node = null
	var best_d: float = 1e9
	for n in get_tree().get_nodes_in_group("pickup"):
		if n is Node3D:
			var d: float = (n as Node3D).global_position.distance_to(pos)
			if d < best_d:
				best_d = d
				best = n
	return best


func _nearest_vehicle(pos: Vector3) -> Node:
	var best: Node = null
	var best_d: float = 1e9
	for n in get_tree().get_nodes_in_group("vehicle"):
		if n is Node3D:
			var d: float = (n as Node3D).global_position.distance_to(pos)
			if d < best_d:
				best_d = d
				best = n
	return best


# --- per-scene drive (one-time setup at t=drive) -------------------

func _drive() -> void:
	var p: Node3D = _player as Node3D
	match _scene_id:
		5:
			if _root.has_method("_select_character"):
				_root.call("_select_character", 1)
				print("SCENE_MATCH_DRIVE character=Viper(1)")
		6:
			if _root.has_method("_select_map"):
				_root.call("_select_map", "dust_valley")
				print("SCENE_MATCH_DRIVE map=dust_valley")
		2:
			# On foot in the town, bot 20 m ahead down -Z, aim at it.
			_teleport(p, Vector3(-52, 1, -38))
			var bot: Node = _first_bot()
			if bot != null:
				_teleport(bot as Node3D, Vector3(-52, 1, -58))
				_aim_at(p, (bot as Node3D).global_position + Vector3(0, 1.2, 0))
				print("SCENE_MATCH_DRIVE combat bot at ", (bot as Node3D).global_position)
		3:
			# Next to vehicle spot 1 (-40, 0.5, 10); enter via the
			# game's own vehicle.enter() (same call _try_interact makes).
			var v: Node = _nearest_vehicle(Vector3(-40, 0.5, 10))
			if v != null:
				_teleport(p, (v as Node3D).global_position + Vector3(2.5, 1, 0))
				var ok: bool = bool(v.call("enter", p))
				print("SCENE_MATCH_DRIVE driving enter=", ok, " vehicle at ", (v as Node3D).global_position)
		7:
			# Inside house 1 (-60, 0, -50), 8x7 m; aim at nearest loot.
			_teleport(p, Vector3(-58, 1, -48))
			var pk: Node = _nearest_pickup(Vector3(-60, 1, -50))
			if pk != null:
				_aim_at(p, (pk as Node3D).global_position)
				print("SCENE_MATCH_DRIVE looting pickup at ", (pk as Node3D).global_position)
		9:
			# Mid-shrink: wall 120 m, next ring 80 m; player at 100 m
			# from centre, looking outward at the wall.
			_world.set("zone_phase", 0)
			_world.set("zone_radius", 120.0)
			_world.set("zone_target_radius", 80.0)
			_world.set("zone_shrinking", true)
			_world.set("zone_timer", 23.0)
			_teleport(p, Vector3(100, 1, 0))
			_aim_at(p, Vector3(200, 8, 0))
			print("SCENE_MATCH_DRIVE zone radius=120 target=80 player=100m")
		10:
			# Mountain peak (130, 0, -130): drop from 16 m, let the
			# player settle on the slope; aim/prone happen in _action.
			_teleport(p, Vector3(130, 16, -130))
			print("SCENE_MATCH_DRIVE sniper teleported to mountain")
		12:
			# Kill every bot through the real damage path with
			# attacker 0 (no kill credit -> no kill-cam hijack);
			# world.on_player_died fires _show_winner at alive<=1.
			for n in get_tree().get_nodes_in_group("bot"):
				if n is Node3D and bool(n.get("alive")):
					n.call("take_damage", 99999.0, 0, (n as Node3D).global_position)
			print("SCENE_MATCH_DRIVE victory: all bots killed, alive=", _world.call("alive_count"))
		13:
			# Inside house 1; grenade throw happens in _action
			# (fuse ~2 s, capture is timed to the detonation).
			_teleport(p, Vector3(-58, 1, -48))
			_aim_at(p, Vector3(-60, 1, -50))
			print("SCENE_MATCH_DRIVE explosion inside house 1")
		14:
			# River strip x 162-188 (player.is_in_river); let the
			# swim state engage, then aim down-river in _action.
			_teleport(p, Vector3(175, 1.5, 0))
			print("SCENE_MATCH_DRIVE river at (175, 1.5, 0)")
		20:
			# Final circle: phase 5, radius 8 m; player at 5.8 m from
			# centre (inside, wall 2.2 m away), bot opposite for duel.
			_world.set("zone_phase", 5)
			_world.set("zone_radius", 8.0)
			_world.set("zone_target_radius", 8.0)
			_world.set("zone_timer", 23.0)
			_teleport(p, Vector3(5, 1, 3))
			var bot2: Node = _first_bot()
			if bot2 != null:
				_teleport(bot2 as Node3D, Vector3(-4, 1, -2))
				_aim_at(p, (bot2 as Node3D).global_position + Vector3(0, 1.2, 0))
			print("SCENE_MATCH_DRIVE final-circle radius=8")


# --- per-scene action (at t=action, just before the shot) ----------

func _action() -> void:
	var p: Node3D = _player as Node3D
	match _scene_id:
		2:
			# One real shot at the bot; _process keeps firing every
			# frame until the capture so the 0.06 s muzzle flash is
			# lit in the captured frame. (One rifle hit cannot kill
			# a 100 HP bot, so no kill-cam hijack.)
			if p.has_method("_shoot"):
				p.call("_shoot")
				print("SCENE_MATCH_ACTION firing burst")
		3:
			Input.action_press("move_forward")
			print("SCENE_MATCH_ACTION driving forward")
		10:
			_aim_at(p, Vector3(-50, 3, -45)) # town cluster
			p.set("_prone", true) # C,C prone; set directly (no input sim)
			Input.action_press("aim") # FOV zoom 75 -> 50
			print("SCENE_MATCH_ACTION sniper prone + aiming at town")
		13:
			# Real grenade: fuse ~2 s, detonates at t=13.0; the shot
			# at 13.15 s is 0.15 s after detonation (flash sphere
			# lives 0.35 s, fire/smoke longer).
			if p.has_method("throw_grenade"):
				p.call("throw_grenade")
				print("SCENE_MATCH_ACTION grenade thrown, fuse ~2s")
		14:
			_aim_at(p, Vector3(175, 1, -60)) # down-river, -Z
			print("SCENE_MATCH_ACTION river aiming down-river")


func _capture() -> void:
	# Wait for a real drawn frame or the texture still holds the
	# clear colour (same lesson as F2's screenshot_capture.gd).
	await RenderingServer.frame_post_draw
	var out: String = "res://screenshots/scene-%02d-%s.png" % [_scene_id, String(_cfg["name"])]
	var img: Image = get_viewport().get_texture().get_image()
	var err: Error = img.save_png(out)
	if err == OK:
		print("SCENE_SHOT_SAVED ", out, " ", img.get_size())
	else:
		printerr("SCENE_MATCH_ERROR save failed ", out, " err=", err)
		get_tree().quit(1)
		return
	Input.action_release("move_forward")
	Input.action_release("aim")
	get_tree().quit()
