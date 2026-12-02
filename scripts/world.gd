extends Node3D
class_name World
## Game world root: spawns players/bots/vehicles, runs the plane
## drop, the shrinking safe zone, kill feed, HUD, minimap, winner
## screen, grenade explosions and pause. Solo vs bots works
## offline; LAN players join the same world via Network.

const PlayerScene := preload("res://scenes/player.tscn")
const BotScene := preload("res://scenes/bot.tscn")
const VehicleScript := preload("res://scripts/vehicle.gd")
const MinimapScript := preload("res://scripts/minimap.gd")
const Map2Scene := preload("res://scenes/map2.tscn")

# --- Map selection API (for the menu specialist) ---
# Menu sets Network.selected_map to one of these ids BEFORE
# changing to res://scenes/world.tscn. world.gd swaps the Map
# node in _enter_tree (before any map _ready runs) when the id
# is MAP_EMBER_COAST; anything else (including an unset /
# unknown id) loads Dust Valley, the default.
#   Network.selected_map = World.MAP_EMBER_COAST  # Ember Coast
#   Network.selected_map = World.MAP_DUST_VALLEY  # Dust Valley
# NOTE: main.gd _apply_lobby_choices() currently hardcodes
# Network.selected_map = "dust_valley" — the menu specialist
# must stop overwriting it there, or the Ember Coast choice
# will never reach this world.
const MAP_DUST_VALLEY := "dust_valley"
const MAP_EMBER_COAST := "ember_coast"
const MAP_IDS: Array[String] = [MAP_DUST_VALLEY, MAP_EMBER_COAST]

const ZONE_PHASES: Array[float] = [180.0, 120.0, 80.0, 45.0, 20.0, 8.0]
const PHASE_WAIT := 40.0
const PHASE_SHRINK := 20.0

var map_node: Node = null
var local_player: Node = null
var match_started: bool = false
var match_over: bool = false
var match_time: float = 0.0

var zone_center: Vector3 = Vector3.ZERO
var zone_radius: float = 190.0
var zone_target_radius: float = 180.0
var zone_phase: int = 0
var zone_timer: float = PHASE_WAIT
var zone_shrinking: bool = false

var _plane: Node3D = null
var _plane_active: bool = false
var _plane_timer: float = 0.0
var _plane_dir: Vector3 = Vector3(0.7, 0, 0.7).normalized()
var _zone_wall: MeshInstance3D = null
var _zone_next: MeshInstance3D = null
var _sun: DirectionalLight3D = null

# HUD refs.
var _hud: CanvasLayer = null
var _health_label: Label = null
var _armour_label: Label = null
var _ammo_label: Label = null
var _weapon_label: Label = null
var _grenade_label: Label = null
var _zone_label: Label = null
var _alive_label: Label = null
var _timer_label: Label = null
var _team_label: Label = null
var _kill_feed: VBoxContainer = null
var _winner_panel: PanelContainer = null
var _winner_label: Label = null
var _pause_panel: PanelContainer = null
var _crosshair: Label = null
var _minimap: Control = null
var _zone_damage_timer: float = 0.0


func _enter_tree() -> void:
	# Swap the Map node before any map _ready() runs: children
	# enter the tree after their parent, so removing the Dust
	# Valley Map node here means map.gd never builds, and the
	# Ember Coast instance added here builds instead.
	_swap_map_if_needed()


## Normalise a raw map id: "ember_coast" (also accepted:
## "ember coast", "map2") selects Ember Coast; anything else
## selects Dust Valley, the default.
static func map_id_from_name(raw_id: String) -> String:
	var id: String = raw_id.strip_edges().to_lower()
	if id == MAP_EMBER_COAST or id == "ember coast" or id == "map2":
		return MAP_EMBER_COAST
	return MAP_DUST_VALLEY


## The map id the lobby chose (Network.selected_map), or
## Dust Valley when nothing was chosen.
static func get_selected_map_id() -> String:
	if Network != null and Network.get("selected_map") != null:
		return map_id_from_name(String(Network.get("selected_map")))
	return MAP_DUST_VALLEY


