extends Node3D
class_name DynamicLights
## Shared dynamic lights for Battle Royale "Desert Storm" (Godot 4.7.2).
##
## Pooled, auto-releasing OmniLight3D / SpotLight3D helpers so
## muzzle flashes, explosions and fires ACTUALLY illuminate their
## surroundings — and so a firefight can never leak lights. Every
## light here is created once, reused from a bounded pool, and
## returned to the pool (hidden, energy 0) when its lifetime ends.
## If a pool is exhausted the OLDEST light of that kind is stolen
## and restarted — the total light count is therefore capped at
## pool size no matter how much shooting / exploding happens.
## No dynamic light here ever casts shadows (shadow_enabled is
## always false): shadow-casting is the sun's job only, and a
## dozen shadow maps would kill a mid-range phone.
##
## Two ways to use it:
##   (a) One-line static calls from anywhere — weapons, grenades,
##       vehicles, explosions — no node lookup needed:
##         DynamicLights.flash_muzzle(pos, dir)
##         DynamicLights.flash_explosion(pos, size)
##         DynamicLights.light_fire(pos)
##       The statics find (or lazily create) the one DynamicLights
##       instance in the scene. Prefer wiring the node in (below)
##       so the pools live under World and the night poll runs.
##   (b) A wired node, which additionally runs the night poll:
##       every 0.4 s it reads DayNightCycle darkness and switches
##       vehicle headlights + the local player's torch on/off.
##
## Existing lights this file does NOT replace (other files own
## them, do not touch): player.gd's own MuzzleLight (per-player,
## tied to its muzzle mesh), ExplosionFx's blast light, and
## vehicle.gd's damage smoke. New callers should use the APIs
## below instead of spawning yet another ad-hoc OmniLight3D.
##
## ---- WIRING (for the integration specialist) ------------------
## In scenes/world.tscn, add ONE node as a child of World, AFTER
## the Map node (order among siblings does not matter for this one):
##   [node name="DynamicLights" type="Node3D" parent="."]
##   script = ExtResource("dynamic_lights")  # res://scripts/dynamic_lights.gd
## That single node is enough: the night poll (headlights/torch)
## starts by itself, and the static one-line APIs find it through
## the "dynamic_lights" group. No other scene change is needed.
## The one-line call sites below DO need adding by the integration
## specialist (this file must not edit weapons.gd / vehicle.gd /
## player.gd / grenade.gd itself) — see CALL LINES at the end.
##
## ---- QUALITY SCALING ------------------------------------------
##   Low:    muzzle pool 3, explosion pool 2, fire lights DISABLED
##           (light_fire() returns null — fire is particles-only),
##           1 centre headlight spot per driven vehicle, torch on.
##   Medium: muzzle 6, explosion 4, fire 3, 2 headlight spots, torch.
##   High:   muzzle 10, explosion 6, fire 5, 2 wider headlight
##           spots, torch.
## Night stays playable on every quality: the torch and at least
## one headlight are never disabled by the quality setting — only
## the *extra* lights are cut.
##
## ---- KNOWN GEOMETRY FLAG (vehicle specialist, please confirm) --
## vehicle.gd mounts its headlight BOXES at (±0.6, 0.6, +2.12) and
## calls the wheels at z = +1.35 the "front" wheels, i.e. the car
## MODEL faces +Z — but the same file drives the car toward
## -basis.z (forward = -Z). So either the model faces backwards
## relative to its motion, or "forward" is flipped in vehicle.gd.
## The headlight spots below are mounted ON the existing boxes and
## point +Z, i.e. consistent with the model's own geometry. If the
## vehicle specialist confirms the car really travels nose-first
## toward -Z, the fix is one constant: HEADLIGHT_LOCAL_DIR /
## the mount z-sign in _create_vehicle_headlights() — do not
## rework this file, just flip that side. Flagged here and in the
## P2 report so it is not silently baked in as correct.
##
## Original work only — no art, code or values copied from any
## commercial game. The claimed "Meta license" is unverified and
## is not relied on for anything here.

