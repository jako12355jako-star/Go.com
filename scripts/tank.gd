extends "res://scripts/vehicle.gd"
## INT3b — drivable tank (Siege Tank, VehicleForge body "tank").
##
## Extends vehicle.gd's arcade CharacterBody3D controller (same
## enter/exit + passenger + take_damage + crashed interfaces, so
## player.gd / world.gd need no changes). Tank differences:
##   * 3 seats: driver + gunner (turret) + passenger.
##   * Slower / heavier: stats come from VehicleForge tank base
##     (top 12, accel 7, turn 0.8, 400 HP) via apply_variant().
##   * Rotating turret: the three "turret*" meshes of tank_mbt.glb
##     are reparented under a TurretPivot at runtime, so the turret
##     can yaw independently of the hull. aim_turret(yaw) is the
##     API; without input the turret does a slow idle sweep.
##   * Barrel elevation (MAXIMUM ORDER §C.2, 2026-12-02): the gun
##     barrel ("turret.002") is reparented under a BarrelPivot
##     (child of TurretPivot), so it pitches independently of the
##     turret. aim_barrel(pitch) is the API; limits -5 deg
##     depression .. +25 deg elevation (real MBT envelope).
##     CONTROLS (documented for the player.gd hook, next pass):
##     driver aim input — look X (mouse / right stick) ->
##     aim_turret, look Y -> aim_barrel, fire action ->
##     fire_cannon(). Same input as vehicle driving + aim.
##     fire_cannon() fires along the barrel (yaw + pitch).
##   * Cannon: fire_cannon() spawns a Ballistics missile from the
##     barrel tip (damage 120, radius 9). INPUT HOOK (honest gap):
##     no player.gd hook exists yet to call this when the driver
##     fires — player.gd owns shooting and this file may not edit
##     it. The methods are the integration point for the next pass
##     (driver fires weapon while seated -> fire_cannon();
##     driver look input while seated -> aim_turret/aim_barrel).
##
## Model: 3DAssets.dev "Main Battle Tank" (CC0, 2,040 tris —
## see docs/attribution-int3.md). Turret meshes are named
## "turret", "turret.001" (turret body), "turret.002" (gun barrel).

var _turret_pivot: Node3D = null
var _turret_meshes: Array[Node3D] = []
var turret_yaw: float = 0.0
var _turret_target_yaw: float = 0.0
var _sweep_phase: float = 0.0
var _cannon_cooldown: float = 0.0
## INT3b §C.2 — barrel elevation. Limits: -0.09 rad (-5 deg)
## depression .. +0.44 rad (+25 deg) elevation.
var _barrel_pivot: Node3D = null
var _barrel_mesh: Node3D = null
var barrel_pitch: float = 0.0
var _barrel_target_pitch: float = 0.0
const BARREL_PITCH_MIN := -0.09
const BARREL_PITCH_MAX := 0.44


func _ready() -> void:
	body = "tank"
	super._ready()
	# Tank stats from the forge (std/std/std/plain = base stats).
	var v: Dictionary = VehicleForge.build_variant_from_indices("tank", [0, 0, 0, 0])
	if not v.is_empty():
		apply_variant(v)
	_build_turret()


func _build_turret() -> void:
	if _body_root == null:
		return
	# Find the turret meshes anywhere under the body (they are
	# children of the imported GLB instance).
	_turret_meshes.clear()
	_collect_turret_meshes(_body_root)
	if _turret_meshes.is_empty():
		return
	# Pivot at the average turret-mesh position (the turret ring).
	var centre := Vector3.ZERO
	for m in _turret_meshes:
		centre += m.global_position
	centre /= float(_turret_meshes.size())
	_turret_pivot = Node3D.new()
	_turret_pivot.name = "TurretPivot"
	_body_root.add_child(_turret_pivot)
	_turret_pivot.global_position = centre
	for m in _turret_meshes:
		var gp: Transform3D = m.global_transform
		m.get_parent().remove_child(m)
		_turret_pivot.add_child(m)
		m.global_transform = gp
	# INT3b §C.2 — barrel elevation pivot: the barrel mesh
	# ("turret.002", longest turret mesh) gets its own pivot
	# under the turret, at the barrel's position, so it can
	# pitch while the turret yaws.
	for m in _turret_meshes:
		if String(m.name) == "turret.002":
			_barrel_mesh = m
			break
	if _barrel_mesh == null and not _turret_meshes.is_empty():
		_barrel_mesh = _turret_meshes[_turret_meshes.size() - 1]
	if _barrel_mesh != null:
		_barrel_pivot = Node3D.new()
		_barrel_pivot.name = "BarrelPivot"
		_turret_pivot.add_child(_barrel_pivot)
		_barrel_pivot.global_position = _barrel_mesh.global_position
		var bgp: Transform3D = _barrel_mesh.global_transform
		_barrel_mesh.get_parent().remove_child(_barrel_mesh)
		_barrel_pivot.add_child(_barrel_mesh)
		_barrel_mesh.global_transform = bgp