func _swap_map_if_needed() -> void:
	if get_selected_map_id() != MAP_EMBER_COAST:
		return
	var old_map: Node = get_node_or_null("Map")
	if old_map == null:
		return
	var new_map: Node = Map2Scene.instantiate()
	new_map.name = "Map"
	remove_child(old_map)
	old_map.free()
	add_child(new_map)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	map_node = get_node_or_null("Map")
	if map_node == null:
		push_error("World: Map node missing in world.tscn")
		return
	# Quality: Low disables sun shadows.
	var settings: SettingsManager = SettingsManager.load_settings()
	settings.apply_to_tree(get_tree())
	var dyn_res := DynamicResolution.new()
	dyn_res.setup(settings.quality)
	add_child(dyn_res)
	_sun = _find_sun()
	if _sun != null:
		_sun.shadow_enabled = settings.quality != "Low"
	_build_zone_visuals()
	_build_plane()
	_build_hud()
	_spawn_vehicles()
	_spawn_local_player()
	if Network == null or not Network.is_multiplayer_active() or Network.is_host:
		_spawn_bots(Network.bot_count if Network != null else 6)
	if Network != null:
		Network.player_connected.connect(_on_peer_connected)
		Network.player_disconnected.connect(_on_peer_disconnected)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.play_2d("game_start")
	_plane_active = true
	_plane_timer = 0.0


func _find_sun() -> DirectionalLight3D:
	if map_node == null:
		return null
	return map_node.get_node_or_null("Sun") as DirectionalLight3D


# --- Spawning ---
func _spawn_points() -> Array:
	if map_node != null and map_node.get("spawn_points") != null:
		return map_node.get("spawn_points")
	return [Vector3(0, 1, 0), Vector3(20, 1, 20), Vector3(-20, 1, -20)]


func _spawn_local_player() -> void:
	var peer_id: int = multiplayer.get_unique_id() if Network != null and Network.is_multiplayer_active() else 1
	local_player = _spawn_player(peer_id, true)


func _spawn_player(peer_id: int, is_local: bool) -> Node:
	var player: Node = PlayerScene.instantiate()
	player.name = "Player_%d" % peer_id
	add_child(player)
	player.set_multiplayer_authority(peer_id)
	player.set("player_name", Network.player_name if Network != null and is_local else "Player %d" % peer_id)
	if Network != null and is_local:
		player.set("variant_index", Network.character_variant)
		player.set("team_id", Network.team_id)
	var points: Array = _spawn_points()
	var spawn_pos: Vector3 = points[peer_id % points.size()] if not points.is_empty() else Vector3.ZERO
	# Everyone starts in the plane; the plane carries them over the map.
	var offset := Vector3(float(peer_id % 4) * 2.0 - 3.0, 0.0, float(peer_id % 3) * 2.0 - 2.0)
	if _plane != null:
		player.global_position = _plane.global_position + offset
		if player.has_method("start_in_plane"):
			player.start_in_plane(_plane, offset)
	else:
		player.global_position = spawn_pos
	return player


func _on_peer_connected(peer_id: int) -> void:
	Sfx.play_2d("teammate")
	if Network != null and Network.is_host:
		_spawn_player(peer_id, false)
		add_kill_feed("Player %d joined the room" % peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	var node: Node = get_node_or_null("Player_%d" % peer_id)
	if node != null:
		node.queue_free()
	add_kill_feed("Player %d left" % peer_id)


func _spawn_bots(count: int) -> void:
	var bot_names: Array[String] = ["Rex", "Nova", "Blaze", "Ghost", "Hawk", "Storm", "Viper", "Onyx"]
	var points: Array = _spawn_points()
	for i in range(clampi(count, 0, 8)):
		var bot: Node = BotScene.instantiate()
		bot.name = "Bot_%d" % i
		add_child(bot)
		bot.set("bot_name", bot_names[i % bot_names.size()])
		var pos: Vector3 = points[(i * 3 + 5) % points.size()] if not points.is_empty() else Vector3(i * 10, 1, 0)
		bot.global_position = pos + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))


func _spawn_vehicles() -> void:
	var spots: Array[Vector3] = [Vector3(-40, 0.5, 10), Vector3(70, 0.5, -20), Vector3(-10, 0.5, 30)]
	for spot in spots:
		var vehicle: CharacterBody3D = VehicleScript.new()
		add_child(vehicle)
		vehicle.global_position = spot
		vehicle.rotation.y = randf() * TAU