const HEADLIGHT_LOCAL_DIR := Vector3(0.0, 0.0, 1.0) # see flag above
const HEADLIGHT_MOUNT_Z := 2.15 # matches vehicle.gd's headlight boxes (z = 2.12)
const HEADLIGHT_MOUNT_Y := 0.6
const HEADLIGHT_MOUNT_X := 0.6
const NIGHT_POLL_INTERVAL := 0.4
const DARKNESS_ON_THRESHOLD := 0.45

var _quality: String = "Medium"
var _muzzle_pool: Array[OmniLight3D] = []
var _explosion_pool: Array[OmniLight3D] = []
var _fire_pool: Array[OmniLight3D] = []
# Active one-shot lights: {light, kind, elapsed, total, base_energy}.
var _active: Array[Dictionary] = []
# Burning fire lights: {light, remaining (-1 = until stop_fire),
# base_energy, phase}.
var _fires: Array[Dictionary] = []
var _night_timer: float = 0.0
var _day_night: Node = null

static var _instance: DynamicLights = null


static func _ensure_instance() -> DynamicLights:
	if _instance != null and is_instance_valid(_instance):
		return _instance
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null:
		for node in tree.get_nodes_in_group("dynamic_lights"):
			if node is DynamicLights:
				_instance = node as DynamicLights
				return _instance
		var inst := DynamicLights.new()
		inst.name = "DynamicLights"
		if tree.current_scene != null:
			tree.current_scene.add_child(inst)
		elif tree.root != null:
			tree.root.add_child(inst)
		_instance = inst
		# _ready() may not have run yet (e.g. a static call during
		# a SceneTree script's _initialize, before the first
		# frame): register + build the pools eagerly so the very
		# first flash_muzzle() already has lights. _ready()
		# rebuilds the pools with the real quality when it runs.
		inst.add_to_group("dynamic_lights")
		inst._build_pools()
		return inst
	return null


func _ready() -> void:
	add_to_group("dynamic_lights")
	if _instance == null or not is_instance_valid(_instance):
		_instance = self
	_quality = SettingsManager.load_settings().quality
	_build_pools()


func _exit_tree() -> void:
	if _instance == self:
		_instance = null


# --- Static one-line APIs (the ones other systems call) ---

## Muzzle flash light: brief warm point light at the muzzle.
## `dir` is the firing direction — reserved for a future
## directional flash; the omni light does not need it, but
## callers already have the direction, so keep passing it.
## `scale`: WeaponsData muzzle_scale (pistol 0.8, rifle 1.0,
## shotgun 1.6, rocket 2.2).
static func flash_muzzle(pos: Vector3, dir: Vector3 = Vector3.ZERO, scale: float = 1.0) -> void:
	var inst: DynamicLights = _ensure_instance()
	if inst != null:
		inst._flash_muzzle(pos, dir, scale)


## Explosion flash light: big warm light, range/energy scale
## with the blast. `size` is the blast radius in metres
## (grenade ~4, rocket ~6, car ~10).
static func flash_explosion(pos: Vector3, size: float = 1.0) -> void:
	var inst: DynamicLights = _ensure_instance()
	if inst != null:
		inst._flash_explosion(pos, size)


## Persistent flickering fire light (burning wreck, campfire,
## barrel fire). Returns the pooled OmniLight3D so the caller
## can stop it early with stop_fire(); returns null on Low
## quality (fire is particles-only there) or if the pools are
## not built yet. `duration` <= 0 means "until stop_fire()".
## Auto-releases after `duration` seconds when > 0.
static func light_fire(pos: Vector3, duration: float = 8.0, scale: float = 1.0) -> OmniLight3D:
	var inst: DynamicLights = _ensure_instance()
	if inst == null:
		return null
	return inst._light_fire(pos, duration, scale)


## Stop a fire light early (returned by light_fire). Safe to
## call with null or with a light that already expired.
static func stop_fire(light: OmniLight3D) -> void:
	var inst: DynamicLights = _ensure_instance()
	if inst != null:
		inst._stop_fire(light)


