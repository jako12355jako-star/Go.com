extends Node
## Sfx autoload ("Sfx") — central sound manager.
##
## Every sound is looked up in res://assets/sfx/<event>.wav first.
## The WAVs shipped in phase 1 are PROCEDURAL PLACEHOLDERS
## (synthesised with a Python script, see assets/sfx/README_SFX.md)
## — they play and are wired to the right events, but they are NOT
## recorded / generated studio sounds. Phase 2 (assets/sfx/improve_sfx.py)
## re-synthesised the weak primaries at 44.1 kHz with layered bodies
## (gunshots, explosion, footsteps, reload, loops) and added
## plane_jump / bomb / water_ambience. NPC callouts are synthetic
## machine TTS (gTTS), regenerated in phase 2 after the phase-1 files
## were found to be silent. A separate assets pass can
## drop real generated WAVs over the same filenames and the game
## will use them automatically, with no code change.
## If a file is missing, the manager falls back to the procedural
## sounds in weapons.gd, or stays silent — the build never breaks
## over a missing asset.

const SFX_DIR := "res://assets/sfx/"

# event -> filename (all under assets/sfx/)
const SFX_FILES: Dictionary = {
	"water_splash": "water_splash.wav",
	"water_ambience": "water.wav",
	"plane_jump": "plane_jump.wav",
	"bomb": "bomb.wav",
	"wind": "wind_loop.wav",
	"crash": "crash.wav",
	"car_engine": "car_engine_loop.wav",
	"wheel_roll": "wheel_roll.wav",
	"brake": "brake_screech.wav",
	"speed": "speed_whoosh.wav",
	"gunshot_rifle": "gunshot_rifle.wav",
	"gunshot_pistol": "gunshot_pistol.wav",
	"gunshot_shotgun": "gunshot_shotgun.wav",
	"gunshot_smg": "gunshot_smg.wav",
	"rocket_launch": "rocket_launch.wav",
	"door": "door_open.wav",
	"footstep_walk": "footstep_walk.wav",
	"footstep_run": "footstep_run.wav",
	"ui_click": "ui_click.wav",
	"game_start": "game_start.wav",
	"parachute": "parachute_open.wav",
	"zone_warning": "zone_warning.wav",
	"teammate": "teammate_join.wav",
	"plane_engine": "plane_engine_loop.wav",
	"explosion": "explosion.wav",
	"reload": "reload.wav",
	"pickup": "pickup.wav",
	"landing_dust": "landing_dust.wav",
	"wheel_dust": "wheels_dust.wav",
	"callout_spotted": "npc_enemy_spotted.wav",
	"callout_retreat": "npc_cover_me.wav",
	"callout_reloading": "npc_reloading.wav",
	"callout_help": "npc_need_help.wav",
}

# Alternate filenames delivered by the assets pass for the same
# sound (e.g. gun_rifle.wav == gunshot_rifle.wav). The manager
# tries the primary name first, then these aliases.
const SFX_ALIASES: Dictionary = {
	"water_splash": ["water.wav"],
	"wind": ["wind.wav"],
	"brake": ["braking.wav"],
	"car_engine": ["car_engine.wav"],
	"door": ["door.wav"],
	"footstep_run": ["footsteps_run.wav"],
	"parachute": ["parachute.wav"],
	"plane_engine": ["plane_engine.wav"],
	"teammate": ["teammate_ping.wav"],
	"gunshot_rifle": ["gun_rifle.wav"],
	"gunshot_pistol": ["gun_pistol.wav"],
	"gunshot_shotgun": ["gun_shotgun.wav"],
	"gunshot_smg": ["gun_smg.wav"],
	"callout_spotted": ["callout_enemy_spotted.wav"],
	"callout_retreat": ["callout_falling_back.wav"],
	"callout_reloading": ["callout_reloading.wav"],
}

const LOOP_EVENTS: Array[String] = ["wind", "car_engine", "plane_engine", "wheel_roll", "water_ambience"]