# --- Plane ---
func _build_plane() -> void:
	_plane = Node3D.new()
	_plane.name = "Plane"
	_plane.position = Vector3(-260, 120, -260)
	add_child(_plane)
	var fuselage := MeshInstance3D.new()
	var fuselage_box := BoxMesh.new()
	fuselage_box.size = Vector3(3, 3, 22)
	fuselage.mesh = fuselage_box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.8, 0.85)
	fuselage.material_override = mat
	_plane.add_child(fuselage)
	var wing := MeshInstance3D.new()
	var wing_box := BoxMesh.new()
	wing_box.size = Vector3(26, 0.4, 4)
	wing.mesh = wing_box
	wing.material_override = mat
	_plane.add_child(wing)
	var tail := MeshInstance3D.new()
	var tail_box := BoxMesh.new()
	tail_box.size = Vector3(8, 0.3, 2.5)
	tail.mesh = tail_box
	tail.material_override = mat
	tail.position = Vector3(0, 0.8, -10)
	_plane.add_child(tail)
	_plane.look_at_from_position(_plane.position, _plane.position + _plane_dir, Vector3.UP)
	# Airplane engine loop attached to the plane.
	Sfx.play_loop_3d("plane_engine", _plane)


func _build_zone_visuals() -> void:
	_zone_wall = MeshInstance3D.new()
	_zone_wall.name = "ZoneWall"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 60.0
	cyl.radial_segments = 64
	_zone_wall.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.6, 1.0, 0.18)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_zone_wall.material_override = mat
	_zone_wall.position = Vector3(0, 30, 0)
	add_child(_zone_wall)
	_zone_next = MeshInstance3D.new()
	_zone_next.name = "ZoneNext"
	var ring := CylinderMesh.new()
	ring.top_radius = 1.0
	ring.bottom_radius = 1.0
	ring.height = 0.6
	ring.radial_segments = 64
	_zone_next.mesh = ring
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.5)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_zone_next.material_override = ring_mat
	_zone_next.position = Vector3(0, 0.4, 0)
	add_child(_zone_next)


# --- HUD ---
func _make_label(text: String, pos: Vector2, size: int = 20) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "HUD"
	_hud.layer = 5
	_hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_hud)
	_crosshair = _make_label("+", Vector2(632, 348), 28)
	_hud.add_child(_crosshair)
	_health_label = _make_label("Health 100", Vector2(20, 640), 22)
	_hud.add_child(_health_label)
	_armour_label = _make_label("Shield 0", Vector2(20, 668), 20)
	_hud.add_child(_armour_label)
	_ammo_label = _make_label("Ammo 30 / 90", Vector2(1080, 640), 22)
	_hud.add_child(_ammo_label)
	_weapon_label = _make_label("Desert Rifle", Vector2(1080, 612), 18)
	_hud.add_child(_weapon_label)
	_grenade_label = _make_label("Grenades: 2", Vector2(1080, 668), 18)
	_hud.add_child(_grenade_label)
	_zone_label = _make_label("Zone shrinks in 40s", Vector2(540, 16), 20)
	_hud.add_child(_zone_label)
	_timer_label = _make_label("0:00", Vector2(20, 16), 20)
	_hud.add_child(_timer_label)
	_alive_label = _make_label("Alive: -", Vector2(1150, 16), 20)
	_hud.add_child(_alive_label)
	_team_label = _make_label("", Vector2(20, 48), 16)
	_hud.add_child(_team_label)
	_kill_feed = VBoxContainer.new()
	_kill_feed.position = Vector2(880, 48)
	_kill_feed.size = Vector2(380, 200)
	_hud.add_child(_kill_feed)
	# Minimap (top-right, below the alive counter).
	_minimap = MinimapScript.new()
	_minimap.position = Vector2(1060, 48)
	_minimap.size = Vector2(200, 200)
	_minimap.custom_minimum_size = Vector2(200, 200)
	_hud.add_child(_minimap)
	# Winner panel.
	_winner_panel = PanelContainer.new()
	_winner_panel.set_anchors_preset(Control.PRESET_CENTER)
	_winner_panel.size = Vector2(420, 180)
	_winner_panel.visible = false
	_hud.add_child(_winner_panel)
	var winner_vbox := VBoxContainer.new()
	_winner_panel.add_child(winner_vbox)
	_winner_label = _make_label("WINNER!", Vector2.ZERO, 32)
	winner_vbox.add_child(_winner_label)
	var back_button := Button.new()
	back_button.text = "Back to Menu"
	back_button.pressed.connect(_on_back_to_menu)
	winner_vbox.add_child(back_button)
	# Pause panel.
	_pause_panel = PanelContainer.new()
	_pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pause_panel.size = Vector2(320, 200)
	_pause_panel.visible = false
	_hud.add_child(_pause_panel)
	var pause_vbox := VBoxContainer.new()
	_pause_panel.add_child(pause_vbox)
	pause_vbox.add_child(_make_label("Paused", Vector2.ZERO, 28))
	var resume_button := Button.new()
	resume_button.text = "Resume"
	resume_button.pressed.connect(_on_resume)
	pause_vbox.add_child(resume_button)
	var quit_button := Button.new()
	quit_button.text = "Quit to Menu"
	quit_button.pressed.connect(_on_back_to_menu)
	pause_vbox.add_child(quit_button)