## Headlight rig for a vehicle (creates it if missing).
## Returns the SpotLight3D array ([L, R] on Medium/High,
## [Centre] on Low). Idempotent: calling twice returns the
## same lights, it never adds a second rig.
static func create_vehicle_headlights(vehicle: Node3D) -> Array:
	var inst: DynamicLights = _ensure_instance()
	if inst == null:
		return []
	return inst._create_vehicle_headlights(vehicle)


## Switch a vehicle's headlights on/off (creates the rig first
## if it does not exist yet).
static func set_vehicle_headlights(vehicle: Node3D, enabled: bool) -> void:
	var inst: DynamicLights = _ensure_instance()
	if inst != null:
		inst._set_vehicle_headlights(vehicle, enabled)


## Torch / flashlight for a player (creates it if missing).
## Mounts on the player's CameraPivot when one exists (so the
## beam follows aim pitch), else on the player root. Returns
## the SpotLight3D. Idempotent.
static func create_player_torch(player: Node3D) -> SpotLight3D:
	var inst: DynamicLights = _ensure_instance()
	if inst == null:
		return null
	return inst._create_player_torch(player)


## Switch a player's torch on/off (creates it first if needed).
static func set_player_torch(player: Node3D, enabled: bool) -> void:
	var inst: DynamicLights = _ensure_instance()
	if inst != null:
		inst._set_player_torch(player, enabled)


## True when the DayNightCycle (if wired) says it is dark
## enough for headlights / torch. False when no DayNight node
## exists yet (daytime default — lights stay off).
static func is_dark() -> bool:
	var inst: DynamicLights = _ensure_instance()
	if inst == null:
		return false
	return inst.get_darkness() > DARKNESS_ON_THRESHOLD


static func get_darkness_static() -> float:
	var inst: DynamicLights = _ensure_instance()
	if inst == null:
		return 0.0
	return inst.get_darkness()


# --- Instance API ---

func get_darkness() -> float:
	var dn: Node = _find_day_night()
	if dn != null and dn.has_method("get_darkness"):
		return float(dn.call("get_darkness"))
	return 0.0


func get_active_light_count() -> int:
	return _active.size() + _fires.size()


func get_pool_sizes() -> Dictionary:
	return {
		"muzzle": _muzzle_pool.size(),
		"explosion": _explosion_pool.size(),
		"fire": _fire_pool.size(),
		"active": _active.size(),
		"fires": _fires.size(),
	}


func set_quality(quality: String) -> void:
	_quality = quality
	_release_all()
	_build_pools()


func _process(delta: float) -> void:
	# One-shot decay.
	for i in range(_active.size() - 1, -1, -1):
		var entry: Dictionary = _active[i]
		entry["elapsed"] = float(entry["elapsed"]) + delta
		var light: OmniLight3D = entry["light"] as OmniLight3D
		if light == null or not is_instance_valid(light):
			_active.remove_at(i)
			continue
		var frac: float = clampf(float(entry["elapsed"]) / float(entry["total"]), 0.0, 1.0)
		if frac >= 1.0:
			_release_light(light)
			_active.remove_at(i)
		else:
			# Fast falloff: bright for the first third, then gone.
			light.light_energy = float(entry["base_energy"]) * (1.0 - frac * frac)
	# Fire flicker + duration.
	for i in range(_fires.size() - 1, -1, -1):
		var entry: Dictionary = _fires[i]
		var light: OmniLight3D = entry["light"] as OmniLight3D
		if light == null or not is_instance_valid(light):
			_fires.remove_at(i)
			continue
		var remaining: float = float(entry["remaining"])
		if remaining > 0.0:
			remaining -= delta
			entry["remaining"] = remaining
			if remaining <= 0.0:
				_stop_fire(light)
				continue
		# Flicker: two slow sines beating against each other, plus
		# a fast shimmer — reads as flame, never as a strobe.
		var t: float = Time.get_ticks_msec() / 1000.0
		var phase: float = float(entry["phase"])
		var flicker: float = 0.82 + 0.10 * sin(t * 11.0 + phase) * sin(t * 5.7 + phase * 2.0) + 0.08 * sin(t * 23.0 + phase * 3.0)
		light.light_energy = float(entry["base_energy"]) * flicker
		light.omni_range = float(entry["base_range"]) * (0.94 + 0.06 * sin(t * 7.0 + phase))
	# Night poll (throttled — headlight/torch state changes at
	# most ~3x per second, and only when darkness actually flips).
	_night_timer += delta
	if _night_timer >= NIGHT_POLL_INTERVAL:
		_night_timer = 0.0
		_update_night_lights()


