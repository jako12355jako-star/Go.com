extends RefCounted
class_name WeaponsData
## Original weapon definitions + procedural (synthesised) shot sounds.
## No recorded / copyrighted audio is used anywhere.
##
## Feel fields (all per weapon, tuned for punchy Battlefield / CoD /
## PUBG-style gunfeel with original code only):
##   recoil_kick      pitch kick per shot (radians, applied to the
##                      camera as a recovering offset, not a permanent
##                      pitch climb, so sustained fire climbs then
##                      settles back)
##   recoil_yaw       random yaw jitter per shot (radians, +/-)
##   recoil_recovery  rate the recoil offset springs back (per sec)
##   bloom_per_shot   spread added per shot while firing
##   bloom_max        spread cap from sustained fire
##   bloom_recovery   spread bled off per second when not firing
##   muzzle_scale     muzzle-flash mesh / light size multiplier
##   tracer_width     tracer box thickness (m)
##   tracer_lifetime  how long a tracer stays visible (s)
## Existing keys (name/damage/fire_rate/mag/reload_time/range/
## spread/auto/pellets/pitch/loud) are unchanged so world.gd and
## loot keep working exactly as before.

const WEAPONS: Dictionary = {
	"rifle": {
		"name": "Desert Rifle", "damage": 25.0, "fire_rate": 0.12,
		"mag": 30, "reload_time": 1.8, "range": 120.0, "spread": 0.015,
		"auto": true, "pellets": 1, "pitch": 1.0, "loud": 0.9,
		"recoil_kick": 0.016, "recoil_yaw": 0.004, "recoil_recovery": 5.0,
		"bloom_per_shot": 0.0035, "bloom_max": 0.030, "bloom_recovery": 0.055,
		"muzzle_scale": 1.0, "tracer_width": 0.03, "tracer_lifetime": 0.08,
	},
	"pistol": {
		"name": "Sidearm Pistol", "damage": 15.0, "fire_rate": 0.30,
		"mag": 12, "reload_time": 1.2, "range": 60.0, "spread": 0.02,
		"auto": false, "pellets": 1, "pitch": 1.4, "loud": 0.6,
		"recoil_kick": 0.011, "recoil_yaw": 0.003, "recoil_recovery": 7.0,
		"bloom_per_shot": 0.002, "bloom_max": 0.012, "bloom_recovery": 0.07,
		"muzzle_scale": 0.8, "tracer_width": 0.025, "tracer_lifetime": 0.07,
	},
	"shotgun": {
		"name": "Scatter Shotgun", "damage": 8.0, "fire_rate": 0.90,
		"mag": 6, "reload_time": 2.4, "range": 35.0, "spread": 0.06,
		"auto": false, "pellets": 6, "pitch": 0.7, "loud": 1.0,
		"recoil_kick": 0.050, "recoil_yaw": 0.012, "recoil_recovery": 3.0,
		"bloom_per_shot": 0.012, "bloom_max": 0.050, "bloom_recovery": 0.04,
		"muzzle_scale": 1.6, "tracer_width": 0.04, "tracer_lifetime": 0.07,
	},
	"rocket": {
		"name": "Rocket Launcher", "damage": 80.0, "fire_rate": 1.6,
		"mag": 1, "reload_time": 2.5, "range": 150.0, "spread": 0.01,
		"auto": false, "pellets": 1, "pitch": 0.5, "loud": 1.0,
		"recoil_kick": 0.065, "recoil_yaw": 0.008, "recoil_recovery": 2.0,
		"bloom_per_shot": 0.020, "bloom_max": 0.020, "bloom_recovery": 0.02,
		"muzzle_scale": 2.2, "tracer_width": 0.06, "tracer_lifetime": 0.14,
	},
	"smg": {
		"name": "Storm SMG", "damage": 16.0, "fire_rate": 0.08,
		"mag": 32, "reload_time": 1.5, "range": 70.0, "spread": 0.03,
		"auto": true, "pellets": 1, "pitch": 1.7, "loud": 0.7,
		"recoil_kick": 0.008, "recoil_yaw": 0.003, "recoil_recovery": 7.5,
		"bloom_per_shot": 0.0025, "bloom_max": 0.025, "bloom_recovery": 0.08,
		"muzzle_scale": 0.7, "tracer_width": 0.025, "tracer_lifetime": 0.06,
	},
	# INT3b — new families from WeaponForge FAMILY_BASE (same
	# values, so forge variants and base stats agree). Models:
	# assets/models/weapons/weapon_sniper.glb / weapon_lmg.glb
	# (3DAssets.dev Mega Weapon Pack, CC0, decimated — see
	# docs/attribution-int3.md). Sniper: highest penetration.
	"sniper": {
		"name": "Dune Sniper", "damage": 90.0, "fire_rate": 1.4,
		"mag": 5, "reload_time": 2.8, "range": 260.0, "spread": 0.002,
		"auto": false, "pellets": 1, "pitch": 0.8, "loud": 1.0,
		"recoil_kick": 0.060, "recoil_yaw": 0.010, "recoil_recovery": 2.5,
		"bloom_per_shot": 0.020, "bloom_max": 0.020, "bloom_recovery": 0.02,
		"muzzle_scale": 1.8, "tracer_width": 0.05, "tracer_lifetime": 0.12,
	},
	"lmg": {
		"name": "Sandstorm LMG", "damage": 22.0, "fire_rate": 0.10,
		"mag": 75, "reload_time": 3.4, "range": 110.0, "spread": 0.025,
		"auto": true, "pellets": 1, "pitch": 0.9, "loud": 0.95,
		"recoil_kick": 0.020, "recoil_yaw": 0.005, "recoil_recovery": 4.5,
		"bloom_per_shot": 0.004, "bloom_max": 0.035, "bloom_recovery": 0.05,
		"muzzle_scale": 1.1, "tracer_width": 0.03, "tracer_lifetime": 0.08,
	},
}

