extends Node
class_name BuryDig
## Bury + dig — Desert Storm (Physics Specialist P4, Wave 2, 2026-12-02).
##
## A player can bury a dropped/thrown weapon in the sand (a hidden
## stash, marked ONLY for the burying player on their minimap) and
## dig in the sand to retrieve it. Buried stashes persist for the
## match and register into the Loot Atlas.
##
## FLOW:
##   bury: begin_bury(player, weapon_id) -> 1.5 s channel ->
##     weapon leaves the player's inventory, a subtle sand mound
##     appears, the stash registers in the Loot Atlas as kind
##     "buried_stash" (buried=true, owner_id=peer id) and in the
##     local registry. Only the owner ever sees the marker.
##   dig:  begin_dig(player, pos) -> 1.2 s channel (sand
##     particles + digging pose hook + a visible dug hole) ->
##     if one of YOUR stashes is within 2.0 m, its weapon comes
##     back as a real pickup at the hole and the atlas record is
##     marked taken; otherwise the hole is just a hole.
##
## OWNER-ONLY VISIBILITY: the atlas itself enforces it —
## LootAtlas.find_nearby() never returns another player's buried
## stash — and get_owner_markers(viewer_id) only returns the
## caller's own stashes, so the minimap hook can never leak a
## stash to an enemy. The mound is deliberately subtle (sand
## coloured, no glow, no icon) so it does not give the stash away
## to someone standing next to it.
##
## SAND TEST: is_sand() mirrors player.gd `_on_sand()` exactly
## (river x 162..188, swamp x -175..-125 / z 100..140, roads
## x=-40, z=30, x=70) — and when the burying/digging player
## exposes `_on_sand()` (player.gd does), that is used instead,
## so the two can never drift apart. Bury/dig only work on sand.
##
## DIG ANIMATION (honest — API-READY, not yet animated):
## RigAnimator has NO pose_dig() yet (verified in
## scripts/rig_animator.gd: pose_throw / pose_climb / pose_drive /
## pose_swim / pose_parachute exist; pose_dig does not). BuryDig
## drives the pose through the guarded chain
##   player._anim_controller.on_dig(phase 0..1)
##     -> AnimationController._dispatch(_rig_animator, "pose_dig", [phase])
##     -> RigAnimator.pose_dig(phase)
## and both middle links are TO ADD (AN1b owns
## AnimationController.on_dig, AN3b owns RigAnimator.pose_dig —
## exact signatures in docs/air-bury-interface.md §4). Until they
## land, _drive_dig_pose() is a silent no-op and digging still
## works: channel + sand particles + visible hole + retrieval.
## BuryDig NEVER writes the rig directly (rig-spec.md §6:
## RigAnimator is the only writer of the bones).
##
## ATLAS: set_loot_atlas(atlas) with the world's shared LootAtlas
## instance (W3b owns that instance — see
## docs/air-bury-interface.md §4). The register call uses the
## EXISTING LootAtlas.register_stash() (verified in
## scripts/loot_atlas.gd) — no new atlas function is needed.
## Without an atlas, stashes still work locally (registry +
## markers); the atlas sync is the integration step, not a
## requirement for the mechanic.
##
## WIRING (honest): STANDALONE-TESTED (tests/test_air_bury.gd).
## NOT called by the game yet: player.gd needs a bury/dig input
## path (A2 owns the input action; see interface doc §4) and
## world.gd must add one BuryDig node + feed its markers to the
## minimap. Until then, nothing can be buried in a match.

## Channel durations (s).
const BURY_TIME := 1.5
const DIG_TIME := 1.2
## How close a dig must be to a stash to find it (m).
const DIG_RADIUS := 2.0
## Cap on stashes / holes per match (oldest hole freed first).
const MAX_STASHES := 64
const MAX_HOLES := 32

var _atlas: RefCounted = null
var _stashes: Array[Dictionary] = []
var _holes: Array[Node] = []
var _next_id: int = 1
var _action: Dictionary = {}
var _particle_timer: float = 0.0

signal bury_completed(stash_id: String, weapon_id: String)
signal dig_completed(found: bool, weapon_id: String, pos: Vector3)


func set_loot_atlas(atlas: RefCounted) -> void:
	_atlas = atlas


func get_loot_atlas() -> RefCounted:
	return _atlas