# --- Pools ---

func _pool_counts() -> Dictionary:
	match _quality:
		"Low":
			return {"muzzle": 3, "explosion": 2, "fire": 0}
		"High":
			return {"muzzle": 10, "explosion": 6, "fire": 5}
	return {"muzzle": 6, "explosion": 4, "fire": 3}


func _build_pools() -> void:
	for light in _muzzle_pool + _explosion_pool + _fire_pool:
		if is_instance_valid(light):
			light.queue_free()
	_muzzle_pool.clear()
	_explosion_pool.clear()
	_fire_pool.clear()
	_active.clear()
	_fires.clear()
	var counts: Dictionary = _pool_counts()
	for i in range(int(counts["muzzle"])):
		_muzzle_pool.append(_make_pooled_omni("MuzzlePoolLight"))
	for i in range(int(counts["explosion"])):
		_explosion_pool.append(_make_pooled_omni("ExplosionPoolLight"))
	for i in range(int(counts["fire"])):
		_fire_pool.append(_make_pooled_omni("FirePoolLight"))


func _make_pooled_omni(light_name: String) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = light_name
	light.shadow_enabled = false # dynamic lights never cast shadows
	light.light_energy = 0.0
	light.omni_range = 6.0
	light.omni_attenuation = 1.2
	light.visible = false
	add_child(light)
	return light


func _acquire(pool: Array, kind: String) -> OmniLight3D:
	for light in pool:
		if not _is_in_use(light):
			return light
	# Pool exhausted: steal the oldest active light of this kind
	# and restart it — bounded count, no leak, no runtime alloc.
	var oldest_idx: int = -1
	var oldest_elapsed: float = -1.0
	for i in range(_active.size()):
		if String(_active[i]["kind"]) == kind and float(_active[i]["elapsed"]) > oldest_elapsed:
			oldest_elapsed = float(_active[i]["elapsed"])
			oldest_idx = i
	if oldest_idx >= 0:
		var stolen: OmniLight3D = _active[oldest_idx]["light"] as OmniLight3D
		_active.remove_at(oldest_idx)
		return stolen
	if kind == "fire":
		for i in range(_fires.size()):
			var stolen_fire: OmniLight3D = _fires[i]["light"] as OmniLight3D
			_fires.remove_at(i)
			return stolen_fire
	return null


func _is_in_use(light: OmniLight3D) -> bool:
	for entry in _active:
		if entry["light"] == light:
			return true
	for entry in _fires:
		if entry["light"] == light:
			return true
	return false


func _release_light(light: OmniLight3D) -> void:
	if light != null and is_instance_valid(light):
		light.light_energy = 0.0
		light.visible = false


func _release_all() -> void:
	for entry in _active:
		_release_light(entry["light"] as OmniLight3D)
	for entry in _fires:
		_release_light(entry["light"] as OmniLight3D)
	_active.clear()
	_fires.clear()


# --- One-shot implementations ---

func _flash_muzzle(pos: Vector3, _dir: Vector3, scale: float) -> void:
	var light: OmniLight3D = _acquire(_muzzle_pool, "muzzle")
	if light == null:
		return
	var s: float = clampf(scale, 0.5, 2.5)
	light.global_position = pos
	light.light_color = Color(1.0, 0.75, 0.35)
	light.light_energy = 3.5 * s
	light.omni_range = clampf(6.0 * s, 4.0, 14.0)
	light.omni_attenuation = 1.2
	light.visible = true
	_active.append({"light": light, "kind": "muzzle", "elapsed": 0.0, "total": 0.07, "base_energy": 3.5 * s})