const WEAPON_ORDER: Array[String] = ["rifle", "pistol", "shotgun", "smg", "rocket", "sniper", "lmg"]


## INT3b — BALLISTICS / PENETRATION (see scripts/ballistics.gd
## for the raycast that uses this table). Penetration power per
## family; the material rules live in Ballistics.MATERIALS.
## Sniper 90 punches 0.3 m concrete; rifle 40 takes wood but not
## concrete; shotgun 0 never penetrates; rocket 0 detonates on
## contact instead (missile, not a bullet).
const PENETRATION_POWER: Dictionary = {
	"rifle": 40.0, "sniper": 90.0, "lmg": 55.0, "smg": 25.0,
	"pistol": 15.0, "shotgun": 0.0, "rocket": 0.0,
}

## INT3b — real GLB per family (decimated CC0 imports).
## Legacy paths (assets/models/weapon_*.glb) hold identical
## copies so ModelLoader.load_weapon() keeps working; the
## canonical files live here. Grenade has no gun model — its
## GLB is the thrown grenade (grenade.gd still builds its own
## procedural grenade; wiring the GLB in is a follow-up).
const MODEL_GLB: Dictionary = {
	"rifle": "res://assets/models/weapons/weapon_rifle.glb",
	"pistol": "res://assets/models/weapons/weapon_pistol.glb",
	"shotgun": "res://assets/models/weapons/weapon_shotgun.glb",
	"smg": "res://assets/models/weapons/weapon_smg.glb",
	"rocket": "res://assets/models/weapons/weapon_rocket.glb",
	"sniper": "res://assets/models/weapons/weapon_sniper.glb",
	"lmg": "res://assets/models/weapons/weapon_lmg.glb",
	"grenade": "res://assets/models/weapons/weapon_grenade.glb",
}


## INT3b — Megascans PBR sets wanted for weapons (data only;
## INT2 owns the imports under res://assets/textures/megascans/;
## the player/gun path applies them when the sets land — same
## no-duplicate rule as vehicle.gd). Wanted: gunmetal_blued
## (receivers/barrels), polymer_black (grips/stocks),
## walnut_wood (wood furniture), brass (casings/ammo).
const MEGASCANS_WEAPON_MATS: Dictionary = {
	"metal": "gunmetal_blued",
	"polymer": "polymer_black",
	"wood": "walnut_wood",
	"brass": "brass",
}


static func penetration_power(weapon_id: String) -> float:
	return float(PENETRATION_POWER.get(weapon_id, 0.0))


static func model_glb(weapon_id: String) -> String:
	return String(MODEL_GLB.get(weapon_id, MODEL_GLB["rifle"]))


static func get_weapon(weapon_id: String) -> Dictionary:
	if WEAPONS.has(weapon_id):
		return WEAPONS[weapon_id]
	return WEAPONS["rifle"]


static func weapon_ids() -> Array[String]:
	return WEAPON_ORDER.duplicate()


## One feel value with a safe default, so a weapon dict missing a
## feel key (e.g. from an old save / mod) never breaks shooting.
static func feel(weapon_id: String, key: String, default: float) -> float:
	var w: Dictionary = get_weapon(weapon_id)
	return float(w.get(key, default))


## ----------------------------------------------------------------
## ATTACHMENTS (AN2b gunsmith) — applying a loadout to a weapon.
## The catalogue + stat maths live in scripts/attachments.gd
## (Attachments.apply_deltas); this section is the WeaponsData
## front door to it. The INT3b BALLISTICS / PENETRATION section
## below is NOT touched by this change.
## ----------------------------------------------------------------

