extends Node
## NpcLearning autoload ("NpcLearning") — adaptive NPC profiles.
##
## LOCAL ONLY, per device, LAN only. No data leaves the device.
## After each match the game records the REAL player's patterns
## into user://npc_profiles.cfg and recomputes simple adaptive
## weights (behaviour-tree style, NOT a neural net):
##   - rush vs camp: if the player rushes a lot, bots hold angles
##     and wait instead of wandering into the open.
##   - sniping from hills / long range: bots use cover and flank
##     instead of running straight at the shooter.
##   - hiding spots: positions where the player stayed hidden are
##     remembered, so bots check those spots next match.
##   - accuracy at range: if the player hits well at long range,
##     bots keep more distance and strafe more.
##   - low-health behaviour: bots retreat and take cover when hurt,
##     more so if the player punishes wounded bots.
##
## Voice: NPCs use SCRIPTED callout sounds only (see bot.gd).
## Learning from a player's LIVE microphone audio is NOT
## implemented and must never be done by secret recording — only
## explicit in-game voice commands the player chooses to send,
## with clear consent, could ever feed NPC speech (Phase 3).

const SAVE_PATH := "user://npc_profiles.cfg"

# Counters learned from the player's previous matches.
var matches_played: int = 0
var rush_count: int = 0
var camp_count: int = 0
var snipe_kills: int = 0 # Player kills at > 60 m.
var close_kills: int = 0 # Player kills at <= 60 m.
var player_deaths: int = 0
var player_wins: int = 0
var hide_spots: Array = [] # Array[Vector3], max 10, most recent first.

# Adaptive weights, 0.0 .. 1.0 (recomputed after every match).
var aim_skill: float = 0.15
var hold_angle: float = 0.3
var flank: float = 0.3
var use_cover: float = 0.3
var aggression: float = 0.5
var retreat_health: float = 25.0 # Retreat when HP falls below this.


func _ready() -> void:
	load_profile()


func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	matches_played = int(cfg.get_value("profile", "matches_played", 0))
	rush_count = int(cfg.get_value("profile", "rush_count", 0))
	camp_count = int(cfg.get_value("profile", "camp_count", 0))
	snipe_kills = int(cfg.get_value("profile", "snipe_kills", 0))
	close_kills = int(cfg.get_value("profile", "close_kills", 0))
	player_deaths = int(cfg.get_value("profile", "player_deaths", 0))
	player_wins = int(cfg.get_value("profile", "player_wins", 0))
	aim_skill = float(cfg.get_value("weights", "aim_skill", 0.15))
	hold_angle = float(cfg.get_value("weights", "hold_angle", 0.3))
	flank = float(cfg.get_value("weights", "flank", 0.3))
	use_cover = float(cfg.get_value("weights", "use_cover", 0.3))
	aggression = float(cfg.get_value("weights", "aggression", 0.5))
	retreat_health = float(cfg.get_value("weights", "retreat_health", 25.0))
	var spots: Array = cfg.get_value("profile", "hide_spots", [])
	hide_spots = spots


func save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "matches_played", matches_played)
	cfg.set_value("profile", "rush_count", rush_count)
	cfg.set_value("profile", "camp_count", camp_count)
	cfg.set_value("profile", "snipe_kills", snipe_kills)
	cfg.set_value("profile", "close_kills", close_kills)
	cfg.set_value("profile", "player_deaths", player_deaths)
	cfg.set_value("profile", "player_wins", player_wins)
	cfg.set_value("profile", "hide_spots", hide_spots)
	cfg.set_value("weights", "aim_skill", aim_skill)
	cfg.set_value("weights", "hold_angle", hold_angle)
	cfg.set_value("weights", "flank", flank)
	cfg.set_value("weights", "use_cover", use_cover)
	cfg.set_value("weights", "aggression", aggression)
	cfg.set_value("weights", "retreat_health", retreat_health)
	cfg.save(SAVE_PATH)


