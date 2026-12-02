extends Node3D
class_name CinematicDirector
## Cinematic camera system + quality-scaled lighting / post tweaks.
##
## - Intro flyover: a slow sweep over Dust Valley at match start,
##   ending behind the local player in the plane, then a smooth
##   blend back to the player camera.
## - Kill camera: on a local-player kill, a brief slow-motion push-in
##   on the victim, then back to the player camera.
## - Death camera: on local-player death, a slow rising orbit around
##   the death spot, then back to the (spectator) player camera.
## - Trauma shake: `add_trauma()` feeds the cinematic camera while
##   it is driving the view; explosions also shake the player camera
##   through player.gd's own `add_shake` (see ExplosionFx).
## - Graphics: tunes the Map's WorldEnvironment + Sun per quality
##   (stronger bloom / exposure / fog scatter / colour grade on
##   Medium-High, glow off on Low; sun shadow distance + blur scale
##   with quality) and adds a cheap fullscreen vignette (Medium/High
##   only — one shader quad, no extra render pass).
##
## This node deliberately does NOT edit player.gd / world.gd /
## map.gd. Kill/death detection is done by polling the public
## `kills` / `alive` properties of the nodes in the "player" group,
## so no other file had to change. Public methods `play_kill_cam()`
## and `play_death_cam()` exist for future direct wiring.
##
## Degradation: headless runs (DisplayServer "headless") and mobile
## devices skip camera takeover entirely; Low quality disables the
## cinematics and the vignette; a `cinematics` key in
## user://settings.cfg (default true) toggles it off. Graphics
## tuning still applies in those cases (it is just Environment /
## light properties and is free on every platform).
## NOTE: the settings UI in main.gd does not expose the
## `cinematics` toggle yet (that file belongs to another
## specialist) — until it does, the toggle is a config-file key.

const STATE_IDLE := 0
const STATE_WAIT_PLAYER := 1
const STATE_INTRO := 2
const STATE_BLEND := 3
const STATE_KILL := 4
const STATE_DEATH := 5

const INTRO_DURATION := 7.0
const BLEND_DURATION := 1.2
const KILL_DURATION := 1.4
const KILL_SLOWMO_TIME := 0.7
const DEATH_DURATION := 3.5

var _cam: Camera3D = null
var _state: int = STATE_WAIT_PLAYER
var _state_time: float = 0.0
var _wait_time: float = 0.0
var _camera_enabled: bool = false
var _headless: bool = false
var _quality: String = "Medium"
var _local_player: Node = null
var _last_kills: int = 0
var _was_alive: bool = true
var _victim_pos: Vector3 = Vector3.ZERO
var _victim_valid: bool = false
var _death_pos: Vector3 = Vector3.ZERO
var _alive_seen: Dictionary = {}
var _trauma: float = 0.0
var _slowmo_active: bool = false
var _blend_from: Transform3D = Transform3D.IDENTITY


func _ready() -> void:
	add_to_group("cinematic")
	_headless = DisplayServer.get_name() == "headless"
	var settings: SettingsManager = SettingsManager.load_settings()
	_quality = settings.quality
	_camera_enabled = _cinematics_enabled() and _quality != "Low" and not _headless and not OS.has_feature("mobile")
	_apply_graphics()
	_build_vignette()
	if not _headless:
		_cam = Camera3D.new()
		_cam.name = "CinematicCamera"
		_cam.fov = 60.0
		_cam.current = false
		add_child(_cam)
	_state = STATE_WAIT_PLAYER if _camera_enabled else STATE_IDLE


## `cinematics` key in user://settings.cfg, default on. Read here
## (not via SettingsManager) so settings.gd needs no change.
func _cinematics_enabled() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SettingsManager.SAVE_PATH) == OK:
		return bool(cfg.get_value("settings", "cinematics", true))
	return true


func _process(delta: float) -> void:
	# Real (unscaled) delta: _process delta is already scaled by
	# Engine.time_scale during slow-mo, so divide it back out for
	# cinematic timing.
	var raw_delta: float = delta
	if Engine.time_scale > 0.01:
		raw_delta = delta / Engine.time_scale
	# Trauma decay + shake on the cinematic camera while it drives.
	_trauma = maxf(0.0, _trauma - raw_delta * 1.4)
	if _cam != null and _cam.current:
		var shake: float = _trauma * _trauma
		_cam.h_offset = randf_range(-1.0, 1.0) * shake * 0.4
		_cam.v_offset = randf_range(-1.0, 1.0) * shake * 0.3
	if _state == STATE_IDLE:
		return
	_state_time += raw_delta
	match _state:
		STATE_WAIT_PLAYER:
			_wait_time += raw_delta
			_local_player = _find_local_player()
			if _local_player != null:
				_last_kills = int(_local_player.get("kills"))
				_was_alive = bool(_local_player.get("alive"))
				_begin_intro()
			elif _wait_time > 20.0:
				_state = STATE_IDLE
		STATE_INTRO:
			_update_intro()
			if _state_time >= INTRO_DURATION:
				_begin_blend()
		STATE_BLEND:
			_update_blend()
			if _state_time >= BLEND_DURATION:
				_finish_blend()
		STATE_KILL:
			_update_kill()
			if _state_time >= KILL_SLOWMO_TIME and _slowmo_active:
				_restore_time_scale()
			if _state_time >= KILL_DURATION:
				_begin_blend()
		STATE_DEATH:
			_update_death()
			if _state_time >= DEATH_DURATION:
				_begin_blend()
	# Kill / death polling only while the player camera is driving.
	if _state == STATE_IDLE:
		_poll_events(raw_delta)


