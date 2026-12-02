extends Node
class_name Mines
## Plantable mines — P5 (Wave 3, 2026-12-02). Original system.
##
## A mine is planted on the ground, arms after ARM_TIME, and is
## VISIBLE to its planter + their team (small marker) but HIDDEN
## to enemies until they come within SPOT_RADIUS — then it shows
## as a faint mound. It explodes on proximity (any enemy / bot /
## vehicle inside TRIGGER_RADIUS) or when shot / blasted.
## The explosion goes through P1's shared blast API:
##   ExplosionForce.apply_blast(host, pos, BLAST_RADIUS,
##   BLAST_FORCE, BLAST_DAMAGE, owner_id)
## so falloff + debris + knockback are exactly the grenade's
## physics (see explosion_force.gd). No double damage: mines
## never also call world.explode_grenade.
##
## IN-GAME WIRING (NOT done here): player.gd gains a plant
## action (grenade-count-style inventory slot `mine_count`) and
## world.gd / the HUD gain the team-marker draw; see
## docs/p5-interface.md §5. Until then: BUILT + STANDALONE-TESTED.

const ARM_TIME := 1.5          # seconds after planting before live
const TRIGGER_RADIUS := 2.5    # enemy inside this -> detonate
const SPOT_RADIUS := 4.0       # enemy inside this can SEE the mine
const BLAST_RADIUS := 6.0      # same as a rocket blast
const BLAST_FORCE := 16.0      # ExplosionForce.DEFAULT_FORCE
const BLAST_DAMAGE := 80.0
const MAX_MINES_PER_PLAYER := 5

var mines: Array = []   # Array[Dictionary] live mine records
var _next_id: int = 1


## Plant a mine. Returns the record, or {} when the per-player
## cap is hit. `team_id` 0 = solo (only the planter sees it).
func plant_mine(pos: Vector3, owner_id: int, team_id: int = 0) -> Dictionary:
	var owned: int = 0
	for m in mines:
		if int(m["owner_id"]) == owner_id and not bool(m["exploded"]):
			owned += 1
	if owned >= MAX_MINES_PER_PLAYER:
		return {}
	var rec: Dictionary = {
		"id": _next_id, "pos": pos, "owner_id": owner_id,
		"team_id": team_id, "age": 0.0, "armed": false,
		"exploded": false,
	}
	_next_id += 1
	mines.append(rec)
	return rec


## Age mines (arming). Call every physics frame.
func update(delta: float) -> void:
	for i in range(mines.size()):
		var m: Dictionary = mines[i]
		if bool(m["exploded"]):
			continue
		m["age"] = float(m["age"]) + delta
		if float(m["age"]) >= ARM_TIME:
			m["armed"] = true
		mines[i] = m


## Is this mine visible to a viewer? Planter + same team (team 0
## = solo, so only the planter) always see it. Enemies see it
## only within SPOT_RADIUS.
static func visible_to(mine: Dictionary, viewer_id: int, viewer_team: int, viewer_pos: Vector3) -> bool:
	if int(mine.get("owner_id", -1)) == viewer_id:
		return true
	var team: int = int(mine.get("team_id", 0))
	if team != 0 and team == viewer_team:
		return true
	var pos: Vector3 = mine.get("pos", Vector3.ZERO)
	return viewer_pos.distance_to(pos) <= SPOT_RADIUS


## Proximity check. `targets` is an Array of Dictionaries:
## {"pos": Vector3, "team_id": int, "owner_id": int,
##  "alive": bool, "is_vehicle": bool}. Returns the triggering
## target Dictionary, or {}. Friendly targets never trigger
## their own team's mines; the planter never triggers their own.
static func check_trigger(mine: Dictionary, targets: Array) -> Dictionary:
	if not bool(mine.get("armed", false)) or bool(mine.get("exploded", false)):
		return {}
	var pos: Vector3 = mine.get("pos", Vector3.ZERO)
	var owner: int = int(mine.get("owner_id", -1))
	var team: int = int(mine.get("team_id", 0))
	for t in targets:
		if not bool(t.get("alive", true)):
			continue
		if int(t.get("owner_id", -1)) == owner:
			continue
		if team != 0 and int(t.get("team_id", 0)) == team:
			continue
		var tpos: Vector3 = t.get("pos", Vector3.ZERO)
		if tpos.distance_to(pos) <= TRIGGER_RADIUS:
			return t
	return {}


## Detonate a mine through the shared blast API. Marks the
## record exploded, spawns debris, returns the apply_blast
## result Dictionary (players_hit / vehicles_hit / ...).
## `host` is any node inside the game tree.
func detonate(host: Node, mine_id: int) -> Dictionary:
	var empty: Dictionary = {"players_hit": 0, "vehicles_hit": 0, "breakables_hit": 0}
	for i in range(mines.size()):
		var m: Dictionary = mines[i]
		if int(m["id"]) == mine_id:
			if bool(m["exploded"]):
				return empty
			m["exploded"] = true
			mines[i] = m
			var pos: Vector3 = m["pos"]
			var owner: int = int(m["owner_id"])
			if host != null:
				ExplosionForce.spawn_debris(host, pos, 8, Color(0.4, 0.35, 0.25), 0.25, Vector3(0, 1, 0), 4.0)
				return ExplosionForce.apply_blast(host, pos, BLAST_RADIUS, BLAST_FORCE, BLAST_DAMAGE, owner)
			return empty
	return empty


## Spawn the visible mine node (dark disc + tiny antenna).
## Enemies see it only via visible_to(); the node itself is
## always in the world — the HUD/marker layer hides it, and
## the mesh is a low mound, not a flashing beacon.
func spawn_mine_node(parent: Node, rec: Dictionary) -> Node3D:
	var mine := Node3D.new()
	mine.name = "Mine%d" % int(rec.get("id", 0))
	mine.set_meta("mine_id", int(rec.get("id", 0)))
	mine.add_to_group("mine")
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.22
	cyl.bottom_radius = 0.28
	cyl.height = 0.08
	mesh.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.15, 0.12)
	mesh.material_override = mat
	mine.add_child(mesh)
	if parent != null:
		parent.add_child(mine)
	mine.global_position = rec.get("pos", Vector3.ZERO)
	return mine


func live_mine_count() -> int:
	var n: int = 0
	for m in mines:
		if not bool(m["exploded"]):
			n += 1
	return n


func get_state() -> Dictionary:
	return {"live_mines": live_mine_count(), "total_planted": _next_id - 1}