## Sand test, mirroring player.gd `_on_sand()` (same rects).
## `pos.y < 2.0` keeps it to ground level.
func is_sand(pos: Vector3) -> bool:
	if pos.y > 2.0:
		return false
	# River strip (east edge).
	if pos.x > 162.0 and pos.x < 188.0 and absf(pos.z) < 200.0:
		return false
	# Swamp.
	if pos.x > -175.0 and pos.x < -125.0 and pos.z > 100.0 and pos.z < 140.0:
		return false
	# Roads: N-S x=-40, E-W z=30, N-S x=70 (z -150..70).
	if absf(pos.x + 40.0) < 4.0:
		return false
	if absf(pos.z - 30.0) < 4.0:
		return false
	if absf(pos.x - 70.0) < 4.0 and pos.z > -150.0 and pos.z < 70.0:
		return false
	return true


## The player's own sand test when it exists (player.gd has
## `_on_sand()`); falls back to is_sand() above.
func _player_on_sand(player: Node) -> bool:
	if player != null and player.has_method("_on_sand"):
		return bool(player.call("_on_sand"))
	if player is Node3D:
		return is_sand((player as Node3D).global_position)
	return false


func is_busy() -> bool:
	return not _action.is_empty()


func stash_count() -> int:
	return _stashes.size()


func hole_count() -> int:
	return _holes.size()


## Start burying `weapon_id` (e.g. "rifle"). The weapon must be
## in the player's owned_weapons. Returns {ok, reason}.
## `owner_id` defaults to the player's multiplayer authority.
func begin_bury(player: Node, weapon_id: String, owner_id: int = -1) -> Dictionary:
	if is_busy():
		return {"ok": false, "reason": "busy"}
	if player == null or not (player is Node3D):
		return {"ok": false, "reason": "no_player"}
	if bool(player.get("alive")) == false:
		return {"ok": false, "reason": "dead"}
	if not _player_on_sand(player):
		return {"ok": false, "reason": "not_on_sand"}
	var owned: Array = player.get("owned_weapons")
	if owned == null or not owned.has(weapon_id):
		return {"ok": false, "reason": "weapon_not_owned"}
	var oid: int = owner_id
	if oid < 0:
		oid = player.get_multiplayer_authority()
	_action = {
		"kind": "bury", "player": player, "weapon_id": weapon_id,
		"owner_id": oid, "pos": (player as Node3D).global_position,
		"progress": 0.0, "duration": BURY_TIME,
	}
	_particle_timer = 0.0
	return {"ok": true, "reason": ""}


## Start digging at `pos` (world position, usually the player's
## feet). Returns {ok, reason}.
func begin_dig(player: Node, pos: Vector3) -> Dictionary:
	if is_busy():
		return {"ok": false, "reason": "busy"}
	if player == null or not (player is Node3D):
		return {"ok": false, "reason": "no_player"}
	if bool(player.get("alive")) == false:
		return {"ok": false, "reason": "dead"}
	if not is_sand(pos):
		return {"ok": false, "reason": "not_on_sand"}
	var oid: int = player.get_multiplayer_authority()
	_action = {
		"kind": "dig", "player": player, "weapon_id": "",
		"owner_id": oid, "pos": pos,
		"progress": 0.0, "duration": DIG_TIME,
	}
	_particle_timer = 0.0
	return {"ok": true, "reason": ""}


## Test / debug helper: finish the current channel immediately
## (same code path as a full channel, no timing skipped in the
## logic — only the wait). The game never calls this.
func complete_action_now() -> void:
	if _action.is_empty():
		return
	_action["progress"] = 1.0
	_finish_action()


func cancel_action() -> void:
	_action = {}


func _process(delta: float) -> void:
	if _action.is_empty():
		return
	var duration: float = float(_action.get("duration", 1.0))
	_action["progress"] = float(_action.get("progress", 0.0)) + delta / duration
	var progress: float = clampf(float(_action["progress"]), 0.0, 1.0)
	# Digging kicks up sand through the whole channel.
	if String(_action.get("kind", "")) == "dig":
		_drive_dig_pose(progress)
		_particle_timer -= delta
		if _particle_timer <= 0.0:
			_particle_timer = 0.15
			var host: Node = get_parent()
			if host == null:
				host = self
			ExplosionFx.spawn_dust_burst(host, Vector3(_action["pos"]) + Vector3(0, 0.2, 0), 6, Color(0.8, 0.7, 0.5, 0.7), 0.3)
	if progress >= 1.0:
		_finish_action()