var _poll_accum: float = 0.0


func _poll_events(raw_delta: float) -> void:
	_poll_accum += raw_delta
	if _poll_accum < 0.25:
		return
	_poll_accum = 0.0
	if not _camera_enabled:
		return
	# Track every player's alive state; the one that just died
	# (and is not the local player) is the kill-cam victim.
	for node in get_tree().get_nodes_in_group("player"):
		if not (node is Node3D):
			continue
		var key: int = node.get_instance_id()
		var alive_now: bool = bool(node.get("alive"))
		if _alive_seen.has(key) and bool(_alive_seen[key]) and not alive_now:
			if node != _local_player:
				_victim_pos = (node as Node3D).global_position
				_victim_valid = true
		_alive_seen[key] = alive_now
	_local_player = _find_local_player()
	if _local_player == null:
		return
	var kills_now: int = int(_local_player.get("kills"))
	if kills_now > _last_kills:
		_last_kills = kills_now
		if _victim_valid:
			var dist: float = _local_player.global_position.distance_to(_victim_pos)
			if dist <= 120.0:
				play_kill_cam()
	elif kills_now < _last_kills:
		_last_kills = kills_now
	var alive: bool = bool(_local_player.get("alive"))
	if _was_alive and not alive:
		_was_alive = false
		play_death_cam(_local_player.global_position)
	elif alive:
		_was_alive = true


# --- Public triggers (also called by the internal poll) ---

func play_kill_cam() -> void:
	if not _camera_enabled or _cam == null or _state != STATE_IDLE:
		return
	if not _victim_valid:
		return
	_state = STATE_KILL
	_state_time = 0.0
	_cam.current = true
	_slowmo_active = true
	Engine.time_scale = 0.35


func play_death_cam(pos: Vector3) -> void:
	if not _camera_enabled or _cam == null or _state != STATE_IDLE:
		return
	_death_pos = pos
	_state = STATE_DEATH
	_state_time = 0.0
	_cam.current = true


## Trauma shake for the cinematic camera (0..1). ExplosionFx
## calls this when a blast goes off while this camera is active.
func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


# --- State helpers ---

func _find_local_player() -> Node:
	if _local_player != null and is_instance_valid(_local_player):
		return _local_player
	for node in get_tree().get_nodes_in_group("player"):
		if node.has_method("is_local_player") and bool(node.call("is_local_player")):
			_local_player = node
			return node
	return null


func _find_player_camera() -> Camera3D:
	var lp: Node = _find_local_player()
	if lp == null:
		return null
	return lp.find_child("Camera3D", true, false) as Camera3D


func _begin_intro() -> void:
	_state = STATE_INTRO
	_state_time = 0.0
	if _cam != null:
		_cam.current = true


func _update_intro() -> void:
	if _cam == null:
		return
	# Re-assert every frame: the player camera also flags itself
	# current when it spawns, and last-set wins.
	_cam.current = true
	var lp: Node = _find_local_player()
	# Keyframes: high over the north-west corner -> high over the
	# centre -> behind/above the player (who is in the plane).
	var a := Vector3(-190, 95, -190)
	var b := Vector3(0, 70, -130)
	var c := Vector3(0, 18, 30)
	var look := Vector3.ZERO
	if lp != null and lp is Node3D:
		var pp: Vector3 = (lp as Node3D).global_position
		c = pp + Vector3(0, 14, 28)
		look = pp
	var t: float = clampf(_state_time / INTRO_DURATION, 0.0, 1.0)
	var pos: Vector3
	if t < 0.5:
		var u: float = smoothstep(0.0, 1.0, t / 0.5)
		pos = a.lerp(b, u)
		look = Vector3(0, 0, 0).lerp(look, u)
	else:
		var u: float = smoothstep(0.0, 1.0, (t - 0.5) / 0.5)
		pos = b.lerp(c, u)
	_cam.global_position = pos
	_cam.look_at(look, Vector3.UP)


func _begin_blend() -> void:
	_restore_time_scale()
	_state = STATE_BLEND
	_state_time = 0.0
	if _cam != null:
		_blend_from = _cam.global_transform