var _cache: Dictionary = {}


func has_sfx(event: String) -> bool:
	if not SFX_FILES.has(event):
		return false
	return FileAccess.file_exists(SFX_DIR + String(SFX_FILES[event]))


func stream_for(event: String) -> AudioStream:
	if _cache.has(event):
		return _cache[event]
	if not SFX_FILES.has(event):
		return null
	var path: String = SFX_DIR + String(SFX_FILES[event])
	if not FileAccess.file_exists(path):
		# Try the alternate filenames for this event.
		var found: String = ""
		for alt in SFX_ALIASES.get(event, []):
			if FileAccess.file_exists(SFX_DIR + String(alt)):
				found = SFX_DIR + String(alt)
				break
		if found.is_empty():
			return null
		path = found
	var stream: AudioStream = load(path)
	if stream == null:
		return null
	if event in LOOP_EVENTS and stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.data.size() / 2) if wav.format == AudioStreamWAV.FORMAT_16_BITS else wav.data.size()
	_cache[event] = stream
	return stream


## One-shot 2D sound (UI, game start, zone warning, teammate).
func play_2d(event: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var stream: AudioStream = stream_for(event)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


## One-shot 3D sound at a world position.
func play_3d(event: String, pos: Vector3, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var stream: AudioStream = stream_for(event)
	if stream == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	var parent: Node = get_tree().current_scene
	if parent == null:
		parent = self
	parent.add_child(player)
	player.global_position = pos
	player.finished.connect(player.queue_free)
	player.play()


## Looping 3D sound (engine, wind). Caller owns the player and
## must free it (or call stop_loop on it) when done.
func play_loop_3d(event: String, parent: Node) -> AudioStreamPlayer3D:
	var stream: AudioStream = stream_for(event)
	if stream == null:
		return null
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	parent.add_child(player)
	player.play()
	return player


func play_loop_2d(event: String) -> AudioStreamPlayer:
	var stream: AudioStream = stream_for(event)
	if stream == null:
		return null
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.play()
	return player


func stop_loop(player: Node) -> void:
	if player != null and is_instance_valid(player):
		player.queue_free()


## Gunshot for a weapon: real WAV file if present, otherwise the
## procedural sound from weapons.gd (never silent).
func gunshot_stream(weapon_id: String) -> AudioStream:
	var stream: AudioStream = stream_for("gunshot_" + weapon_id)
	if stream != null:
		return stream
	return WeaponsData.create_shot_sound(weapon_id)


## Explosion: real WAV file if present, otherwise procedural.
func explosion_stream() -> AudioStream:
	var stream: AudioStream = stream_for("explosion")
	if stream != null:
		return stream
	return WeaponsData.create_explosion_sound()


## Dust / smoke particles. Uses assets/particles/dust.png as a
## billboard texture when it exists; otherwise a small sphere
## mesh with a translucent material (Godot default look).
static func create_dust_particles(amount: int, lifetime: float, color: Color, size: float = 0.25) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = false
	particles.explosiveness = 0.0
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 35.0
	particles.initial_velocity_min = 0.5
	particles.initial_velocity_max = 2.0
	particles.gravity = Vector3(0, 0.5, 0)
	particles.scale_amount_min = 0.5
	particles.scale_amount_max = 1.5
	var tex_path := "res://assets/particles/dust.png"
	if FileAccess.file_exists(tex_path):
		var quad := QuadMesh.new()
		quad.size = Vector2(size * 2.0, size * 2.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load(tex_path)
		mat.albedo_color = color
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		quad.material = mat
		particles.mesh = quad
	else:
		var sphere := SphereMesh.new()
		sphere.radius = size
		sphere.height = size * 2.0
		var mat2 := StandardMaterial3D.new()
		mat2.albedo_color = color
		mat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sphere.material = mat2
		particles.mesh = sphere
	return particles
