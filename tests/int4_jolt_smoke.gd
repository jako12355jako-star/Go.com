extends SceneTree
## INT4 Jolt smoke test (headless only, not part of the game).
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale
##        -s res://tests/int4_jolt_smoke.gd
## Checks under the ACTIVE physics engine (Jolt after the switch):
##   (a) a RigidBody3D box falls under gravity and rests on a
##       StaticBody3D ground (Jolt gravity + contact);
##   (b) a downward raycast hits the resting box (Jolt queries);
##   (c) an Area3D (the river-ambience pattern: mask = player
##       layer) fires body_entered for a falling CharacterBody3D
##       (Jolt area-vs-body detection).
## Prints PASS/FAIL lines and quits itself.

var _frame: int = 0
var _box: RigidBody3D = null
var _body: CharacterBody3D = null
var _area_hits: int = 0
var _results: Array[String] = []

func _initialize() -> void:
	var world := Node3D.new()
	world.name = "JoltSmokeWorld"
	root.add_child(world)
	# Ground: static box, top at y=0.
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	var gcol := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(50, 1, 50)
	gcol.shape = gbox
	gcol.position = Vector3(0, -0.5, 0)
	ground.add_child(gcol)
	world.add_child(ground)
	# (a) RigidBody box dropped from y=5.
	_box = RigidBody3D.new()
	_box.collision_layer = 2
	_box.collision_mask = 1
	var bcol := CollisionShape3D.new()
	var bbox := BoxShape3D.new()
	bbox.size = Vector3(1, 1, 1)
	bcol.shape = bbox
	_box.add_child(bcol)
	world.add_child(_box)
	_box.position = Vector3(0, 5, 0)
	# (c) Area3D over y 0..3, monitoring the player layer (2).
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = true
	area.monitorable = false
	var acol := CollisionShape3D.new()
	var abox := BoxShape3D.new()
	abox.size = Vector3(10, 6, 10)
	acol.shape = abox
	acol.position = Vector3(0, 1.5, 0)
	area.add_child(acol)
	area.body_entered.connect(func(_b: Node3D) -> void: _area_hits += 1)
	world.add_child(area)
	area.position = Vector3(10, 0, 0)
	# CharacterBody3D (player layer 2) dropped into the area.
	_body = CharacterBody3D.new()
	_body.collision_layer = 2
	_body.collision_mask = 1
	var ccol := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	ccol.shape = cap
	_body.add_child(ccol)
	world.add_child(_body)
	_body.position = Vector3(10, 5, 0)
	print("[JOLT-SMOKE] setup done; engine=", ProjectSettings.get_setting("physics/3d/physics_engine"))

func _process(_delta: float) -> bool:
	_frame += 1
	# Gravity for the CharacterBody (it has no built-in gravity).
	if _body != null:
		if not _body.is_on_floor():
			_body.velocity.y -= 14.0 * _delta
		else:
			_body.velocity.y = -0.5
		_body.move_and_slide()
	if _frame == 180:
		# (a) box should be resting on the ground (centre y ~0.5).
		var y: float = _box.global_position.y
		var speed: float = _box.linear_velocity.length()
		print("[JOLT-SMOKE] (a) box y=%.2f speed=%.3f" % [y, speed])
		if y > 0.3 and y < 0.8 and speed < 0.5:
			_results.append("PASS rigid-body rest: y=%.2f speed=%.3f" % [y, speed])
		else:
			_results.append("FAIL rigid-body rest: y=%.2f speed=%.3f (expected y~0.5, speed<0.5)" % [y, speed])
		# (b) raycast down onto the box.
		var query := PhysicsRayQueryParameters3D.create(Vector3(0, 10, 0), Vector3(0, -1, 0), 0xFFFFFFFF, [])
		var hit: Dictionary = root.get_world_3d().direct_space_state.intersect_ray(query)
		print("[JOLT-SMOKE] (b) ray hit=", str(hit.get("collider") == _box), " pos=", str(hit.get("position")))
		if hit.get("collider") == _box:
			_results.append("PASS raycast hits resting box")
		else:
			_results.append("FAIL raycast did not hit the box: %s" % str(hit))
		# (c) area should have seen the falling CharacterBody.
		print("[JOLT-SMOKE] (c) area body_entered hits=", _area_hits, " body y=%.2f" % _body.global_position.y)
		if _area_hits >= 1:
			_results.append("PASS area detected CharacterBody (hits=%d)" % _area_hits)
		else:
			_results.append("FAIL area never fired body_entered (body y=%.2f)" % _body.global_position.y)
		var failed: int = 0
		for r in _results:
			print("[JOLT-SMOKE] " + r)
			if r.begins_with("FAIL"):
				failed += 1
		print("[JOLT-SMOKE] SUMMARY: %d passed, %d failed" % [_results.size() - failed, failed])
		quit()
	return false