## Dig pose hook (see header): guarded dispatch through the
## player's AnimationController. Silent no-op until AN1b adds
## AnimationController.on_dig(phase) and AN3b adds
## RigAnimator.pose_dig(phase) — digging works either way.
func _drive_dig_pose(phase: float) -> void:
	var player: Node = _action.get("player")
	if player == null or not is_instance_valid(player):
		return
	var controller: Node = player.get("_anim_controller")
	if controller == null or not is_instance_valid(controller):
		return
	if controller.has_method("on_dig"):
		controller.call("on_dig", phase)


func _finish_action() -> void:
	var kind: String = String(_action.get("kind", ""))
	if kind == "bury":
		_finish_bury()
	elif kind == "dig":
		_finish_dig()
	_action = {}


func _finish_bury() -> void:
	var player: Node = _action.get("player")
	var weapon_id: String = String(_action.get("weapon_id", ""))
	var owner_id: int = int(_action.get("owner_id", -1))
	var pos: Vector3 = _action.get("pos")
	if player == null or not is_instance_valid(player) or weapon_id == "":
		return
	# Take the weapon out of the inventory (guarded dynamic
	# access — player.gd owns the array; a cleaner
	# player.bury_current_weapon() is the owner-side alternative,
	# see docs/air-bury-interface.md §4).
	var owned: Array = player.get("owned_weapons")
	if owned != null and owned.has(weapon_id):
		owned.erase(weapon_id)
		player.set("owned_weapons", owned)
		if String(player.get("current_weapon")) == weapon_id and not owned.is_empty():
			if player.has_method("switch_weapon"):
				player.call("switch_weapon", String(owned[0]))
	# Subtle sand mound (no glow, no icon — hidden by design).
	var mound := MeshInstance3D.new()
	mound.name = "BuriedMound"
	var mound_mesh := SphereMesh.new()
	mound_mesh.radius = 0.45
	mound_mesh.height = 0.3
	mound.mesh = mound_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.58, 0.36)
	mound.material_override = mat
	mound.scale = Vector3(1.0, 0.35, 1.0)
	var host: Node = get_parent()
	if host == null:
		host = self
	host.add_child(mound)
	mound.global_position = Vector3(pos.x, 0.08, pos.z)
	var stash_id: String = "P4-%04d" % _next_id
	_next_id += 1
	# Register into the Loot Atlas (existing API — verified in
	# scripts/loot_atlas.gd: register_stash(kind, pos, contents,
	# opts) with buried=true + owner_id).
	var atlas_id: String = ""
	if _atlas != null and _atlas.has_method("register_stash"):
		atlas_id = String(_atlas.call("register_stash", "buried_stash", Vector3(pos.x, 0.0, pos.z),
			{"type": "weapon_" + weapon_id, "amount": 1},
			{"buried": true, "owner_id": owner_id, "label": "Buried " + weapon_id}))
	_stashes.append({
		"id": stash_id, "owner_id": owner_id, "weapon_id": weapon_id,
		"pos": Vector3(pos.x, 0.0, pos.z), "atlas_id": atlas_id,
		"mound": mound,
	})
	while _stashes.size() > MAX_STASHES:
		var old: Dictionary = _stashes.pop_front()
		_remove_stash_nodes(old)
	bury_completed.emit(stash_id, weapon_id)


