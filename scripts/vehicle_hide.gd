extends Node
class_name VehicleHide
## Vehicle hiding — P5 (Wave 3, 2026-12-02). Original system.
##
## Drive a car to a hidden spot, park it (engine off, driver
## out), conceal it with grass / bushes / branches: the conceal
## interaction spawns cover props ON the vehicle, and the
## concealed vehicle does NOT show on the enemy minimap and is
## visually covered. Finding it takes walking up to it.
##
## HONEST MINIMAP NOTE: minimap.gd today draws NO vehicle dots
## at all — it draws player dots only (see _draw() player loop).
## So there is nothing to hide from yet. This file owns the
## concealed state + the visibility predicate; the minimap hook
## (docs/p5-interface.md §6) is: when vehicle dots are ever
## added to minimap.gd, skip any vehicle where
## VehicleHide.is_visible_on_minimap(vehicle, viewer_is_enemy)
## is false. Until that hook lands the minimap half is API-READY
## and the visual-cover half is BUILT + STANDALONE-TESTED.
##
## VEHICLE HOOK (NOT done here — vehicle.gd is READ-ONLY):
## "parked / engine off" is driver == null AND speed ~ 0
## (vehicle.gd: driver var, speed var, _stop_loops() stops the
## engine loop). VehicleHide.park_check() reads those two vars
## duck-typed; the integration step calls conceal() after the
## driver exits. See docs/p5-interface.md §6.

const MAX_PARK_SPEED := 0.5     # m/s — must be (near-)stopped to hide
const COVER_PROPS := 6          # grass/bush tufts spawned on the car
const CONCEAL_RADIUS := 3.0     # enemies inside this can spot the cover

var concealed: Dictionary = {}  # vehicle instance id -> Dictionary record


## Can this vehicle be concealed right now? Parked (no driver,
## near-zero speed) and not destroyed. Duck-typed so the test
## can pass a plain Dictionary as well as a real vehicle node.
static func can_conceal(vehicle: Variant) -> bool:
	if vehicle is Dictionary:
		return bool(vehicle.get("destroyed", false)) == false and float(vehicle.get("speed", 0.0)) <= MAX_PARK_SPEED and vehicle.get("driver", null) == null
	if vehicle is Node:
		if bool(vehicle.get("destroyed")):
			return false
		if float(vehicle.get("speed")) > MAX_PARK_SPEED:
			return false
		return vehicle.get("driver") == null
	return false


## Conceal a vehicle: spawns COVER_PROPS grass/bush tufts as
## children of the vehicle (so they move with it if it is ever
## driven away unconcealed — driving away breaks concealment,
## see update()). Returns the record, or {} when not concealable.
func conceal(vehicle: Node3D) -> Dictionary:
	if vehicle == null or not can_conceal(vehicle):
		return {}
	var key: int = vehicle.get_instance_id()
	if concealed.has(key):
		return concealed[key]
	var props: Array = []
	for i in range(COVER_PROPS):
		var tuft := MeshInstance3D.new()
		tuft.name = "HideCover%d" % i
		var cone := CylinderMesh.new()
		cone.top_radius = 0.05
		cone.bottom_radius = 0.45
		cone.height = 1.1
		tuft.mesh = cone
		var mat := StandardMaterial3D.new()
		# Dry grass green / bush green, alternating.
		mat.albedo_color = Color(0.35, 0.5, 0.18) if i % 2 == 0 else Color(0.25, 0.42, 0.15)
		tuft.material_override = mat
		tuft.add_to_group("vehicle_cover")
		vehicle.add_child(tuft)
		# Spread along the car body (local X = width, Z = length).
		var lx: float = [-0.7, 0.7, -0.5, 0.5, 0.0, -0.2][i]
		var lz: float = [-1.6, -1.4, 0.2, 0.4, 1.5, -0.6][i]
		tuft.position = Vector3(lx, 0.9, lz)
		tuft.rotation = Vector3(randf_range(-0.15, 0.15), randf_range(0.0, TAU), randf_range(-0.15, 0.15))
		props.append(tuft)
	var rec: Dictionary = {
		"vehicle_id": key, "concealed": true,
		"props": props, "pos": vehicle.global_position,
	}
	concealed[key] = rec
	vehicle.add_to_group("concealed_vehicle")
	return rec


## Driving away (driver enters / speed rises) breaks concealment:
## props are freed, the group is left, the record is dropped.
## Returns true when a concealment was broken.
func reveal(vehicle: Node) -> bool:
	if vehicle == null:
		return false
	var key: int = vehicle.get_instance_id()
	if not concealed.has(key):
		return false
	var rec: Dictionary = concealed[key]
	for p in rec.get("props", []):
		if is_instance_valid(p):
			(p as Node).queue_free()
	concealed.erase(key)
	if vehicle.has_method("remove_from_group"):
		vehicle.remove_from_group("concealed_vehicle")
	return true


## Per-frame maintenance: a concealed vehicle that gains a
## driver or starts moving is revealed automatically.
func update(vehicle: Node) -> void:
	if vehicle == null:
		return
	var key: int = vehicle.get_instance_id()
	if not concealed.has(key):
		return
	if vehicle.get("driver") != null or float(vehicle.get("speed")) > MAX_PARK_SPEED:
		reveal(vehicle)


## Minimap predicate: a concealed vehicle is visible on the
## minimap to its own team only; enemies never see it (unless
## they are within CONCEAL_RADIUS on foot — handled by the
## spot check in the world, not the minimap). Unconcealed
## vehicles are visible to everyone (when vehicle dots exist).
static func is_visible_on_minimap(is_concealed: bool, viewer_is_enemy: bool) -> bool:
	if not is_concealed:
		return true
	return not viewer_is_enemy


static func is_concealed_vehicle(vehicle: Node) -> bool:
	if vehicle == null:
		return false
	return vehicle.is_in_group("concealed_vehicle")


func concealed_count() -> int:
	return concealed.size()


func get_state() -> Dictionary:
	return {"concealed_vehicles": concealed.size()}