func _flash_explosion(pos: Vector3, size: float) -> void:
	var light: OmniLight3D = _acquire(_explosion_pool, "explosion")
	if light == null:
		return
	var range_m: float = clampf(size * 2.5, 8.0, 30.0)
	light.global_position = pos + Vector3(0.0, 1.0, 0.0)
	light.light_color = Color(1.0, 0.60, 0.25)
	light.light_energy = 6.0
	light.omni_range = range_m
	light.omni_attenuation = 1.0
	light.visible = true
	_active.append({"light": light, "kind": "explosion", "elapsed": 0.0, "total": 0.4, "base_energy": 6.0})


func _light_fire(pos: Vector3, duration: float, scale: float) -> OmniLight3D:
	if _fire_pool.is_empty():
		return null # Low quality: fire is particles-only.
	var light: OmniLight3D = _acquire(_fire_pool, "fire")
	if light == null:
		return null
	var s: float = clampf(scale, 0.5, 2.0)
	light.global_position = pos + Vector3(0.0, 0.8, 0.0)
	light.light_color = Color(1.0, 0.55, 0.20)
	light.light_energy = 2.2 * s
	light.omni_range = 9.0 * s
	light.omni_attenuation = 1.0
	light.visible = true
	_fires.append({
		"light": light,
		"remaining": duration if duration > 0.0 else -1.0,
		"base_energy": 2.2 * s,
		"base_range": 9.0 * s,
		"phase": randf() * TAU,
	})
	return light


func _stop_fire(light: OmniLight3D) -> void:
	if light == null:
		return
	for i in range(_fires.size() - 1, -1, -1):
		if _fires[i]["light"] == light:
			_fires.remove_at(i)
	_release_light(light)


# --- Headlights / torch rigs ---

func _make_spot(spot_name: String, angle_deg: float, range_m: float, energy: float, color: Color) -> SpotLight3D:
	var spot := SpotLight3D.new()
	spot.name = spot_name
	spot.shadow_enabled = false
	spot.spot_angle = angle_deg
	spot.spot_range = range_m
	spot.spot_attenuation = 1.0
	spot.light_color = color
	spot.light_energy = 0.0
	spot.visible = false
	return spot


func _create_vehicle_headlights(vehicle: Node3D) -> Array:
	var existing: Array = _find_vehicle_headlights(vehicle)
	if not existing.is_empty():
		return existing
	var spots: Array = []
	if _quality == "Low":
		var centre := _make_spot("HeadlightCentre", 40.0, 26.0, 3.0, Color(1.0, 0.95, 0.80))
		centre.position = Vector3(0.0, HEADLIGHT_MOUNT_Y, HEADLIGHT_MOUNT_Z)
		centre.rotation_degrees = Vector3(0.0, 180.0, 0.0) if HEADLIGHT_LOCAL_DIR.z > 0.0 else Vector3.ZERO
		vehicle.add_child(centre)
		spots.append(centre)
	else:
		var range_m: float = 36.0 if _quality == "High" else 30.0
		for side in [-1.0, 1.0]:
			var tag: String = "HeadlightL" if side < 0.0 else "HeadlightR"
			var spot := _make_spot(tag, 35.0, range_m, 3.0, Color(1.0, 0.95, 0.80))
			spot.position = Vector3(side * HEADLIGHT_MOUNT_X, HEADLIGHT_MOUNT_Y, HEADLIGHT_MOUNT_Z)
			spot.rotation_degrees = Vector3(0.0, 180.0, 0.0) if HEADLIGHT_LOCAL_DIR.z > 0.0 else Vector3.ZERO
			vehicle.add_child(spot)
			spots.append(spot)
	return spots


func _find_vehicle_headlights(vehicle: Node3D) -> Array:
	var found: Array = []
	for spot_name in ["HeadlightL", "HeadlightR", "HeadlightCentre"]:
		var spot := vehicle.find_child(spot_name, false, false) as SpotLight3D
		if spot != null:
			found.append(spot)
	return found


func _set_vehicle_headlights(vehicle: Node3D, enabled: bool) -> void:
	var spots: Array = _find_vehicle_headlights(vehicle)
	if spots.is_empty():
		spots = _create_vehicle_headlights(vehicle)
	for spot in spots:
		(spot as SpotLight3D).visible = enabled
		(spot as SpotLight3D).light_energy = 3.0 if enabled else 0.0