## Base weapon dict + a gunsmith loadout ({slot: attachment_id})
## -> a NEW dict with every attachment applied. Damage is never
## changed (spec §4.1). See Attachments.apply_deltas for the
## clamps and the extra keys ("zoom", "ads_mult", "move_mult",
## "range_raw", "attachments").
static func with_attachments(weapon_id: String, loadout: Dictionary) -> Dictionary:
	return Attachments.apply_deltas(get_weapon(weapon_id), loadout)


## Aim zoom multiplier for a weapon + loadout (1.0 = no scope).
static func zoom_for(weapon_id: String, loadout: Dictionary) -> float:
	return float(with_attachments(weapon_id, loadout).get("zoom", 1.0))


## Aim FOV in degrees for a weapon + loadout. Unscoped aim is
## 50 deg (player.gd); a scope divides it by its zoom
## (4x -> 12.5 deg, 8x -> 6.25 deg).
static func aim_fov_for(weapon_id: String, loadout: Dictionary) -> float:
	return Attachments.aim_fov_for(loadout)


## Mount a loadout's visible parts on a weapon node (e.g. the
## player's Rig/Gun node). Old parts are removed first.
## Returns the attachment ids that got a visible part.
static func mount_attachments(gun_node: Node3D, loadout: Dictionary) -> Array:
	return Gunsmith.mount_parts(gun_node, loadout)


## Remove every mounted part from a weapon node.
static func unmount_attachments(gun_node: Node3D) -> void:
	Gunsmith.unmount_from(gun_node)


## Procedural shot sound: a short decaying noise burst, different
## duration / pitch per weapon. Generated at runtime, no audio files.
## The RNG is re-seeded randomly per shot so repeated fire does not
## sound like the exact same sample looping.
static func create_shot_sound(weapon_id: String) -> AudioStreamWAV:
	var w: Dictionary = get_weapon(weapon_id)
	var pitch: float = float(w.get("pitch", 1.0))
	var loud: float = float(w.get("loud", 0.8))
	# Longer, lower burst for shotgun; short sharp crack for SMG.
	var duration: float = clampf(0.16 / pitch, 0.06, 0.25)
	var mix_rate: int = 22050
	var frames: int = int(mix_rate * duration)
	var data := PackedByteArray()
	data.resize(frames)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var prev: float = 0.0
	for i in range(frames):
		var t: float = float(i) / float(frames)
		var noise: float = rng.randf_range(-1.0, 1.0)
		# Simple low-pass + exponential decay so it sounds like a bang,
		# not white noise.
		prev = prev * 0.55 + noise * 0.45
		var sample: float = prev * (1.0 - t) * (1.0 - t) * loud
		data[i] = int(clampf(sample * 0.5 + 0.5, 0.0, 1.0) * 255.0)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = data
	return stream


## Shared explosion presentation (rockets + grenades): forwards to
## ExplosionFx so every blast in the game uses the same flash /
## light / fire / smoke / debris / shockwave / sound / shake.
## player.gd's `_spawn_explosion_fx` is the same composition written
## out inline (that file belongs to another specialist); new callers
## should use this instead of duplicating it.
static func spawn_explosion_fx(parent: Node, pos: Vector3, radius: float, use_bomb: bool) -> void:
	ExplosionFx.spawn_explosion(parent, pos, radius, use_bomb)


## Procedural explosion sound: low rumble burst.
static func create_explosion_sound() -> AudioStreamWAV:
	var mix_rate: int = 22050
	var frames: int = int(mix_rate * 0.7)
	var data := PackedByteArray()
	data.resize(frames)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var prev: float = 0.0
	for i in range(frames):
		var t: float = float(i) / float(frames)
		var noise: float = rng.randf_range(-1.0, 1.0)
		prev = prev * 0.85 + noise * 0.15
		var sample: float = prev * (1.0 - t)
		data[i] = int(clampf(sample * 0.5 + 0.5, 0.0, 1.0) * 255.0)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = data
	return stream


## Procedural deep bomb boom (fallback only): longer and lower than
## create_explosion_sound — a heavy low-passed rumble with a slow
## tail. Used only if assets/sfx/bomb.wav is missing; the real
## game plays bomb.wav through Sfx.play_3d("bomb", ...).
static func create_bomb_sound() -> AudioStreamWAV:
	var mix_rate: int = 22050
	var frames: int = int(mix_rate * 1.4)
	var data := PackedByteArray()
	data.resize(frames)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var prev: float = 0.0
	var prev2: float = 0.0
	for i in range(frames):
		var t: float = float(i) / float(frames)
		var noise: float = rng.randf_range(-1.0, 1.0)
		# Two-pole low-pass: much darker than the grenade explosion.
		prev = prev * 0.92 + noise * 0.08
		prev2 = prev2 * 0.92 + prev * 0.08
		var sample: float = prev2 * (1.0 - t * 0.85) * 1.4
		data[i] = int(clampf(sample * 0.5 + 0.5, 0.0, 1.0) * 255.0)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = data
	return stream