func _on_resume() -> void:
	_pause_panel.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_back_to_menu() -> void:
	get_tree().paused = false
	if Network != null:
		Network.leave_room()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func add_kill_feed(text: String) -> void:
	if _kill_feed == null:
		return
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	_kill_feed.add_child(label)
	while _kill_feed.get_child_count() > 5:
		_kill_feed.get_child(0).queue_free()


func alive_count() -> int:
	var count: int = 0
	for node in get_tree().get_nodes_in_group("player"):
		if bool(node.get("alive")):
			count += 1
	return count


func on_player_died(who: Node, attacker_id: int) -> void:
	var who_name: String = String(who.get("bot_name")) if who.has_method("set_bot_name") or who.is_in_group("bot") else String(who.get("player_name"))
	if who == local_player:
		add_kill_feed("You were eliminated.")
	else:
		add_kill_feed("%s was eliminated" % who_name)
	# NPC learning: record the kill distance (snipe vs close) and
	# the local player's death, for the next match's bot weights.
	if NpcLearning != null and local_player != null:
		if attacker_id == multiplayer.get_unique_id() and who != local_player and who is Node3D:
			var dist: float = (who as Node3D).global_position.distance_to((local_player as Node3D).global_position)
			NpcLearning.record_event("player_kill", {"distance": dist})
		if who == local_player:
			NpcLearning.record_event("player_death")
	# Credit the killer (local player only — remote credit arrives
	# through the same call on the killer's machine in LAN play).
	if attacker_id == multiplayer.get_unique_id() and local_player != null and who != local_player:
		local_player.set("kills", int(local_player.get("kills")) + 1)
		if Progression != null:
			Progression.add_kill()
		add_kill_feed("You eliminated %s!" % who_name)
	if alive_count() <= 1 and not match_over and match_started:
		_show_winner()


func _show_winner() -> void:
	match_over = true
	var winner_name: String = "—"
	for node in get_tree().get_nodes_in_group("player"):
		if bool(node.get("alive")):
			winner_name = String(node.get("player_name")) if node.has_method("set_team") else String(node.get("bot_name"))
			break
	_winner_label.text = "WINNER: %s" % winner_name
	if NpcLearning != null and local_player != null:
		NpcLearning.record_event("match_end", {"won": bool(local_player.get("alive"))})
	_winner_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if local_player != null and bool(local_player.get("alive")):
		if Progression != null:
			Progression.add_win()
		if Progression != null:
			Progression.matches_played += 1
			Progression.save_progress()