func _finish_dig() -> void:
	var pos: Vector3 = _action.get("pos")
	var owner_id: int = int(_action.get("owner_id", -1))
	# The visible dug hole: dark disc + displaced sand rim.
	# It stays for the match (a dug hole is evidence, not loot).
	_spawn_hole(pos)
	var host: Node = get_parent()
	if host == null:
		host = self
	ExplosionFx.spawn_dust_burst(host, pos + Vector3(0, 0.3, 0), 12, Color(0.75, 0.62, 0.4, 0.8), 0.35)
	_play_3d("landing_dust", pos, -4.0)
	# Find one of MY stashes within DIG_RADIUS (never anyone
	# else's — owner-only visibility, same rule as the atlas).
	var found_idx: int = -1
	var found_dist: float = DIG_RADIUS
	for i in range(_stashes.size()):
		var stash: Dictionary = _stashes[i]
		if int(stash.get("owner_id", -1)) != owner_id:
			continue
		var d: float = (stash.get("pos") as Vector3).distance_to(pos)
		if d <= found_dist:
			found_dist = d
			found_idx = i
	if found_idx < 0:
		dig_completed.emit(false, "", pos)
		return
	var stash: Dictionary = _stashes[found_idx]
	_stashes.remove_at(found_idx)
	var weapon_id: String = String(stash.get("weapon_id", ""))
	_remove_stash_nodes(stash)
	# Mark taken in the atlas so it leaves find_nearby results.
	var atlas_id: String = String(stash.get("atlas_id", ""))
	if _atlas != null and atlas_id != "" and _atlas.has_method("mark_taken"):
		_atlas.call("mark_taken", atlas_id)
	# The weapon comes back as a REAL pickup at the hole.
	var pickup_script: GDScript = load("res://scripts/pickup.gd")
	if pickup_script != null:
		var pickup: Node3D = pickup_script.new()
		host.add_child(pickup)
		pickup.global_position = Vector3(pos.x, 0.6, pos.z)
		pickup.call("setup", "weapon_" + weapon_id, 30)
	dig_completed.emit(true, weapon_id, pos)


func _spawn_hole(pos: Vector3) -> void:
	var host: Node = get_parent()
	if host == null:
		host = self
	var hole := Node3D.new()
	hole.name = "DugHole"
	# Dark pit disc.
	var pit := MeshInstance3D.new()
	var pit_mesh := CylinderMesh.new()
	pit_mesh.top_radius = 0.45
	pit_mesh.bottom_radius = 0.4
	pit_mesh.height = 0.05
	pit.mesh = pit_mesh
	var pit_mat := StandardMaterial3D.new()
	pit_mat.albedo_color = Color(0.25, 0.18, 0.1)
	pit.material_override = pit_mat
	pit.position = Vector3(0, 0.03, 0)
	hole.add_child(pit)
	# Displaced sand rim (flattened torus-ish ring of 8 lumps).
	for i in range(8):
		var angle: float = TAU * float(i) / 8.0
		var lump := MeshInstance3D.new()
		var lump_mesh := SphereMesh.new()
		lump_mesh.radius = 0.14
		lump_mesh.height = 0.14
		lump.mesh = lump_mesh
		var lump_mat := StandardMaterial3D.new()
		lump_mat.albedo_color = Color(0.8, 0.66, 0.42)
		lump.material_override = lump_mat
		lump.scale = Vector3(1.0, 0.5, 1.0)
		lump.position = Vector3(cos(angle) * 0.5, 0.04, sin(angle) * 0.5)
		hole.add_child(lump)
	host.add_child(hole)
	hole.global_position = Vector3(pos.x, 0.0, pos.z)
	_holes.append(hole)
	while _holes.size() > MAX_HOLES:
		var old: Node = _holes.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func _remove_stash_nodes(stash: Dictionary) -> void:
	var mound: Node = stash.get("mound")
	if mound != null and is_instance_valid(mound):
		mound.queue_free()


## Owner-only minimap markers: {"pos", "label", "kind"} for the
## given viewer only. Anyone else gets an empty array — a buried
## stash is never drawn on another player's map.
func get_owner_markers(viewer_id: int) -> Array:
	var out: Array = []
	for stash in _stashes:
		if int(stash.get("owner_id", -1)) == viewer_id:
			out.append({
				"pos": stash.get("pos"),
				"label": "Buried " + String(stash.get("weapon_id", "")),
				"kind": "buried_stash",
			})
	return out


## All stashes (duplicated, read-only use — tests / debugging).
func all_stashes() -> Array:
	return _stashes.duplicate()


## Clear match state (new match / test reset). Atlas records are
## the atlas's own business — clear() there is W3b's call.
func clear_match() -> void:
	for stash in _stashes:
		_remove_stash_nodes(stash)
	_stashes.clear()
	for hole in _holes:
		if is_instance_valid(hole):
			hole.queue_free()
	_holes.clear()
	_action = {}
	_next_id = 1


func _play_3d(event: String, pos: Vector3, volume_db: float = 0.0) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var sfx: Node = tree.root.get_node_or_null("Sfx")
	if sfx != null and sfx.has_method("play_3d"):
		sfx.call("play_3d", event, pos, volume_db)