func _create_player_torch(player: Node3D) -> SpotLight3D:
	var existing := player.find_child("Torch", true, false) as SpotLight3D
	if existing != null:
		return existing
	var pivot := player.find_child("CameraPivot", true, false) as Node3D
	var parent: Node3D = pivot if pivot != null else player
	var torch := SpotLight3D.new()
	torch.name = "Torch"
	torch.shadow_enabled = false
	torch.spot_angle = 30.0
	torch.spot_range = 20.0
	torch.spot_attenuation = 0.9
	torch.light_color = Color(1.0, 0.95, 0.85)
	torch.light_energy = 0.0
	torch.visible = false
	# SpotLight3D shines along its -Z, which is the camera's
	# forward when mounted on the CameraPivot (no rotation).
	torch.position = Vector3(0.0, 0.1, 0.2) if pivot != null else Vector3(0.0, 1.6, 0.3)
	parent.add_child(torch)
	return torch


func _set_player_torch(player: Node3D, enabled: bool) -> void:
	var torch: SpotLight3D = _create_player_torch(player)
	torch.visible = enabled
	torch.light_energy = 2.5 if enabled else 0.0


# --- Night detection trigger ---

func _find_day_night() -> Node:
	if _day_night != null and is_instance_valid(_day_night):
		return _day_night
	if not is_inside_tree():
		return null
	if get_tree() == null:
		return null
	for node in get_tree().get_nodes_in_group("day_night"):
		_day_night = node
		return node
	return null


func _update_night_lights() -> void:
	if not is_inside_tree():
		return
	var dn: Node = _find_day_night()
	if dn == null or not dn.has_method("get_darkness"):
		return
	var on: bool = float(dn.call("get_darkness")) > DARKNESS_ON_THRESHOLD
	# Vehicles: headlights only while actually driven — a parked
	# empty car sits dark, like a real one.
	for node in get_tree().get_nodes_in_group("vehicle"):
		if not (node is Node3D):
			continue
		var vehicle := node as Node3D
		var driver: Variant = vehicle.get("driver")
		if driver == null:
			_set_vehicle_headlights(vehicle, false)
		else:
			_set_vehicle_headlights(vehicle, on)
	# Players: torch on the LOCAL player only. Remote players /
	# bots get no torch (16 spotlights would swamp a phone; their
	# position is already readable from name tags / muzzle fire).
	for node in get_tree().get_nodes_in_group("player"):
		if not (node is Node3D):
			continue
		if node.has_method("is_local_player") and bool(node.call("is_local_player")):
			_set_player_torch(node as Node3D, on)


## ---- CALL LINES (integration specialist: add these, one line
## ---- each, in the files named — this file must not edit them) --
## weapons / shooting — player.gd _shoot(), right after the
## existing _muzzle_light block (the player's own muzzle light
## stays; this one lights the WORLD around the muzzle, so walls
## and enemies catch the flash):
##   DynamicLights.flash_muzzle(_muzzle.global_position, -_camera.global_transform.basis.z, float(w.get("muzzle_scale", 1.0)))
##   (bots: same call in bot.gd where it fires, with the bot's
##   muzzle position / aim direction.)
## explosions — grenade.gd explode() and vehicle.gd _explode(),
## next to the existing ExplosionFx / _spawn_explosion_fx call
## (ExplosionFx keeps its own light; this is the shared helper
## for any NEW blast site, e.g. grenade upgrade, barrel):
##   DynamicLights.flash_explosion(global_position, 6.0)
##   (use the blast radius: grenade 4.0, rocket 6.0, car 10.0)
## fire — any burning wreck / barrel / campfire spawn:
##   var fire_light: OmniLight3D = DynamicLights.light_fire(global_position, 8.0)
##   DynamicLights.stop_fire(fire_light)   # when the fire goes out
##   (returns null on Low quality — null-check before storing it.)
## headlights / torch — NO call lines needed: the wired
## DynamicLights node polls DayNightCycle itself (see _update_
## night_lights above) and rigs every driven vehicle + the local
## player automatically. Manual override, if ever wanted:
##   DynamicLights.set_vehicle_headlights(vehicle, true)
##   DynamicLights.set_player_torch(player, true)