func explode_grenade(pos: Vector3, radius: float, damage: float, owner_id: int) -> void:
	for node in get_tree().get_nodes_in_group("player"):
		if node is Node3D and bool(node.get("alive")):
			var d: float = (node as Node3D).global_position.distance_to(pos)
			if d <= radius:
				var scaled: float = damage * (1.0 - d / radius * 0.6)
				if node.has_method("take_damage"):
					if Network != null and Network.is_multiplayer_active():
						node.take_damage.rpc(scaled, owner_id, pos)
					else:
						node.take_damage(scaled, owner_id, pos)
	# Grenades also damage vehicles.
	for node in get_tree().get_nodes_in_group("vehicle"):
		if node is Node3D and node.has_method("take_damage"):
			var d: float = (node as Node3D).global_position.distance_to(pos)
			if d <= radius:
				node.take_damage(damage * 0.6)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	match_time += delta
	if _plane_active and _plane != null:
		_plane_timer += delta
		_plane.position += _plane_dir * 35.0 * delta
		if _plane_timer > 14.0:
			_plane_active = false
			_force_all_parachutes()
	# Zone phases.
	if not match_over:
		zone_timer -= delta
		if zone_timer <= 0.0:
			if zone_shrinking:
				zone_shrinking = false
				zone_phase += 1
				zone_timer = PHASE_WAIT
			else:
				zone_shrinking = true
				zone_timer = PHASE_SHRINK
				Sfx.play_2d("zone_warning")
				if zone_phase + 1 < ZONE_PHASES.size():
					zone_target_radius = ZONE_PHASES[zone_phase + 1]
		if zone_shrinking:
			zone_radius = move_toward(zone_radius, zone_target_radius, (ZONE_PHASES[zone_phase] - zone_target_radius) / PHASE_SHRINK * delta)
		# Damage outside the zone.
		_zone_damage_timer += delta
		if _zone_damage_timer >= 1.0:
			_zone_damage_timer = 0.0
			var zone_dps: float = 5.0 + float(zone_phase) * 2.0
			for node in get_tree().get_nodes_in_group("player"):
				if node is Node3D and bool(node.get("alive")):
					var d: float = Vector2((node as Node3D).global_position.x, (node as Node3D).global_position.z).distance_to(Vector2(zone_center.x, zone_center.z))
					if d > zone_radius and node.has_method("take_damage"):
						node.take_damage(zone_dps, 0, (node as Node3D).global_position)
	if _zone_wall != null:
		_zone_wall.scale = Vector3(zone_radius, 1.0, zone_radius)
		_zone_wall.position = Vector3(zone_center.x, 30, zone_center.z)
	if _zone_next != null:
		_zone_next.scale = Vector3(zone_target_radius, 1.0, zone_target_radius)
		_zone_next.position = Vector3(zone_center.x, 0.4, zone_center.z)
	if not match_started and _plane_timer > 2.0:
		match_started = true
	_update_hud(delta)
	if Input.is_action_just_pressed("pause"):
		if _pause_panel.visible:
			_on_resume()
		else:
			_pause_panel.visible = true
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _force_all_parachutes() -> void:
	for node in get_tree().get_nodes_in_group("player"):
		if node.has_method("deploy_parachute") and bool(node.get("in_plane")):
			node.deploy_parachute()


func _update_hud(_delta: float) -> void:
	if _timer_label != null:
		_timer_label.text = "%d:%02d" % [int(match_time) / 60, int(match_time) % 60]
	if _alive_label != null:
		_alive_label.text = "Alive: %d" % alive_count()
	if _zone_label != null:
		if zone_shrinking:
			_zone_label.text = "Zone shrinking! Get inside!"
		else:
			_zone_label.text = "Zone shrinks in %ds (radius %dm)" % [int(zone_timer), int(zone_radius)]
	if local_player == null or not is_instance_valid(local_player):
		return
	if _health_label != null:
		_health_label.text = "Health %d" % int(local_player.get("health"))
	if _armour_label != null:
		_armour_label.text = "Shield %d" % int(local_player.get("armour"))
	if _ammo_label != null:
		var mag: Dictionary = local_player.get("mag_ammo")
		var reserve: Dictionary = local_player.get("reserve_ammo")
		var w: String = String(local_player.get("current_weapon"))
		_ammo_label.text = "Ammo %d / %d" % [int(mag.get(w, 0)), int(reserve.get(w, 0))]
	if _weapon_label != null:
		_weapon_label.text = WeaponsData.get_weapon(String(local_player.get("current_weapon")))["name"]
	if _grenade_label != null:
		_grenade_label.text = "Grenades: %d" % int(local_player.get("grenade_count"))
	if _team_label != null:
		var lines: Array[String] = []
		for node in get_tree().get_nodes_in_group("player"):
			if node is Node and bool(node.get("alive")):
				var nm: String = String(node.get("player_name")) if node.has_method("set_team") else String(node.get("bot_name"))
				var tm: int = int(node.get("team_id"))
				var tag: String = "Solo" if tm == 0 else ("Team A" if tm == 1 else "Team B")
				lines.append("%s [%s]" % [nm, tag])
		_team_label.text = "Players: " + ", ".join(lines)
	if _minimap != null and _minimap.has_method("set_world_data"):
		_minimap.set_world_data(zone_center, zone_radius, zone_target_radius, local_player)