func record_event(event_type: String, data: Dictionary = {}) -> void:
	match event_type:
		"player_kill":
			var distance: float = float(data.get("distance", 0.0))
			if distance > 60.0:
				snipe_kills += 1
			else:
				close_kills += 1
		"player_death":
			player_deaths += 1
		"player_rushed":
			rush_count += 1
		"player_camped":
			camp_count += 1
		"player_hid":
			var pos: Vector3 = data.get("position", Vector3.ZERO)
			# Remember the spot (dedupe near-duplicates, keep 10).
			var is_new: bool = true
			for spot in hide_spots:
				if (spot as Vector3).distance_to(pos) < 15.0:
					is_new = false
					break
			if is_new:
				hide_spots.push_front(pos)
				while hide_spots.size() > 10:
					hide_spots.pop_back()
		"match_end":
			matches_played += 1
			if bool(data.get("won", false)):
				player_wins += 1
			adapt_after_match()
	save_profile()


## Recompute the weights from the counters. Called after a match.
func adapt_after_match() -> void:
	var total: int = maxi(rush_count + camp_count, 1)
	# Player rushes -> bots hold angles and wait.
	hold_angle = clampf(0.2 + 0.6 * float(rush_count) / float(total), 0.0, 1.0)
	# Player snipes -> bots flank and use cover.
	var kill_total: int = maxi(snipe_kills + close_kills, 1)
	flank = clampf(0.2 + 0.6 * float(snipe_kills) / float(kill_total), 0.0, 1.0)
	use_cover = clampf(0.25 + 0.55 * float(snipe_kills) / float(kill_total), 0.0, 1.0)
	# Aim improves slowly with every match played (capped).
	aim_skill = clampf(0.15 + float(matches_played) * 0.03, 0.0, 0.6)
	# Aggression drops if the player keeps winning; rises if the
	# player keeps dying (bots press a struggling player).
	if matches_played > 0:
		aggression = clampf(0.5 + 0.2 * float(player_deaths - player_wins) / float(matches_played), 0.2, 0.9)
	# Retreat earlier if the player finishes wounded bots often.
	retreat_health = 25.0 + 15.0 * clampf(float(close_kills) / float(kill_total), 0.0, 1.0)
	save_profile()


## Per-bot weights: global learned weights + a per-bot personality
## jitter, so bots do not all behave identically. One bot may be a
## camper, another a flanker. Also returns a remembered hiding spot
## for this bot to check first (bots hunt where the player hides).
func weights_for_bot(bot_index: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9000 + bot_index * 137 + matches_played
	var check_spot: Vector3 = Vector3.ZERO
	if not hide_spots.is_empty():
		check_spot = hide_spots[bot_index % hide_spots.size()]
	return {
		"aim_skill": clampf(aim_skill + rng.randf_range(-0.1, 0.1), 0.0, 0.8),
		"hold_angle": clampf(hold_angle + rng.randf_range(-0.15, 0.15), 0.0, 1.0),
		"flank": clampf(flank + rng.randf_range(-0.15, 0.15), 0.0, 1.0),
		"use_cover": clampf(use_cover + rng.randf_range(-0.15, 0.15), 0.0, 1.0),
		"aggression": clampf(aggression + rng.randf_range(-0.2, 0.2), 0.1, 1.0),
		"retreat_health": retreat_health + rng.randf_range(-5.0, 5.0),
		"check_spot": check_spot,
	}


func reset_profile() -> void:
	matches_played = 0
	rush_count = 0
	camp_count = 0
	snipe_kills = 0
	close_kills = 0
	player_deaths = 0
	player_wins = 0
	hide_spots = []
	aim_skill = 0.15
	hold_angle = 0.3
	flank = 0.3
	use_cover = 0.3
	aggression = 0.5
	retreat_health = 25.0
	save_profile()


func summary_text() -> String:
	return "NPC learning: %d matches, aim %.0f%%, hold-angle %.0f%%, flank %.0f%%, cover %.0f%%, %d hide spots remembered (local only)." % [
		matches_played, aim_skill * 100.0, hold_angle * 100.0, flank * 100.0, use_cover * 100.0, hide_spots.size()]
