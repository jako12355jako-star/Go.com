extends Node3D
## P4 air + bury/dig smoke test (headless only, not part of the game).
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale
##        res://tests/test_air_bury.tscn --quit-after 600
## Checks, in order:
##   (a) supply balloon: HP 60, 3 rifle hits (25) pop it, the loot
##       crate falls on its drogue at ~5.7 m/s terminal, lands with
##       dust, and spawns 3 real pickups.
##   (b) parachute damage: clean descent 4.5 m/s / steer 5.0 m/s
##       (== player.gd:932/:934); 1 puncture -> 9.0 / 1.75 m/s and
##       18.0 landing damage at 9.0 m/s; heavy hit tears a 2nd
##       hole; 3 punctures -> canopy destroyed -> freefall.
##   (c) plane damage: HP 300, stages intact -> smoking (hp<=200)
##       -> burning (hp<=100) -> destroyed (hp 0); on_destroyed()
##       auto-ejects players aboard (drop window or stragglers);
##       crash dive accelerates down and lands (y == 1.0).
##   (d) bury/dig: bury on sand registers a stash + atlas record
##       (owner-only marker); dig on a river pos fails; dig at the
##       stash retrieves the weapon as a real pickup and marks the
##       atlas record taken; an empty dig only leaves a hole.
## Prints PASS/FAIL lines; quits itself at the end.
## HONEST SCOPE: (b) measures ParachuteDamage state (the class the
## player.gd hook will apply) — the player.gd hook itself is NOT
## wired yet (see docs/air-bury-interface.md §2), so no live
## player fall speed is claimed here.

const PlayerScript := preload("res://scripts/player.gd")

var _frame: int = 0
var _phase: int = 0
var _player: Node = null
var _balloon: Node = null
var _crate: RigidBody3D = null
var _crate_y0: float = 0.0
var _crate_terminal_measured: float = 0.0
var _crate_landed_pos: Vector3 = Vector3.ZERO
var _crate_loot_count: int = -1
var _bury_dig: Node = null
var _atlas: RefCounted = null
var _owner_id: int = 1
var _stash_pos: Vector3 = Vector3.ZERO
var _rifle_pickups_before_dig: int = 0
var _results: Array[String] = []


func _ready() -> void:
	# Flat ground so the player stands on a floor.
	var ground := StaticBody3D.new()
	ground.name = "TestGround"
	ground.collision_layer = 1
	ground.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(200, 1, 200)
	col.shape = shape
	col.position = Vector3(0, -0.5, 0)
	ground.add_child(col)
	add_child(ground)
	# The moving player (real player.gd — proves the bury/dig
	# calls work against the real inventory + sand test).
	_player = PlayerScript.new()
	_player.name = "TestPlayer"
	add_child(_player)
	_player.global_position = Vector3(0, 1.0, 0)
	_owner_id = _player.get_multiplayer_authority()
	# Balloon low (y=12) so the crate lands fast in the test;
	# production altitude is 60 m (CRUISE_ALTITUDE).
	_balloon = SupplyBalloon.new()
	_balloon.name = "TestBalloon"
	add_child(_balloon)
	_balloon.setup(Vector3(0, 12, 0))
	_balloon.popped_signal.connect(_on_balloon_popped)
	_balloon.crate_landed_signal.connect(_on_crate_landed)
	# Bury/dig manager + a real atlas instance.
	_atlas = LootAtlas.new()
	_bury_dig = BuryDig.new()
	_bury_dig.name = "TestBuryDig"
	add_child(_bury_dig)
	_bury_dig.set_loot_atlas(_atlas)
	print("[AIR-BURY-TEST] setup done; balloon hp=%.1f player_authority=%d" % [float(_balloon.get("hp")), _owner_id])


func _on_balloon_popped(_balloon_node: Node) -> void:
	_crate = _balloon.get_crate()
	if _crate != null:
		_crate_y0 = _crate.global_position.y


func _on_crate_landed(pos: Vector3, loot_count: int) -> void:
	_crate_landed_pos = pos
	_crate_loot_count = loot_count


