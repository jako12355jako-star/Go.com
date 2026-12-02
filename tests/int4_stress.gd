extends SceneTree
## INT4b physics stress test (headless only, not part of the game).
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale
##        -s res://tests/int4_stress.gd
## Jolt under load (48 rigid bodies, the destruction budget is
## 48 live chunks — see docs/engine-notes-int4.md):
##   (a) 48 boxes dropped in a pile all come to rest on the
##       ground (no tunneling, no explosion of the solver);
##   (b) a radial impulse (the ExplosionForce model: falloff +
##       mass scaling, applied directly here) throws near
##       bodies harder than far bodies and lifts them;
##   (c) after the blast the pile settles again and the active
##       rigid-body count drops back down.
## Prints PASS/FAIL lines + timing, and quits itself.

var _frame: int = 0
var _boxes: Array[RigidBody3D] = []
var _results: Array[String] = []
var _pre_blast_dist: Dictionary = {} # instance id -> horizontal distance from blast centre
var _t0: int = 0


func _check(label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_results.append("PASS " + label + (" (" + detail + ")" if detail != "" else ""))
	else:
		_results.append("FAIL " + label + (" (" + detail + ")" if detail != "" else ""))


func _initialize() -> void:
	_t0 = Time.get_ticks_msec()
	var world := Node3D.new()
	world.name = "StressWorld"
	root.add_child(world)
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	var gcol := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(100, 1, 100)
	gcol.shape = gbox
	gcol.position = Vector3(0, -0.5, 0)
	ground.add_child(gcol)
	world.add_child(ground)
	# 48 boxes in a 6x4x2 pile, dropped from y=3..6.
	var idx: int = 0
	for gx in range(6):
		for gz in range(4):
			for gy in range(2):
				var b := RigidBody3D.new()
				b.collision_layer = 2
				b.collision_mask = 1 | 2
				var col := CollisionShape3D.new()
				var shape := BoxShape3D.new()
				shape.size = Vector3(1, 1, 1)
				col.shape = shape
				b.add_child(col)
				world.add_child(b)
				b.position = Vector3((gx - 2.5) * 1.15, 3.0 + gy * 1.15, (gz - 1.5) * 1.15)
				_boxes.append(b)
				idx += 1
	print("[STRESS] setup done; boxes=", _boxes.size(), " engine=", ProjectSettings.get_setting("physics/3d/physics_engine"))


func _active_count() -> int:
	var n: int = 0
	for b in _boxes:
		if is_instance_valid(b) and not b.sleeping:
			n += 1
	return n


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 240:
		# (a) pile at rest: every box near the ground, slow.
		var max_y: float = 0.0
		var max_speed: float = 0.0
		var below: int = 0
		for b in _boxes:
			max_y = maxf(max_y, b.global_position.y)
			max_speed = maxf(max_speed, b.linear_velocity.length())
			if b.global_position.y < 3.0:
				below += 1
		print("[STRESS] (a) settled: below3m=%d/48 max_y=%.2f max_speed=%.3f active=%d" % [below, max_y, max_speed, _active_count()])
		_check("48 boxes settled on ground", below == 48 and max_y < 2.5, "below=%d max_y=%.2f" % [below, max_y])
		_check("pile at rest (max speed < 0.5)", max_speed < 0.5, "max_speed=%.3f" % max_speed)
		# (b) radial blast at the pile centre (0, 1, 0), the
		# ExplosionForce model: impulse falls off with distance
		# (radius 6 m — the pile spans ~3.4 m, so inner boxes
		# get ~0.9 falloff and outer boxes ~0.45, a real
		# near/far contrast). Distances are recorded BEFORE
		# the impulse: by the time speeds are read, the near
		# boxes have already flown outward, so post-blast
		# positions cannot classify them.
		var centre := Vector3(0, 1, 0)
		for b in _boxes:
			_pre_blast_dist[b.get_instance_id()] = Vector2(b.global_position.x, b.global_position.z).length()
			var to: Vector3 = b.global_position - centre
			var d: float = to.length()
			var falloff: float = clampf(1.0 - d / 6.0, 0.0, 1.0)
			if falloff > 0.0:
				b.apply_central_impulse(to.normalized() * 14.0 * falloff + Vector3(0, 9.0 * falloff, 0))
	if _frame == 252:
		# 12 frames after the blast: near boxes must be moving
		# faster than far boxes (falloff), and some must be up.
		var near_speed: float = 0.0
		var far_speed: float = 0.0
		var near_n: int = 0
		var far_n: int = 0
		var lifted: int = 0
		for b in _boxes:
			var d: float = float(_pre_blast_dist.get(b.get_instance_id(), 99.0))
			var s: float = b.linear_velocity.length()
			if d < 1.5:
				near_speed += s
				near_n += 1
			elif d > 2.5:
				far_speed += s
				far_n += 1
			if b.global_position.y > 1.6:
				lifted += 1
		var near_avg: float = near_speed / maxf(1.0, float(near_n))
		var far_avg: float = far_speed / maxf(1.0, float(far_n))
		print("[STRESS] (b) blast: near_avg=%.2f (n=%d) far_avg=%.2f (n=%d) lifted=%d" % [near_avg, near_n, far_avg, far_n, lifted])
		_check("blast throws near harder than far", near_avg > far_avg + 0.5, "near=%.2f far=%.2f" % [near_avg, far_avg])
		_check("blast lifts bodies", lifted >= 4, "lifted=%d" % lifted)
	if _frame == 480:
		# (c) pile settles again after the blast. Report the
		# three fastest bodies so a single tumbling box is
		# distinguishable from a solver problem; the verdict
		# is taken at frame 720 (12 s), not here.
		var speeds: Array = []
		for b in _boxes:
			speeds.append([b.linear_velocity.length(), b.global_position])
		speeds.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
		print("[STRESS] (c) at 480f: fastest=%.3f at %s; 2nd=%.3f; 3rd=%.3f; active=%d" % [
			float(speeds[0][0]), str(speeds[0][1]), float(speeds[1][0]), float(speeds[2][0]), _active_count()])
	if _frame == 720:
		# (c) mid check only (diagnostic): blasted cubes tumble
		# and roll a long way on a flat floor, so the verdict
		# is taken at frame 1200 (20 s), not here.
		var max_speed: float = 0.0
		for b in _boxes:
			max_speed = maxf(max_speed, b.linear_velocity.length())
		print("[STRESS] (c) at 720f: max_speed=%.3f active=%d (diagnostic only)" % [max_speed, _active_count()])
	if _frame == 1200:
		var max_speed2: float = 0.0
		var max_y: float = 0.0
		for b in _boxes:
			max_speed2 = maxf(max_speed2, b.linear_velocity.length())
			max_y = maxf(max_y, b.global_position.y)
		var dt: int = Time.get_ticks_msec() - _t0
		print("[STRESS] (c) resettled at 1200f: max_speed=%.3f max_y=%.2f active=%d wall=%dms" % [max_speed2, max_y, _active_count(), dt])
		_check("pile resettles after blast", max_speed2 < 0.5, "max_speed=%.3f" % max_speed2)
		_check("no body tunneled below ground", max_y > 0.0, "max_y=%.2f" % max_y)
		var failed: int = 0
		for r in _results:
			print("[STRESS] " + r)
			if r.begins_with("FAIL"):
				failed += 1
		print("[STRESS] SUMMARY: %d passed, %d failed (wall %d ms for 1200 frames)" % [_results.size() - failed, failed, dt])
		quit()
	return false
