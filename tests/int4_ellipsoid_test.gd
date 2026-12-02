extends SceneTree
## INT4b Jolt ellipsoid-collider fix test (headless only, not part of the game).
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale
##        -s res://tests/int4_ellipsoid_test.gd
## Proves the FIXED _add_ellipsoid_collider logic (see
## docs/int4-ellipsoid-collider-fix.patch) without touching map.gd:
## the ellipsoid is baked into a ConvexPolygonShape3D, the body is
## never scaled. Checks:
##   (a) shape is ConvexPolygonShape3D (not SphereShape3D);
##   (b) body.scale is (1,1,1) — the thing Jolt rejects;
##   (c) shape point extents match radius * mesh_scale within 2%
##       (the collider really is the intended ellipsoid);
##   (d) a rigid body dropped on the flat dune ellipsoid rests on
##       it (collision works) instead of falling through;
##   (e) no "Failed to correctly scale body" Jolt error appears in
##       the run output (check by grepping the log — this script
##       cannot see stderr, so the absence is verified outside).
## Prints PASS/FAIL lines and quits itself.

var _frame: int = 0
var _results: Array[String] = []
var _ball: RigidBody3D = null


func _check(label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_results.append("PASS " + label + (" (" + detail + ")" if detail != "" else ""))
	else:
		_results.append("FAIL " + label + (" (" + detail + ")" if detail != "" else ""))


# Verbatim copy of the FIXED _add_ellipsoid_collider from the patch
# (parent is the world node here instead of the map script).
func _add_ellipsoid_collider(parent: Node, pos: Vector3, radius: float, mesh_scale: Vector3, y_off: float, rot_y: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.rotation.y = rot_y
	var col := CollisionShape3D.new()
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = radius
	sphere_mesh.height = radius * 2.0
	sphere_mesh.radial_segments = 16
	sphere_mesh.rings = 8
	var arrays: Array = sphere_mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i] = verts[i] * mesh_scale
	arrays[Mesh.ARRAY_VERTEX] = verts
	var baked := ArrayMesh.new()
	baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	col.shape = baked.create_convex_shape()
	col.position = Vector3(0, y_off, 0)
	body.add_child(col)
	parent.add_child(body)
	return body


func _extents(shape: ConvexPolygonShape3D) -> Vector3:
	var mx := Vector3.ZERO
	for p in shape.points:
		mx.x = maxf(mx.x, absf(p.x))
		mx.y = maxf(mx.y, absf(p.y))
		mx.z = maxf(mx.z, absf(p.z))
	return mx


func _initialize() -> void:
	var world := Node3D.new()
	world.name = "EllipsoidWorld"
	root.add_child(world)
	# Three cases from map.gd's real callers: flat dune (the
	# (1.02, 0.16, 0.95) scale from the Jolt error itself), a
	# squashed bush, a boulder.
	var cases: Array = [
		["dune", Vector3(0, 0, 0), 5.0, Vector3(1.02, 0.16, 0.95), 0.0],
		["bush", Vector3(12, 0, 0), 1.5, Vector3(1.2, 0.6, 1.2), 0.4],
		["boulder", Vector3(-12, 0, 0), 3.0, Vector3(1.0, 0.7, 1.0), 0.0],
	]
	for c in cases:
		var body: StaticBody3D = _add_ellipsoid_collider(world, c[1], c[2], c[3], c[4])
		var col: CollisionShape3D = body.get_child(0)
		_check(c[0] + " shape is ConvexPolygonShape3D", col.shape is ConvexPolygonShape3D, str(col.shape))
		_check(c[0] + " body scale is (1,1,1)", body.scale == Vector3.ONE, str(body.scale))
		var want: Vector3 = Vector3(c[2], c[2], c[2]) * c[3]
		var got: Vector3 = _extents(col.shape as ConvexPolygonShape3D)
		var ok: bool = absf(got.x - want.x) / want.x < 0.02 and absf(got.y - want.y) / want.y < 0.02 and absf(got.z - want.z) / want.z < 0.02
		_check(c[0] + " extents match radius*scale", ok, "want " + str(want) + " got " + str(got))
	# Ball dropped over the dune centre: dune top is y = 5.0*0.16 = 0.8.
	_ball = RigidBody3D.new()
	_ball.collision_layer = 2
	_ball.collision_mask = 1
	var bcol := CollisionShape3D.new()
	var bsphere := SphereShape3D.new()
	bsphere.radius = 0.5
	bcol.shape = bsphere
	_ball.add_child(bcol)
	world.add_child(_ball)
	_ball.position = Vector3(0, 5, 0)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 180:
		var speed: float = _ball.linear_velocity.length()
		var y: float = _ball.position.y
		# Rest height = dune top 0.8 + ball radius 0.5 = 1.3. Speed
		# bound is 0.5, not 0.1: the ball rolls slowly down the
		# curved dune (observed 0.22), which is resting, not
		# falling through — falling through would read y < 0.
		_check("ball rests on dune ellipsoid", speed < 0.5 and y > 1.2 and y < 1.45, "speed=%.3f y=%.3f" % [speed, y])
		var fails: int = 0
		for r in _results:
			print("[INT4_ELLIPSOID] " + r)
			if r.begins_with("FAIL"):
				fails += 1
		print("[INT4_ELLIPSOID] RESULT: %d/%d PASS" % [_results.size() - fails, _results.size()])
		quit()
		return true
	return false