func _physics_process(_delta: float) -> void:
	_frame += 1
	match _phase:
		0:
			# (a) balloon: HP + drift check, then shoot it down.
			if _frame == 30:
				var hp0: float = float(_balloon.get("hp"))
				var drifted: float = _balloon.global_position.distance_to(Vector3(0, 12, 0))
				print("[AIR-BURY-TEST] (a) balloon: hp0=%.1f drifted=%.2f m pos=%s" % [hp0, drifted, str(_balloon.global_position)])
				if hp0 == 60.0:
					_results.append("PASS balloon hp: 60.0")
				else:
					_results.append("FAIL balloon hp: %.1f (expected 60.0)" % hp0)
				if drifted > 0.5:
					_results.append("PASS balloon drift: moved %.2f m in 30 frames" % drifted)
				else:
					_results.append("FAIL balloon drift: moved %.2f m (expected >0.5)" % drifted)
				var r1: Dictionary = _balloon.take_damage(25.0, 1, Vector3.ZERO)
				var r2: Dictionary = _balloon.take_damage(25.0, 1, Vector3.ZERO)
				print("[AIR-BURY-TEST] (a) after 2 rifle hits: %s then %s" % [str(r1), str(r2)])
				if float(r1.get("hp", -1.0)) == 35.0 and float(r2.get("hp", -1.0)) == 10.0:
					_results.append("PASS balloon damage: 25+25 -> hp 35.0 -> 10.0")
				else:
					_results.append("FAIL balloon damage: %s / %s" % [str(r1), str(r2)])
				var r3: Dictionary = _balloon.take_damage(25.0, 1, Vector3.ZERO)
				print("[AIR-BURY-TEST] (a) 3rd hit: %s crate=%s" % [str(r3), str(_crate)])
				if bool(r3.get("popped", false)) and _crate != null:
					_results.append("PASS balloon pop: 3rd rifle hit (25) popped it, crate spawned")
				else:
					_results.append("FAIL balloon pop: %s crate=%s" % [str(r3), str(_crate)])
				_phase = 1
		1:
			# (a) crate fall: measure terminal velocity mid-fall,
			# then wait for the landing signal.
			# Drogue terminal velocity: v(t) = 5.72*(1-e^-0.6t),
			# so at 2.25 s after the pop (frame ~165) |vy| ~= 4.2
			# and the crate is still ~2.3 m up (it lands ~2.8 s
			# after the pop). Measure there, not earlier.
			if _crate != null and is_instance_valid(_crate) and _crate_terminal_measured == 0.0 and _frame >= 165:
				_crate_terminal_measured = absf(_crate.linear_velocity.y)
				print("[AIR-BURY-TEST] (a) crate fall: y=%.2f vy=%.2f m/s (drogue terminal ~5.7)" % [_crate.global_position.y, _crate.linear_velocity.y])
				if _crate_terminal_measured > 4.0 and _crate_terminal_measured < 7.5:
					_results.append("PASS crate drogue: terminal |vy|=%.2f m/s (expected 4.0..7.5)" % _crate_terminal_measured)
				else:
					_results.append("FAIL crate drogue: |vy|=%.2f m/s (expected 4.0..7.5)" % _crate_terminal_measured)
			if _crate_loot_count >= 0:
				# Balloon frees itself on landing; count pickups
				# from the group instead (they live in the world).
				var world_pickups: int = 0
				for p in get_tree().get_nodes_in_group("pickup"):
					if p is Node3D and (p as Node3D).global_position.distance_to(_crate_landed_pos) < 4.0:
						world_pickups += 1
				print("[AIR-BURY-TEST] (a) crate landed: pos=%s loot=%d pickups_near=%d crate_frozen=%s" % [str(_crate_landed_pos), _crate_loot_count, world_pickups, str(_crate.freeze if _crate != null and is_instance_valid(_crate) else false)])
				if _crate_loot_count == 3 and world_pickups == 3:
					_results.append("PASS crate loot: landed, 3 real pickups spawned near the crate")
				else:
					_results.append("FAIL crate loot: loot=%d pickups_near=%d (expected 3/3)" % [_crate_loot_count, world_pickups])
				if _crate != null and is_instance_valid(_crate) and _crate.freeze:
					_results.append("PASS crate landed: frozen on the ground at y=%.2f" % _crate.global_position.y)
				else:
					_results.append("FAIL crate landed: crate not frozen/resting")
				_phase = 2
			elif _frame >= 450:
				_results.append("FAIL crate landing: no landing by frame 450 (crate y=%s)" % str(_crate.global_position.y if _crate != null and is_instance_valid(_crate) else "null"))
				_phase = 2
		2:
			# (b) parachute damage (pure state — see header note).
			var chute := ParachuteDamage.new()
			var clean_descent: float = chute.descent_speed()
			var clean_steer: float = chute.steer_speed()
			var st1: Dictionary = chute.apply_hit(25.0)
			var punctured_descent: float = chute.descent_speed()
			var punctured_steer: float = chute.steer_speed()
			var land_dmg: float = chute.landing_damage(9.0)
			var st2: Dictionary = chute.apply_hit(90.0)
			print("[AIR-BURY-TEST] (b) chute: clean %.1f/%.1f -> punctured %.1f/%.1f land_dmg@9=%.1f -> heavy hit %s" % [clean_descent, clean_steer, punctured_descent, punctured_steer, land_dmg, str(st2)])
			if clean_descent == 4.5 and clean_steer == 5.0:
				_results.append("PASS chute base: descent 4.5 m/s + steer 5.0 m/s (== player.gd:932/:934)")
			else:
				_results.append("FAIL chute base: %.1f / %.1f (expected 4.5 / 5.0)" % [clean_descent, clean_steer])
			if punctured_descent == 9.0 and punctured_steer == 1.75 and int(st1.get("punctures", 0)) == 1:
				_results.append("PASS chute puncture: 1 hit -> descent 9.0 m/s (x2.0), steer 1.75 m/s (x0.35)")
			else:
				_results.append("FAIL chute puncture: %s descent=%.1f steer=%.1f" % [str(st1), punctured_descent, punctured_steer])
			if land_dmg == 18.0:
				_results.append("PASS chute landing: 9.0 m/s touchdown deals 18.0 damage")
			else:
				_results.append("FAIL chute landing: %.1f damage (expected 18.0)" % land_dmg)
			if bool(st2.get("canopy_destroyed", false)) and chute.descent_speed() == -1.0 and chute.steer_speed() == 0.0:
				_results.append("PASS chute destroyed: heavy hit (90) tore 2nd hole -> 3 punctures -> freefall (descent -1.0, steer 0.0)")
			else:
				_results.append("FAIL chute destroyed: %s" % str(st2))
			# (c) plane damage.
			var plane := PlaneDamageSystem.new()
			var s0: Dictionary = plane.take_damage(120.0)
			var smoke_after_s0: float = plane.smoke_rate()
			var s1: Dictionary = plane.take_damage(100.0)
			var smoke_after_s1: float = plane.smoke_rate()
			var s2: Dictionary = plane.take_damage(80.0)
			print("[AIR-BURY-TEST] (c) plane: %s -> %s -> %s smoke 12->%.1f 30->%.1f" % [str(s0), str(s1), str(s2), smoke_after_s0, smoke_after_s1])
			if float(s0.get("hp", -1.0)) == 180.0 and String(s0.get("stage_name", "")) == "smoking" and smoke_after_s0 == 12.0:
				_results.append("PASS plane stage 1: 120 dmg -> hp 180, smoking, smoke 12/s")
			else:
				_results.append("FAIL plane stage 1: %s smoke=%.1f" % [str(s0), smoke_after_s0])
			if float(s1.get("hp", -1.0)) == 80.0 and String(s1.get("stage_name", "")) == "burning" and plane.fire_visible() and smoke_after_s1 == 30.0:
				_results.append("PASS plane stage 2: +100 dmg -> hp 80, burning, fire visible, smoke 30/s")
			else:
				_results.append("FAIL plane stage 2: %s fire=%s smoke=%.1f" % [str(s1), str(plane.fire_visible()), plane.smoke_rate()])
			if bool(s2.get("destroyed", false)) and float(s2.get("hp", -1.0)) == 0.0:
				_results.append("PASS plane destroyed: +80 dmg -> hp 0 (300 total = 4 rocket hits)")
			else:
				_results.append("FAIL plane destroyed: %s" % str(s2))
			var guard_window: Dictionary = plane.on_destroyed(2, true)
			var guard_empty: Dictionary = PlaneDamageSystem.new().on_destroyed(0, false)
			print("[AIR-BURY-TEST] (c) guard: window+2 aboard=%s fresh+0 aboard=%s" % [str(guard_window), str(guard_empty)])
			if bool(guard_window.get("crash", false)) and bool(guard_window.get("auto_eject", false)):
				_results.append("PASS plane guard (drop window, 2 aboard): crash=true, auto_eject=true")
			else:
				_results.append("FAIL plane guard (window): %s" % str(guard_window))
			if bool(guard_empty.get("crash", false)) == false:
				_results.append("PASS plane guard (intact plane): on_destroyed returns crash=false")
			else:
				_results.append("FAIL plane guard (intact): %s" % str(guard_empty))
			# Crash dive: 30 x 0.1 s steps, then fast-forward to ground.
			plane.begin_crash(Vector3(0, 120, 0), Vector3(0.7, 0, 0.7))
			var step30: Dictionary = {}
			for i in range(30):
				step30 = plane.crash_step(0.1)
			print("[AIR-BURY-TEST] (c) crash after 3.0 s: %s" % str(step30))
			if float(step30.get("pos", Vector3.ZERO).y) < 120.0 and float(step30.get("pitch", 0.0)) > 0.0 and float(step30.get("speed", 0.0)) > 35.0:
				_results.append("PASS crash dive: 3.0 s in, y=%.1f pitch=%.2f speed=%.1f m/s (accelerating down)" % [float(step30.get("pos", Vector3.ZERO).y), float(step30.get("pitch", 0.0)), float(step30.get("speed", 0.0))])
			else:
				_results.append("FAIL crash dive: %s" % str(step30))
			var landed_step: Dictionary = {}
			for i in range(60):
				landed_step = plane.crash_step(0.5)
				if bool(landed_step.get("landed", false)):
					break
			print("[AIR-BURY-TEST] (c) crash landing: %s loot=%s" % [str(landed_step), str(plane.crash_loot_table().size())])
			if bool(landed_step.get("landed", false)) and float(landed_step.get("pos", Vector3.ZERO).y) == 1.0 and plane.crash_loot_table().size() == 6:
				_results.append("PASS crash landing: landed at y=1.0, wreck pays 6 loot types")
			else:
				_results.append("FAIL crash landing: %s" % str(landed_step))
			_phase = 3
		3:
			# (d) bury/dig. Player must be settled on the sand.
			if _frame < 470:
				return
			var bury: Dictionary = _bury_dig.begin_bury(_player, "rifle")
			print("[AIR-BURY-TEST] (d) begin_bury: %s owned=%s" % [str(bury), str(_player.get("owned_weapons"))])
			if bool(bury.get("ok", false)):
				_results.append("PASS bury start: begin_bury accepted on sand")
			else:
				_results.append("FAIL bury start: %s" % str(bury))
				_phase = 4
				return
			_bury_dig.complete_action_now()
			_stash_pos = Vector3(0, 0, 0)
			var owned_after: Array = _player.get("owned_weapons")
			var atlas_stashes: Array = _atlas.list_by_kind("buried_stash")
			var markers_mine: Array = _bury_dig.get_owner_markers(_owner_id)
			var markers_other: Array = _bury_dig.get_owner_markers(999)
			print("[AIR-BURY-TEST] (d) buried: owned=%s stashes=%d atlas=%d atlas_id=%s markers_mine=%d markers_other=%d" % [str(owned_after), _bury_dig.stash_count(), atlas_stashes.size(), str(atlas_stashes[0].get("atlas_id", "") if not atlas_stashes.is_empty() else ""), markers_mine.size(), markers_other.size()])
			if not owned_after.has("rifle") and owned_after.has("pistol"):
				_results.append("PASS bury inventory: rifle left owned_weapons, pistol kept")
			else:
				_results.append("FAIL bury inventory: %s" % str(owned_after))
			if _bury_dig.stash_count() == 1 and atlas_stashes.size() == 1 and String(atlas_stashes[0].get("id", "")).begins_with("WF-"):
				_results.append("PASS bury registry: 1 stash + 1 atlas record (WF-…), buried=true owner-only")
			else:
				_results.append("FAIL bury registry: stashes=%d atlas=%d" % [_bury_dig.stash_count(), atlas_stashes.size()])
			if markers_mine.size() == 1 and markers_other.is_empty():
				_results.append("PASS bury marker: owner sees 1 marker, other player (999) sees 0")
			else:
				_results.append("FAIL bury marker: mine=%d other=%d" % [markers_mine.size(), markers_other.size()])
			# Dig where there is no sand (river) must refuse.
			var river_dig: Dictionary = _bury_dig.begin_dig(_player, Vector3(175, 0, 0))
			if not bool(river_dig.get("ok", true)) and String(river_dig.get("reason", "")) == "not_on_sand":
				_results.append("PASS dig guard: river dig refused (not_on_sand)")
			else:
				_results.append("FAIL dig guard: %s" % str(river_dig))
			# Dig at the stash.
			_rifle_pickups_before_dig = 0
			for p in get_tree().get_nodes_in_group("pickup"):
				if String(p.get("pickup_type")) == "weapon_rifle":
					_rifle_pickups_before_dig += 1
			var dig: Dictionary = _bury_dig.begin_dig(_player, _stash_pos)
			if bool(dig.get("ok", false)):
				_bury_dig.complete_action_now()
				var rifle_pickups_after: int = 0
				for p in get_tree().get_nodes_in_group("pickup"):
					if String(p.get("pickup_type")) == "weapon_rifle":
						rifle_pickups_after += 1
				var atlas_after: Array = _atlas.list_by_kind("buried_stash")
				var taken_flag: bool = false
				if not atlas_after.is_empty():
					taken_flag = bool(atlas_after[0].get("taken", false))
				print("[AIR-BURY-TEST] (d) dug: rifle_pickups %d->%d stashes=%d holes=%d atlas_taken=%s" % [_rifle_pickups_before_dig, rifle_pickups_after, _bury_dig.stash_count(), _bury_dig.hole_count(), str(taken_flag)])
				if rifle_pickups_after == _rifle_pickups_before_dig + 1 and _bury_dig.stash_count() == 0:
					_results.append("PASS dig retrieve: weapon_rifle pickup spawned at the hole, stash gone")
				else:
					_results.append("FAIL dig retrieve: rifle %d->%d stashes=%d" % [_rifle_pickups_before_dig, rifle_pickups_after, _bury_dig.stash_count()])
				if taken_flag:
					_results.append("PASS dig atlas: record marked taken")
				else:
					_results.append("FAIL dig atlas: record not marked taken")
				if _bury_dig.hole_count() == 1:
					_results.append("PASS dig hole: visible dug hole left behind")
				else:
					_results.append("FAIL dig hole: holes=%d" % _bury_dig.hole_count())
			else:
				_results.append("FAIL dig start: %s" % str(dig))
			_phase = 4
		4:
			# (d) empty dig: hole, no pickup.
			if _frame < 500:
				return
			var before: int = 0
			for p in get_tree().get_nodes_in_group("pickup"):
				if String(p.get("pickup_type")) == "weapon_rifle":
					before += 1
			var empty_dig: Dictionary = _bury_dig.begin_dig(_player, Vector3(10, 0, 10))
			if bool(empty_dig.get("ok", false)):
				_bury_dig.complete_action_now()
				var after: int = 0
				for p in get_tree().get_nodes_in_group("pickup"):
					if String(p.get("pickup_type")) == "weapon_rifle":
						after += 1
				print("[AIR-BURY-TEST] (d) empty dig: rifle %d->%d holes=%d" % [before, after, _bury_dig.hole_count()])
				if after == before and _bury_dig.hole_count() == 2:
					_results.append("PASS empty dig: no loot, 2nd hole left behind")
				else:
					_results.append("FAIL empty dig: rifle %d->%d holes=%d" % [before, after, _bury_dig.hole_count()])
			else:
				_results.append("FAIL empty dig start: %s" % str(empty_dig))
			for r in _results:
				print("[AIR-BURY-TEST] " + r)
			var failed: int = 0
			for r in _results:
				if r.begins_with("FAIL"):
					failed += 1
			print("[AIR-BURY-TEST] SUMMARY: %d passed, %d failed" % [_results.size() - failed, failed])
			get_tree().quit()