func _update_blend() -> void:
	if _cam == null:
		return
	var target: Camera3D = _find_player_camera()
	if target == null:
		return
	var u: float = smoothstep(0.0, 1.0, clampf(_state_time / BLEND_DURATION, 0.0, 1.0))
	_cam.global_transform = _blend_from.interpolate_with(target.global_transform, u)


func _finish_blend() -> void:
	var target: Camera3D = _find_player_camera()
	if target != null:
		target.current = true
	if _cam != null:
		_cam.current = false
		_cam.h_offset = 0.0
		_cam.v_offset = 0.0
	_state = STATE_IDLE
	_state_time = 0.0


func _update_kill() -> void:
	if _cam == null:
		return
	_cam.current = true
	# Slow push-in on the victim from a low three-quarter angle.
	var u: float = clampf(_state_time / KILL_DURATION, 0.0, 1.0)
	var from: Vector3 = _victim_pos + Vector3(4.5, 3.5, 6.0)
	var to: Vector3 = _victim_pos + Vector3(2.5, 1.8, 3.5)
	_cam.global_position = from.lerp(to, smoothstep(0.0, 1.0, u))
	_cam.look_at(_victim_pos + Vector3(0, 1.0, 0), Vector3.UP)


func _update_death() -> void:
	if _cam == null:
		return
	_cam.current = true
	# Slow rising orbit around the death spot.
	var u: float = clampf(_state_time / DEATH_DURATION, 0.0, 1.0)
	var angle: float = u * PI * 0.9
	var radius: float = lerpf(6.0, 10.0, u)
	var height: float = lerpf(3.0, 14.0, u)
	var pos: Vector3 = _death_pos + Vector3(cos(angle) * radius, height, sin(angle) * radius)
	_cam.global_position = pos
	_cam.look_at(_death_pos + Vector3(0, 1.0, 0), Vector3.UP)


func _restore_time_scale() -> void:
	if _slowmo_active:
		Engine.time_scale = 1.0
		_slowmo_active = false


func _exit_tree() -> void:
	# Never leave the game stuck in slow motion if this node is
	# freed mid-kill-cam (scene change, quit to menu).
	_restore_time_scale()


# --- Graphics: quality-scaled Environment + Sun, cheap vignette ---

func _apply_graphics() -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	var map_node: Node = parent.get_node_or_null("Map")
	if map_node == null:
		return
	var env_node: WorldEnvironment = map_node.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node != null and env_node.environment != null:
		var env: Environment = env_node.environment
		match _quality:
			"Low":
				# Cheap: no glow, calmer fog, no colour grade.
				env.glow_enabled = false
				env.tonemap_exposure = 1.02
				env.fog_density = 0.0028
				env.fog_sun_scatter = 0.30
				env.adjustment_enabled = false
			"Medium":
				env.glow_enabled = true
				env.glow_bloom = 0.22
				env.glow_intensity = 0.8
				env.tonemap_exposure = 1.06
				env.fog_density = 0.0035
				env.fog_sun_scatter = 0.45
				env.adjustment_enabled = true
				env.adjustment_contrast = 1.04
				env.adjustment_saturation = 1.06
			"High":
				env.glow_enabled = true
				env.glow_bloom = 0.35
				env.glow_intensity = 0.9
				env.tonemap_exposure = 1.08
				env.fog_density = 0.004
				env.fog_sun_scatter = 0.5
				env.adjustment_enabled = true
				env.adjustment_contrast = 1.06
				env.adjustment_saturation = 1.08
	var sun: DirectionalLight3D = map_node.get_node_or_null("Sun") as DirectionalLight3D
	if sun != null:
		match _quality:
			"Low":
				# world.gd already disables sun shadows on Low;
				# keep the range short too in case it is re-enabled.
				sun.directional_shadow_max_distance = 160.0
				sun.shadow_blur = 0.0
			"Medium":
				sun.directional_shadow_max_distance = 220.0
				sun.shadow_blur = 0.5
			"High":
				sun.directional_shadow_max_distance = 300.0
				sun.shadow_blur = 1.0


## One fullscreen shader quad: darkens the frame corners. Cheap
## (a single CanvasLayer quad, no extra render pass) and only on
## Medium/High — never on Low, never headless.
func _build_vignette() -> void:
	if _quality == "Low" or _headless:
		return
	var layer := CanvasLayer.new()
	layer.name = "Vignette"
	layer.layer = 4 # Below the HUD (layer 5), above the 3D view.
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(1, 1, 1, 1)
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
void fragment() {
	vec2 uv = UV - vec2(0.5);
	float d = length(uv * vec2(1.3, 1.7));
	float vig = smoothstep(0.85, 0.45, d);
	COLOR = vec4(vec3(0.0), (1.0 - vig) * 0.30);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	rect.material = mat
	layer.add_child(rect)