func _collect_turret_meshes(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and String(child.name).begins_with("turret"):
			_turret_meshes.append(child as Node3D)
		_collect_turret_meshes(child)


## Aim the turret (radians, relative to the hull, clamped).
func aim_turret(yaw: float) -> void:
	_turret_target_yaw = clampf(yaw, -2.4, 2.4)


## INT3b §C.2 — elevate / depress the barrel (radians,
## relative to the turret, clamped -5 deg .. +25 deg).
## Positive = barrel up. Driven by the driver's look-Y input
## (same input as vehicle driving + aim; see header).
func aim_barrel(pitch: float) -> void:
	_barrel_target_pitch = clampf(pitch, BARREL_PITCH_MIN, BARREL_PITCH_MAX)


## Fire the main cannon from the barrel tip. Returns false while
## the 2.5 s reload is running or when there is no turret.
func fire_cannon() -> bool:
	if _cannon_cooldown > 0.0 or _turret_meshes.is_empty():
		return false
	_cannon_cooldown = 2.5
	var muzzle: Vector3 = _barrel_tip()
	# INT3b §C.2 — fire along the BARREL (turret yaw + barrel
	# pitch), not just the turret, so elevation changes the
	# shell's trajectory.
	var dir: Vector3 = -global_transform.basis.z
	if _barrel_pivot != null:
		dir = -_barrel_pivot.global_transform.basis.z
	elif _turret_pivot != null:
		dir = -_turret_pivot.global_transform.basis.z
	Ballistics.spawn_missile(get_parent(), muzzle, dir, 55.0, 120.0, 9.0, 0)
	Sfx.play_3d("rocket_launch", global_position)
	return true


func _barrel_tip() -> Vector3:
	# Longest turret mesh (the barrel, "turret.002") — its far
	# end along the barrel direction (yaw + pitch).
	var barrel: Node3D = _barrel_mesh
	if barrel == null and not _turret_meshes.is_empty():
		barrel = _turret_meshes[_turret_meshes.size() - 1]
	if barrel == null:
		return global_position + Vector3(0, 1.5, 0)
	var fwd: Vector3 = -global_transform.basis.z
	if _barrel_pivot != null:
		fwd = -_barrel_pivot.global_transform.basis.z
	elif _turret_pivot != null:
		fwd = -_turret_pivot.global_transform.basis.z
	return barrel.global_position + fwd * 2.2


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_cannon_cooldown = maxf(0.0, _cannon_cooldown - delta)
	if _turret_pivot != null:
		# Idle sweep when nobody is aiming (target == 0 and the
		# turret is near centre): slow scan, ±0.6 rad.
		if absf(_turret_target_yaw) < 0.01:
			_sweep_phase += delta * 0.35
			_turret_target_yaw = sin(_sweep_phase) * 0.6
		turret_yaw = lerpf(turret_yaw, _turret_target_yaw, clampf(delta * 3.0, 0.0, 1.0))
		_turret_pivot.rotation.y = turret_yaw
	# INT3b §C.2 — barrel elevation follows its target (the
	# barrel holds its last aim; it does not sweep with the
	# turret). Positive rotation.x raises the -Z barrel.
	if _barrel_pivot != null:
		barrel_pitch = lerpf(barrel_pitch, _barrel_target_pitch, clampf(delta * 4.0, 0.0, 1.0))
		_barrel_pivot.rotation.x = barrel_pitch
