extends Node3D
## A loot pickup: weapon / ammo / health / armour.
## Floats and spins so it is visible; the player collects it with E.
## Created by map.gd; type is set with set_meta or via setup().

var pickup_type: String = "ammo" # rifle_ammo, pistol_ammo, shotgun_ammo, smg_ammo, health, armour, weapon_rifle, weapon_shotgun, weapon_smg, grenade
var amount: int = 30
var base_y: float = 0.0
var _spin: float = 0.0
var collected: bool = false


func setup(p_type: String, p_amount: int = 30) -> void:
	pickup_type = p_type
	amount = p_amount
	_build_mesh()


func _ready() -> void:
	base_y = position.y
	if get_child_count() == 0:
		_build_mesh()
	add_to_group("pickup")


func _build_mesh() -> void:
	var mesh := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	var box := BoxMesh.new()
	match pickup_type:
		"health":
			box.size = Vector3(0.35, 0.35, 0.35)
			mat.albedo_color = Color(0.9, 0.15, 0.15)
		"armour":
			box.size = Vector3(0.4, 0.3, 0.4)
			mat.albedo_color = Color(0.2, 0.45, 0.9)
		"grenade":
			box.size = Vector3(0.25, 0.25, 0.25)
			mat.albedo_color = Color(0.15, 0.6, 0.2)
		_:
			# Weapons and ammo: small dark box with a coloured top.
			box.size = Vector3(0.5, 0.18, 0.18)
			if pickup_type.begins_with("weapon"):
				mat.albedo_color = Color(0.85, 0.65, 0.15)
			else:
				mat.albedo_color = Color(0.9, 0.85, 0.4)
	mesh.mesh = box
	mesh.material_override = mat
	add_child(mesh)
	# Glow ring underneath so loot is easy to spot.
	var ring := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.45
	cyl.bottom_radius = 0.45
	cyl.height = 0.04
	ring.mesh = cyl
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(1.0, 0.9, 0.3, 0.6)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = ring_mat
	ring.position = Vector3(0, -0.45, 0)
	add_child(ring)


func _process(delta: float) -> void:
	if collected:
		return
	_spin += delta
	rotation.y = _spin * 1.5
	position.y = base_y + sin(_spin * 2.0) * 0.12


func collect() -> void:
	collected = true
	queue_free()
