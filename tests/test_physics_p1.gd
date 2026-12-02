extends Node3D
## P1 physics smoke test (headless only, not part of the game).
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale
##        res://tests/test_physics_p1.tscn --quit-after 240
## Checks, in order:
##   (a) movement still works: player with touch_move forward
##       gains velocity and changes position (A2 fix intact).
##   (b) apply_blast throws a near body harder than a far body
##       (falloff), sets knockdown on the near body, and returns
##       hit counts; debris spawns with real velocity and falls
##       under gravity.
## Prints PASS/FAIL lines; quits itself at the end.

const PlayerScript := preload("res://scripts/player.gd")

var _frame: int = 0
var _phase: int = 0
var _player: Node = null
var _near_body: Node = null
var _far_body: Node = null
var _start_pos: Vector3 = Vector3.ZERO
var _debris: Array = []
var _debris_y0: float = 0.0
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
	# (a) the moving player.
	_player = PlayerScript.new()
	_player.name = "TestPlayer"
	add_child(_player)
	_player.global_position = Vector3(0, 1.0, 0)
	_start_pos = _player.global_position
	# (b) two more players as blast targets: near (2 m) and
	# far (6 m) from the blast centre (0, 1, -6).
	_near_body = PlayerScript.new()
	_near_body.name = "NearBody"
	add_child(_near_body)
	_near_body.global_position = Vector3(0, 1.0, -4.0)
	_far_body = PlayerScript.new()
	_far_body.name = "FarBody"
	add_child(_far_body)
	_far_body.global_position = Vector3(0, 1.0, 0.0)
	print("[P1-TEST] setup done; player at ", _player.global_position)


func _physics_process(_delta: float) -> void:
	_frame += 1
	if _phase == 0:
		# Drive forward on the touch stick for 60 frames.
		_player.touch_move = Vector2(0, -1)
		if _frame >= 70:
			_phase = 1
			var moved: float = _player.global_position.distance_to(_start_pos)
			var speed: float = Vector2(_player.velocity.x, _player.velocity.z).length()
			print("[P1-TEST] (a) movement: frames=70 moved=%.2f m vel=%.2f m/s pos=%s" % [moved, speed, str(_player.global_position)])
			if moved > 2.0 and speed > 1.0:
				_results.append("PASS movement: touch_move drove %.2f m at %.2f m/s" % [moved, speed])
			else:
				_results.append("FAIL movement: moved %.2f m vel %.2f m/s (expected >2 m, >1 m/s)" % [moved, speed])
			_player.touch_move = Vector2.ZERO
			# (b) blast at (0,1,-6), radius 7, force 16, damage 70.
			# Near body is 2 m away, far body is 6 m away.
			var blast_center := Vector3(0, 1, -6)
			_debris = ExplosionForce.spawn_debris(self, blast_center, 6, Color(0.6, 0.45, 0.25), 0.25, Vector3(0, 0.7, 0), 5.0)
			if not _debris.is_empty():
				_debris_y0 = (_debris[0] as RigidBody3D).global_position.y
			var res: Dictionary = ExplosionForce.apply_blast(self, blast_center, 7.0, 16.0, 70.0, 0)
			var near_vel: float = (_near_body as CharacterBody3D).velocity.length()
			var far_vel: float = (_far_body as CharacterBody3D).velocity.length()
			var near_kd: float = float(_near_body.get("_knockdown_timer"))
			print("[P1-TEST] (b) blast: result=%s near_vel=%.2f far_vel=%.2f near_knockdown=%.2f near_hp=%.1f far_hp=%.1f debris=%d" % [str(res), near_vel, far_vel, near_kd, float(_near_body.get("health")), float(_far_body.get("health")), _debris.size()])
			if near_vel > far_vel and near_vel > 5.0:
				_results.append("PASS blast falloff: near vel %.2f > far vel %.2f" % [near_vel, far_vel])
			else:
				_results.append("FAIL blast falloff: near vel %.2f far vel %.2f" % [near_vel, far_vel])
			if near_kd > 0.0:
				_results.append("PASS knockdown: near body knockdown_timer=%.2f" % near_kd)
			else:
				_results.append("FAIL knockdown: near body knockdown_timer=0")
			if int(res.get("players_hit", 0)) >= 2:
				_results.append("PASS blast hits: players_hit=%d" % int(res.get("players_hit", 0)))
			else:
				_results.append("FAIL blast hits: %s" % str(res))
			if _debris.size() == 6:
				_results.append("PASS debris: 6 RigidBody3D chunks spawned")
			else:
				_results.append("FAIL debris: %d spawned" % _debris.size())
	elif _phase == 1:
		if _frame >= 190:
			_phase = 2
			# Debris should have fallen under gravity by now
			# (2 s after the blast — long after the initial
			# upward throw has turned over).
			# Debris should have fallen under gravity by now.
			var fell: bool = false
			for d in _debris:
				if is_instance_valid(d):
					var rb: RigidBody3D = d as RigidBody3D
					print("[P1-TEST] debris state: pos=%s vel=%s sleeping=%s freeze=%s grav_scale=%.2f can_sleep=%s" % [str(rb.global_position), str(rb.linear_velocity), str(rb.sleeping), str(rb.freeze), rb.gravity_scale, str(rb.can_sleep)])
					# Gravity check (robust to the big upward throw):
					# a chunk counts as falling if it is below its
					# spawn height OR its vertical velocity is
					# strongly negative (gravity has turned it over);
					# a chunk already at rest on the ground passes
					# via the position branch.
					if rb.global_position.y < _debris_y0 - 0.2 or rb.linear_velocity.y < -1.0:
						fell = true
			print("[P1-TEST] debris gravity: y0=%.2f fell=%s" % [_debris_y0, str(fell)])
			if fell:
				_results.append("PASS debris gravity: chunks fell from y=%.2f" % _debris_y0)
			else:
				_results.append("FAIL debris gravity: chunks did not fall")
			for r in _results:
				print("[P1-TEST] " + r)
			var failed: int = 0
			for r in _results:
				if r.begins_with("FAIL"):
					failed += 1
			print("[P1-TEST] SUMMARY: %d passed, %d failed" % [_results.size() - failed, failed])
			get_tree().quit()
