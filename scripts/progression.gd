extends Node
## Progression autoload ("Progression").
## Local-only XP / level / missions, saved to user://progress.cfg.
## Missions grant XP; level raises stats (damage, speed, jump,
## accuracy / less spread, stamina). No server, no purchases.

const SAVE_PATH := "user://progress.cfg"
const XP_PER_LEVEL := 100

# Mission id -> {title, xp, target, progress, done}
var missions: Dictionary = {
	"first_kill": {"title": "First elimination", "xp": 50, "target": 1, "progress": 0, "done": false},
	"loot_5": {"title": "Loot 5 items", "xp": 40, "target": 5, "progress": 0, "done": false},
	"survive_2min": {"title": "Survive 2 minutes", "xp": 40, "target": 1, "progress": 0, "done": false},
	"win_match": {"title": "Win a match", "xp": 100, "target": 1, "progress": 0, "done": false},
	"kill_3": {"title": "Eliminate 3 enemies in one match", "xp": 80, "target": 3, "progress": 0, "done": false},
}

var xp: int = 0
var level: int = 1
var total_kills: int = 0
var total_wins: int = 0
var matches_played: int = 0


func _ready() -> void:
	load_progress()


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	xp = int(cfg.get_value("progress", "xp", 0))
	level = int(cfg.get_value("progress", "level", 1))
	total_kills = int(cfg.get_value("progress", "total_kills", 0))
	total_wins = int(cfg.get_value("progress", "total_wins", 0))
	matches_played = int(cfg.get_value("progress", "matches_played", 0))
	for mission_id in missions.keys():
		var saved: Dictionary = cfg.get_value("missions", mission_id, {})
		if not saved.is_empty():
			missions[mission_id] = saved


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "xp", xp)
	cfg.set_value("progress", "level", level)
	cfg.set_value("progress", "total_kills", total_kills)
	cfg.set_value("progress", "total_wins", total_wins)
	cfg.set_value("progress", "matches_played", matches_played)
	for mission_id in missions.keys():
		cfg.set_value("missions", mission_id, missions[mission_id])
	cfg.save(SAVE_PATH)


func add_xp(amount: int) -> void:
	xp += amount
	var new_level: int = xp / XP_PER_LEVEL + 1
	if new_level > level:
		level = new_level
	save_progress()


func add_kill() -> void:
	total_kills += 1
	bump_mission("first_kill", 1)
	bump_mission("kill_3", 1)
	save_progress()


func add_loot() -> void:
	bump_mission("loot_5", 1)
	save_progress()


func add_survived_2min() -> void:
	bump_mission("survive_2min", 1)
	save_progress()


func add_win() -> void:
	total_wins += 1
	bump_mission("win_match", 1)
	add_xp(100)
	save_progress()


func bump_mission(mission_id: String, amount: int = 1) -> void:
	if not missions.has(mission_id):
		return
	var m: Dictionary = missions[mission_id]
	if bool(m.get("done", false)):
		return
	m["progress"] = int(m.get("progress", 0)) + amount
	if int(m["progress"]) >= int(m.get("target", 1)):
		m["done"] = true
		add_xp(int(m.get("xp", 0)))
	missions[mission_id] = m


# --- Stat modifiers from level (capped, so progression helps but
# --- does not make a high-level player invincible). ---
func damage_multiplier() -> float:
	return 1.0 + minf(0.20, float(level - 1) * 0.02)

func speed_multiplier() -> float:
	return 1.0 + minf(0.15, float(level - 1) * 0.015)

func jump_multiplier() -> float:
	return 1.0 + minf(0.15, float(level - 1) * 0.015)

func spread_multiplier() -> float:
	# Lower is better: higher level = tighter spread.
	return 1.0 - minf(0.25, float(level - 1) * 0.025)

func stamina_multiplier() -> float:
	return 1.0 + minf(0.30, float(level - 1) * 0.03)


func level_progress_text() -> String:
	return "Level %d — %d XP (%d XP to next level)" % [level, xp, level * XP_PER_LEVEL - xp]
