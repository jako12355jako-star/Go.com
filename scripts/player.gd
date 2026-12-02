extends CharacterBody3D
## Third-person player controller.
## WASD + mouse-look, jump / crouch / sprint, aim (FOV zoom),
## hitscan shooting with recoil + muzzle flash, weapon switching,
## ammo / reload, armour (shield), grenades, pickups, plane drop
## + parachute, vehicles, teams, character variants, progression
## stat modifiers, blood particles + floating damage numbers,
## death -> spectator. Touch joystick is a stub (see README).

const GrenadeScript := preload("res://scripts/grenade.gd")

# Character variants: 0 tall/slim, 1 medium, 2 heavy build.
# Names, heights, widths, skin/shirt/pants colours and stats are
# unchanged (menu + network depend on them). The extra fields only
# drive the primitive-built detail below: vest / helmet style /
# hair / boots / accent colours and body proportions. All three
# characters are original designs built from Godot primitives.
const VARIANTS: Array[Dictionary] = [
	{"name": "Falcon", "height": 1.95, "width": 0.85, "skin": Color(0.85, 0.65, 0.45), "shirt": Color(0.2, 0.55, 0.25), "pants": Color(0.2, 0.2, 0.25), "vest": Color(0.13, 0.32, 0.16), "accent": Color(0.95, 0.85, 0.25), "hair": Color(0.08, 0.06, 0.04), "boots": Color(0.28, 0.2, 0.12), "helmet": 0, "beard": false, "torso_w": 0.60, "shoulder": 0.40, "leg_gap": 0.16, "head_r": 0.24},
	{"name": "Viper", "height": 1.80, "width": 1.0, "skin": Color(0.65, 0.45, 0.3), "shirt": Color(0.75, 0.3, 0.15), "pants": Color(0.35, 0.3, 0.2), "vest": Color(0.22, 0.18, 0.14), "accent": Color(0.15, 0.15, 0.15), "hair": Color(0.12, 0.08, 0.05), "boots": Color(0.15, 0.12, 0.1), "helmet": 1, "beard": false, "torso_w": 0.72, "shoulder": 0.46, "leg_gap": 0.19, "head_r": 0.26},
	{"name": "Titan", "height": 1.75, "width": 1.3, "skin": Color(0.9, 0.75, 0.6), "shirt": Color(0.15, 0.3, 0.6), "pants": Color(0.15, 0.15, 0.15), "vest": Color(0.1, 0.12, 0.18), "accent": Color(0.9, 0.6, 0.1), "hair": Color(0.35, 0.28, 0.2), "boots": Color(0.1, 0.1, 0.1), "helmet": 2, "beard": true, "torso_w": 0.92, "shoulder": 0.55, "leg_gap": 0.23, "head_r": 0.27},
]

const TEAM_COLORS: Array[Color] = [Color(1, 1, 1), Color(0.2, 0.6, 1.0), Color(1.0, 0.45, 0.2)]

var player_name: String = "Player"
var variant_index: int = 1
var team_id: int = 0 # 0 solo, 1 Team A, 2 Team B
var is_bot: bool = false

var health: float = 100.0
var max_health: float = 100.0
var armour: float = 0.0
var max_armour: float = 100.0
var stamina: float = 100.0
var alive: bool = true
var spectator: bool = false

var base_speed: float = 6.0
var sprint_speed: float = 9.5
var crouch_speed: float = 3.0
var jump_velocity: float = 5.5
var gravity: float = 14.0
var mouse_sensitivity: float = 1.0

var current_weapon: String = "rifle"
var mag_ammo: Dictionary = {"rifle": 30, "pistol": 12, "shotgun": 6, "smg": 32}
var reserve_ammo: Dictionary = {"rifle": 90, "pistol": 36, "shotgun": 18, "smg": 96}
var owned_weapons: Array[String] = ["rifle", "pistol"]
var grenade_count: int = 2
var loot_count: int = 0
var kills: int = 0

var _fire_cooldown: float = 0.0
var _reloading: bool = false
var _reload_timer: float = 0.0
# AN1b: total reload time for the current reload (progress =
# 1 - _reload_timer / _reload_total). Set in start_reload().
var _reload_total: float = 0.0
# AN1b: per-weapon animation brain (scripts/animation_controller.gd).
# Created in _ready() after _build_body(); owns the weapon-layer
# pose (arms, gun, head pitch, rig lean). A2 input + P1 physics
# sections are untouched — only the animation call sites below
# talk to it.
var _anim_controller: AnimationController = null
var _crouching: bool = false
var _aiming: bool = false
var _pitch: float = 0.0
var _muzzle_timer: float = 0.0
var _survived_timer: float = 0.0
var _survived_rewarded: bool = false
var _fall_speed: float = 0.0
# --- P1 physics state (do NOT touch the A2 input lines below) ---
# Prone: latched toggle — second C press while already crouched
# goes prone; C again / jump / sprint exits prone. No new input
# action (project.godot is out of scope): it reuses "crouch".
var _prone: bool = false
var _prone_blend: float = 0.0
var _was_crouching: bool = false
# Slide: sprint + crouch while fast. Keeps momentum, decays.
var _sliding: bool = false
var _slide_timer: float = 0.0
var _slide_dir: Vector3 = Vector3.ZERO
var _slide_speed: float = 0.0
var _slide_dust_timer: float = 0.0
# Sand: footprints left in sand, capped + fading.
var _footprint_dist: float = 0.0
var _footprint_side: float = 1.0
var _footprints: Array[Node] = []
# Swimming: bob phase for buoyancy bobbing.
var _swim_bob_phase: float = 0.0
# Knockdown (ragdoll-ish approximation, NOT a full ragdoll):
# brief no-input fall/get-up state after a close blast.
var _knockdown_timer: float = 0.0
# Jump feel: buffered-press window and coyote-time window (see
# _physics_process). Both are input timing only.
var _jump_buffer_timer: float = 0.0
var _coyote_timer: float = 0.0
var _footstep_timer: float = 0.0
var _splash_timer: float = 0.0
var _wind_player: AudioStreamPlayer = null
var _was_near_house: bool = false
var _learn_timer: float = 0.0
var _learn_start_pos: Vector3 = Vector3.ZERO
var _learn_hid_timer: float = 0.0
var _dust: CPUParticles3D = null
var _bob_phase: float = 0.0
var swimming: bool = false
var in_swamp: bool = false

# Plane / parachute state.
var in_plane: bool = false
var parachuting: bool = false
var plane_node: Node3D = null
var plane_offset: Vector3 = Vector3.ZERO

# Vehicle state.
var in_vehicle: Node = null
var vehicle_seat: int = -1

# Touch joystick vector (mobile), set live by touch_controls.gd
# _apply_stick: -1..1, y = -1 is forward (same convention as
# Input.get_vector). This is the movement path that bypasses the
# 0.5 input-map deadzone in project.godot (see _physics_process).
var touch_move: Vector2 = Vector2.ZERO

var _camera_pivot: Node3D = null
var _camera: Camera3D = null
var _body_mesh: MeshInstance3D = null
var _head_mesh: MeshInstance3D = null
var _gun_mesh: MeshInstance3D = null
var _muzzle: MeshInstance3D = null
var _canopy: MeshInstance3D = null
var _name_tag: Label3D = null
var _collision: CollisionShape3D = null
var _audio: AudioStreamPlayer3D = null
# Procedural character rig: a "Rig" Node3D holds every body part so
# crouch / landing / idle poses can dip or lean the whole figure
# without touching the camera pivot or the collision capsule.
var _rig: Node3D = null
# INT1: instanced Rocketbox .glb body when it loads (real soldier);
# null on the primitive fallback path.
var _glb_body: Node3D = null
var _parts: Dictionary = {}
var _applied_variant: int = -1
# Smoothed procedural-animation state (all lerped, never snapped).
var _speed_blend: float = 0.0
var _crouch_blend: float = 0.0
var _aim_blend: float = 0.0
var _air_blend: float = 0.0
var _strafe_blend: float = 0.0
var _idle_phase: float = 0.0
var _land_timer: float = 0.0
var _was_on_floor: bool = true
var _sway_x: float = 0.0
var _sway_y: float = 0.0
# --- Combat feel state (weapons specialist) ---
# _bloom: extra spread that grows per shot and bleeds off when the
# trigger is released. _recoil_pitch/_recoil_yaw: recovering kick
# offsets applied to the camera pivot (they spring back to 0, so
# sustained fire climbs the aim and then settles — the old code
# added a permanent +0.012 pitch per shot, which drifted forever).
# _shake_trauma: 0..1 screen-shake amount (explosions, crashes,
# heavy damage). _gun_kick: gun-mesh kickback along the barrel.
# _bullet_marks: capped list of impact decals (oldest freed first).
var _bloom: float = 0.0
var _recoil_pitch: float = 0.0
var _recoil_yaw: float = 0.0
var _shake_trauma: float = 0.0
var _gun_kick: float = 0.0
var _muzzle_light: OmniLight3D = null
var _bullet_marks: Array[Node] = []
var _hit_marker: Label = null
var _hit_marker_timer: float = 0.0
var _vehicle_crash_connected: Node = null


func is_local_player() -> bool:
	if Network == null or not Network.is_multiplayer_active():
		return true
	return multiplayer.get_unique_id() == get_multiplayer_authority()


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 8
	var settings: SettingsManager = SettingsManager.load_settings()
	mouse_sensitivity = settings.sensitivity
	variant_index = Network.character_variant if Network != null else 1
	team_id = Network.team_id if Network != null else 0
	_build_collision()
	_build_body()
	_build_camera()
	_build_audio()
	_apply_variant()
	# AN1b: animation controller owns the weapon-layer pose from
	# here on (arms / gun / head / rig lean per weapon family).
	# RigAnimator / WetDirt / FaceAnim (AN3b) are not landed yet,
	# so the controller's AN3b dispatch is a guarded no-op until
	# they are bound — see docs/animation-integration.md §7.
	_anim_controller = AnimationController.new()
	_anim_controller.setup(self)
	_anim_controller.set_weapon(current_weapon)


func _build_collision() -> void:
	_collision = CollisionShape3D.new()
	_collision.name = "CollisionShape3D"
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	_collision.shape = shape
	add_child(_collision)


func _mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	return mat


func _box_part(part_name: String, size: Vector3, color: Color, pos: Vector3, parent: Node) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var box := BoxMesh.new()
	box.size = size
	part.mesh = box
	part.material_override = _mat(color)
	part.position = pos
	parent.add_child(part)
	_parts[part_name] = part
	return part


func _sphere_part(part_name: String, radius: float, color: Color, pos: Vector3, parent: Node) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	part.mesh = sphere
	part.material_override = _mat(color)
	part.position = pos
	parent.add_child(part)
	_parts[part_name] = part
	return part


func _limb_pivot(part_name: String, pos: Vector3, parent: Node) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = part_name
	pivot.position = pos
	parent.add_child(pivot)
	_parts[part_name] = pivot
	return pivot


func _build_body() -> void:
	var v: Dictionary = VARIANTS[variant_index]
	var shirt: Color = Color(v["shirt"])
	var pants: Color = Color(v["pants"])
	var skin: Color = Color(v["skin"])
	var vest_c: Color = Color(v["vest"])
	var accent: Color = Color(v["accent"])
	var hair_c: Color = Color(v["hair"])
	var boots_c: Color = Color(v["boots"])
	# Every visible body part lives under _rig so poses can move
	# the whole figure (crouch dip, landing dip, lean, breathing).
	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)
	# INT1 (2026-12-02): real Rocketbox soldier first. The .glb is a
	# rigged human (80-bone Bip01, ACU camo, helmet/vest) — it replaces
	# the whole primitive body/head/limbs/box-gun below. If the file
	# is missing or broken, ModelLoader returns null and the primitive
	# builder below runs unchanged (never crash, same as before).
	# The rig-level pose in _update_character_animation (dip/lean/
	# breathing) still applies: the GLB hangs under _rig. The limb
	# pivots it looks up via _parts.get() are simply absent, and the
	# AnimationController's weapon layer is null-guarded the same way.
	var variant_name: String = String(VARIANTS[variant_index].get("name", "Viper")).to_lower()
	var glb: Node3D = ModelLoader.load_character(variant_name)
	if glb != null:
		_rig.add_child(glb)
		_glb_body = glb
		_parts["GLBBody"] = glb
		# Real rifle on the GunMount (replaces the box gun). Named
		# "Gun" so attachments.gd's Rig/Gun lookup keeps working.
		var mount: Node3D = ModelLoader.get_gun_mount(glb)
		var rifle: Node3D = ModelLoader.load_weapon("rifle")
		if mount != null and rifle != null:
			rifle.name = "Gun"
			mount.add_child(rifle)
			_parts["Gun"] = rifle
		# Muzzle flash + light, canopy, name tag (effects/labels).
		_build_body_effects()
		return
	# Torso: capsule core + vest, belt, pouches, backpack, shoulders.
	_body_mesh = MeshInstance3D.new()
	_body_mesh.name = "Body"
	var cap := CapsuleMesh.new()
	cap.radius = 0.36
	cap.height = 1.5
	_body_mesh.mesh = cap
	_body_mesh.material_override = _mat(shirt)
	_body_mesh.position = Vector3(0, 0.95, 0)
	_rig.add_child(_body_mesh)
	_parts["Body"] = _body_mesh
	_box_part("Vest", Vector3(0.72, 0.52, 0.44), vest_c, Vector3(0, 1.08, 0.0), _rig)
	_box_part("VestPouchL", Vector3(0.17, 0.18, 0.07), vest_c.darkened(0.25), Vector3(-0.15, 1.02, 0.24), _rig)
	_box_part("VestPouchR", Vector3(0.17, 0.18, 0.07), vest_c.darkened(0.25), Vector3(0.15, 1.02, 0.24), _rig)
	_box_part("VestStripe", Vector3(0.5, 0.05, 0.02), accent, Vector3(0, 1.28, 0.23), _rig)
	_box_part("Belt", Vector3(0.74, 0.09, 0.38), Color(0.1, 0.1, 0.1), Vector3(0, 0.68, 0), _rig)
	_box_part("BeltBuckle", Vector3(0.1, 0.06, 0.03), accent, Vector3(0, 0.68, 0.2), _rig)
	_box_part("Backpack", Vector3(0.52, 0.55, 0.22), vest_c, Vector3(0, 1.2, -0.38), _rig)
	_box_part("BackpackRoll", Vector3(0.52, 0.15, 0.24), vest_c.darkened(0.2), Vector3(0, 1.52, -0.38), _rig)
	_box_part("ShoulderL", Vector3(0.2, 0.1, 0.3), vest_c, Vector3(-0.46, 1.52, 0), _rig)
	_box_part("ShoulderR", Vector3(0.2, 0.1, 0.3), vest_c, Vector3(0.46, 1.52, 0), _rig)
	# Head + face: skin sphere, eyes, nose, hair / headgear, beard.
	_head_mesh = MeshInstance3D.new()
	_head_mesh.name = "Head"
	var sphere := SphereMesh.new()
	sphere.radius = 0.26
	sphere.height = 0.52
	_head_mesh.mesh = sphere
	_head_mesh.material_override = _mat(skin)
	_head_mesh.position = Vector3(0, 1.85, 0)
	_rig.add_child(_head_mesh)
	_parts["Head"] = _head_mesh
	_sphere_part("EyeL", 0.035, Color(0.05, 0.05, 0.05), Vector3(-0.09, 1.88, 0.22), _rig)
	_sphere_part("EyeR", 0.035, Color(0.05, 0.05, 0.05), Vector3(0.09, 1.88, 0.22), _rig)
	_box_part("Nose", Vector3(0.05, 0.09, 0.06), skin.darkened(0.15), Vector3(0, 1.81, 0.26), _rig)
	_box_part("Beard", Vector3(0.2, 0.13, 0.07), hair_c, Vector3(0, 1.71, 0.22), _rig)
	var hair := _sphere_part("Hair", 0.26, hair_c, Vector3(0, 1.96, -0.03), _rig)
	hair.scale = Vector3(1.0, 0.6, 1.0)
	# Headgear, one per variant (visibility set in _apply_variant):
	# Falcon = accent headband, Viper = cap + brim, Titan = full helmet.
	var band := MeshInstance3D.new()
	band.name = "Headband"
	var band_cyl := CylinderMesh.new()
	band_cyl.top_radius = 0.27
	band_cyl.bottom_radius = 0.27
	band_cyl.height = 0.07
	band.mesh = band_cyl
	band.material_override = _mat(accent)
	band.position = Vector3(0, 1.93, 0)
	_rig.add_child(band)
	_parts["Headband"] = band
	var cap_top := _sphere_part("Cap", 0.27, vest_c, Vector3(0, 1.97, 0), _rig)
	cap_top.scale = Vector3(1.0, 0.45, 1.0)
	_box_part("CapBrim", Vector3(0.32, 0.03, 0.2), vest_c.darkened(0.2), Vector3(0, 1.94, 0.28), _rig)
	var helmet := _sphere_part("Helmet", 0.30, vest_c, Vector3(0, 1.9, 0), _rig)
	helmet.scale = Vector3(1.0, 0.85, 1.0)
	_box_part("HelmetVisor", Vector3(0.32, 0.09, 0.06), accent, Vector3(0, 1.88, 0.26), _rig)
	# Arms on shoulder pivots (so they can swing / raise to aim),
	# legs on hip pivots (so they can stride / tuck), boots below.
	for side in [-1.0, 1.0]:
		var tag: String = "L" if side < 0.0 else "R"
		var arm_pivot: Node3D = _limb_pivot("Arm" + tag, Vector3(0.46 * side, 1.48, 0), _rig)
		_box_part("ArmMesh" + tag, Vector3(0.16, 0.62, 0.18), shirt, Vector3(0, -0.31, 0), arm_pivot)
		_sphere_part("Hand" + tag, 0.09, skin, Vector3(0, -0.65, 0), arm_pivot)
		var leg_pivot: Node3D = _limb_pivot("Leg" + tag, Vector3(0.19 * side, 0.72, 0), _rig)
		_box_part("LegMesh" + tag, Vector3(0.26, 0.68, 0.28), pants, Vector3(0, -0.34, 0), leg_pivot)
		_box_part("Boot" + tag, Vector3(0.28, 0.12, 0.38), boots_c, Vector3(0, -0.68, 0.05), leg_pivot)
		_box_part("KneePad" + tag, Vector3(0.24, 0.14, 0.05), vest_c.darkened(0.2), Vector3(0, -0.34, 0.16), leg_pivot)
	# Gun held in front (under the rig so it dips / leans with the body).
	_gun_mesh = MeshInstance3D.new()
	_gun_mesh.name = "Gun"
	var gun_box := BoxMesh.new()
	gun_box.size = Vector3(0.09, 0.12, 0.7)
	_gun_mesh.mesh = gun_box
	_gun_mesh.material_override = _mat(Color(0.12, 0.12, 0.12))
	_gun_mesh.position = Vector3(0.35, 1.25, 0.35)
	_rig.add_child(_gun_mesh)
	_parts["Gun"] = _gun_mesh
	# Muzzle flash + light, canopy, name tag (shared effects/labels).
	_build_body_effects()


## INT1: muzzle flash + light, parachute canopy, name tag. Shared by
## the real-GLB path and the primitive fallback path in _build_body —
## these are effects/labels, not body geometry, so both paths need them.
func _build_body_effects() -> void:
	# Muzzle flash (hidden until a shot).
	_muzzle = MeshInstance3D.new()
	_muzzle.name = "MuzzleFlash"
	var flash_sphere := SphereMesh.new()
	flash_sphere.radius = 0.14
	flash_sphere.height = 0.28
	_muzzle.mesh = flash_sphere
	var flash_mat := StandardMaterial3D.new()
	flash_mat.albedo_color = Color(1.0, 0.8, 0.2)
	flash_mat.emission_enabled = true
	flash_mat.emission = Color(1.0, 0.7, 0.1)
	flash_mat.emission_energy_multiplier = 4.0
	if FileAccess.file_exists("res://assets/particles/muzzle.png"):
		flash_mat.albedo_texture = load("res://assets/particles/muzzle.png")
	_muzzle.material_override = flash_mat
	_muzzle.position = Vector3(0.35, 1.25, 0.75)
	_muzzle.visible = false
	_rig.add_child(_muzzle)
	_parts["MuzzleFlash"] = _muzzle
	# Muzzle-flash light: a short orange point light at the muzzle
	# so each shot briefly lights the gun, the hands and nearby
	# walls. Energy is set on fire and decays in _physics_process.
	_muzzle_light = OmniLight3D.new()
	_muzzle_light.name = "MuzzleLight"
	_muzzle_light.light_color = Color(1.0, 0.75, 0.35)
	_muzzle_light.light_energy = 0.0
	_muzzle_light.omni_range = 7.0
	_muzzle_light.omni_attenuation = 1.2
	_muzzle_light.position = Vector3(0.35, 1.25, 0.75)
	_rig.add_child(_muzzle_light)
	# Parachute canopy (hidden until deployed).
	_canopy = MeshInstance3D.new()
	_canopy.name = "Canopy"
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 1.6
	canopy_mesh.height = 1.0
	_canopy.mesh = canopy_mesh
	_canopy.material_override = _mat(Color(0.95, 0.4, 0.15))
	_canopy.position = Vector3(0, 3.0, 0)
	_canopy.scale = Vector3(1, 0.45, 1)
	_canopy.visible = false
	add_child(_canopy)
	# Name tag + team colour.
	_name_tag = Label3D.new()
	_name_tag.name = "NameTag"
	_name_tag.text = player_name
	_name_tag.font_size = 64
	_name_tag.pixel_size = 0.008
	_name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_tag.position = Vector3(0, 2.35, 0)
	_name_tag.modulate = TEAM_COLORS[clampi(team_id, 0, 2)]
	add_child(_name_tag)


func _apply_variant() -> void:
	var idx: int = clampi(variant_index, 0, VARIANTS.size() - 1)
	var v: Dictionary = VARIANTS[idx]
	var h: float = float(v["height"])
	var w: float = float(v["width"])
	scale = Vector3(w, h / 1.8, w)
	_applied_variant = idx
	if _body_mesh == null or _rig == null:
		return
	var shirt: Color = Color(v["shirt"])
	var pants: Color = Color(v["pants"])
	var skin: Color = Color(v["skin"])
	var vest_c: Color = Color(v["vest"])
	var accent: Color = Color(v["accent"])
	var hair_c: Color = Color(v["hair"])
	var boots_c: Color = Color(v["boots"])
	var torso_w: float = float(v["torso_w"])
	var shoulder: float = float(v["shoulder"])
	var leg_gap: float = float(v["leg_gap"])
	var head_r: float = float(v["head_r"])
	var helmet_kind: int = int(v["helmet"])
	_body_mesh.material_override = _mat(shirt)
	var cap_mesh: CapsuleMesh = _body_mesh.mesh as CapsuleMesh
	if cap_mesh != null:
		cap_mesh.radius = torso_w * 0.5
		cap_mesh.height = 1.5
	_head_mesh.material_override = _mat(skin)
	var head_sphere: SphereMesh = _head_mesh.mesh as SphereMesh
	if head_sphere != null:
		head_sphere.radius = head_r
		head_sphere.height = head_r * 2.0
	# Resize / recolour the detail parts to this variant's build.
	_set_part_size("Vest", Vector3(torso_w, 0.52, torso_w * 0.62))
	_set_part_color("Vest", vest_c)
	_set_part_color("VestPouchL", vest_c.darkened(0.25))
	_set_part_color("VestPouchR", vest_c.darkened(0.25))
	_set_part_color("VestStripe", accent)
	_set_part_size("Belt", Vector3(torso_w + 0.02, 0.09, torso_w * 0.53))
	_set_part_color("BeltBuckle", accent)
	_set_part_color("Backpack", vest_c)
	_set_part_color("BackpackRoll", vest_c.darkened(0.2))
	_set_part_pos("ShoulderL", Vector3(-shoulder, 1.52, 0))
	_set_part_pos("ShoulderR", Vector3(shoulder, 1.52, 0))
	_set_part_color("ShoulderL", vest_c)
	_set_part_color("ShoulderR", vest_c)
	_set_part_pos("EyeL", Vector3(-head_r * 0.35, 1.88, head_r * 0.85))
	_set_part_pos("EyeR", Vector3(head_r * 0.35, 1.88, head_r * 0.85))
	_set_part_pos("Nose", Vector3(0, 1.81, head_r))
	_set_part_color("Nose", skin.darkened(0.15))
	_set_part_color("Beard", hair_c)
	_set_part_visible("Beard", bool(v["beard"]))
	_set_part_color("Hair", hair_c)
	_set_part_visible("Hair", helmet_kind != 2)
	_set_part_visible("Headband", helmet_kind == 0)
	_set_part_color("Headband", accent)
	_set_part_visible("Cap", helmet_kind == 1)
	_set_part_visible("CapBrim", helmet_kind == 1)
	_set_part_color("Cap", vest_c)
	_set_part_visible("Helmet", helmet_kind == 2)
	_set_part_visible("HelmetVisor", helmet_kind == 2)
	_set_part_color("Helmet", vest_c)
	_set_part_color("HelmetVisor", accent)
	for side in [-1.0, 1.0]:
		var tag: String = "L" if side < 0.0 else "R"
		_set_part_pos("Arm" + tag, Vector3(shoulder * side, 1.48, 0))
		_set_part_color("ArmMesh" + tag, shirt)
		_set_part_color("Hand" + tag, skin)
		_set_part_pos("Leg" + tag, Vector3(leg_gap * side, 0.72, 0))
		_set_part_color("LegMesh" + tag, pants)
		_set_part_color("Boot" + tag, boots_c)
		_set_part_color("KneePad" + tag, vest_c.darkened(0.2))
	# Collision capsule follows the build: Titan is wider, Falcon taller.
	if _collision != null:
		var shape: CapsuleShape3D = _collision.shape as CapsuleShape3D
		if shape != null:
			shape.radius = 0.32 + torso_w * 0.12
			shape.height = h


func _set_part_color(part_name: String, color: Color) -> void:
	var part: MeshInstance3D = _parts.get(part_name) as MeshInstance3D
	if part != null:
		part.material_override = _mat(color)


func _set_part_size(part_name: String, size: Vector3) -> void:
	var part: MeshInstance3D = _parts.get(part_name) as MeshInstance3D
	if part != null and part.mesh is BoxMesh:
		(part.mesh as BoxMesh).size = size


func _set_part_pos(part_name: String, pos: Vector3) -> void:
	var part: Node3D = _parts.get(part_name) as Node3D
	if part != null:
		part.position = pos


func _set_part_visible(part_name: String, shown: bool) -> void:
	var part: Node3D = _parts.get(part_name) as Node3D
	if part != null:
		part.visible = shown


func set_variant(index: int) -> void:
	variant_index = clampi(index, 0, VARIANTS.size() - 1)
	if _body_mesh != null:
		_apply_variant()


func set_team(p_team: int, p_name: String = "") -> void:
	team_id = clampi(p_team, 0, 2)
	if p_name != "":
		player_name = p_name
	if _name_tag != null:
		_name_tag.text = player_name
		_name_tag.modulate = TEAM_COLORS[team_id]


func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.name = "CameraPivot"
	_camera_pivot.position = Vector3(0, 1.7, 0)
	add_child(_camera_pivot)
	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	# Closer over-shoulder frame (concept-art gameplay/shooting):
	# the character fills more of the frame and the gun sits in
	# view, instead of the old distant 4.2 m shot. Aim is
	# unaffected: _shoot raycasts from the camera along its own
	# -Z, so only the origin moves, never the aim direction.
	_camera.position = Vector3(0, 0.15, 3.6)
	_camera.fov = 75.0
	_camera.current = is_local_player()
	_camera_pivot.add_child(_camera)
	# Hit marker (local player only): a centre-screen "X" that
	# flashes for 0.15 s when one of our shots lands on a target.
	# world.gd owns the crosshair, so this lives here in the player
	# and touches no HUD file.
	if is_local_player():
		var layer := CanvasLayer.new()
		layer.name = "HitMarkerLayer"
		layer.layer = 10
		add_child(layer)
		_hit_marker = Label.new()
		_hit_marker.name = "HitMarker"
		_hit_marker.text = "X"
		_hit_marker.add_theme_font_size_override("font_size", 30)
		_hit_marker.add_theme_color_override("font_color", Color(1, 1, 1))
		_hit_marker.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		_hit_marker.add_theme_constant_override("outline_size", 6)
		_hit_marker.set_anchors_preset(Control.PRESET_CENTER)
		_hit_marker.position = Vector2(-8, -14)
		_hit_marker.visible = false
		layer.add_child(_hit_marker)


func _build_audio() -> void:
	_audio = AudioStreamPlayer3D.new()
	_audio.name = "ShotAudio"
	add_child(_audio)
	# Movement dust: kicked up while running (see sfx.gd helper;
	# uses assets/particles/dust.png when the assets pass adds it).
	_dust = Sfx.create_dust_particles(12, 0.6, Color(0.8, 0.7, 0.5, 0.55), 0.18)
	_dust.name = "MoveDust"
	_dust.position = Vector3(0, 0.15, 0)
	_dust.emitting = false
	add_child(_dust)


func _unhandled_input(event: InputEvent) -> void:
	if not alive or spectator or not is_local_player():
		return
	if in_vehicle != null:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		apply_touch_look((event as InputEventMouseMotion).relative)


func _input(event: InputEvent) -> void:
	if not is_local_player():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key_event: InputEventKey = event
		match key_event.keycode:
			KEY_Q:
				drop_current_weapon()
			KEY_1:
				switch_weapon("rifle")
			KEY_2:
				switch_weapon("pistol")
			KEY_3:
				switch_weapon("shotgun")
			KEY_4:
				switch_weapon("smg")


func start_in_plane(p_plane: Node3D, offset: Vector3) -> void:
	in_plane = true
	parachuting = false
	plane_node = p_plane
	plane_offset = offset
	_canopy.visible = false


func deploy_parachute() -> void:
	if not in_plane and not parachuting:
		return
	in_plane = false
	parachuting = true
	velocity = Vector3(velocity.x * 0.3, -2.0, velocity.z * 0.3)
	_canopy.visible = true
	Sfx.play_2d("plane_jump")
	Sfx.play_2d("parachute")
	_wind_player = Sfx.play_loop_2d("wind")


func set_in_vehicle(vehicle: Node, seat: int) -> void:
	# Disconnect the previous vehicle's crash signal first, so a
	# stale connection never shakes the camera after we get out
	# (or after that vehicle is freed — the guard checks validity).
	if _vehicle_crash_connected != null:
		if is_instance_valid(_vehicle_crash_connected) and _vehicle_crash_connected.has_signal("crashed"):
			if _vehicle_crash_connected.crashed.is_connected(_on_vehicle_crashed):
				_vehicle_crash_connected.crashed.disconnect(_on_vehicle_crashed)
		_vehicle_crash_connected = null
	in_vehicle = vehicle
	vehicle_seat = seat
	# Driver only, local player only: a hard impact shakes the
	# camera in proportion to the crash strength. Passengers do
	# not get it (they did not cause the crash). Read-only use of
	# the vehicle's signal — vehicle.gd / world.gd untouched.
	if vehicle != null and seat == 0 and is_local_player() and vehicle.has_signal("crashed"):
		vehicle.crashed.connect(_on_vehicle_crashed)
		_vehicle_crash_connected = vehicle
	if vehicle == null:
		visible = true
		set_collision_layer_value(2, true)
		# Re-enable the camera for the on-foot player.
		if _camera != null:
			_camera.current = true
	else:
		# While riding, the body sits in the car; physics is the car's.
		set_collision_layer_value(2, false)
		velocity = Vector3.ZERO


func get_drive_input() -> Vector2:
	# x = steering (-1 left .. 1 right), y = throttle (-1 .. 1).
	if not is_local_player():
		return Vector2.ZERO
	var steer: float = Input.get_axis("move_left", "move_right")
	var throttle: float = Input.get_axis("move_back", "move_forward")
	# Touch stick (touch_move) bypasses the input map, so its
	# contribution is NOT subject to the 0.5 action deadzone in
	# project.godot (same fix as on-foot movement). touch_move.y
	# is -1 forward (get_vector convention), throttle is +1 forward.
	steer = clampf(steer + touch_move.x, -1.0, 1.0)
	throttle = clampf(throttle - touch_move.y, -1.0, 1.0)
	return Vector2(steer, throttle)


## Drag-to-look from the touch controls. This is the SAME maths as
## _unhandled_input (mouse look) but callable directly: the old
## touch path injected a synthetic InputEventMouseMotion through
## Input.parse_input_event, which never reaches _unhandled_input,
## so drag-to-look did nothing (verified headless: rot_y delta 0
## after _inject_look(120, -40)). Mouse look is untouched.
func apply_touch_look(relative: Vector2) -> void:
	if not alive or spectator or not is_local_player():
		return
	if in_vehicle != null:
		return
	rotate_y(-relative.x * 0.0022 * mouse_sensitivity)
	_pitch = clampf(_pitch - relative.y * 0.0022 * mouse_sensitivity, -1.45, 1.45)
	# Feed gun sway: drags push the gun, which springs back.
	_sway_x = clampf(_sway_x - relative.x * 0.0006, -0.06, 0.06)
	_sway_y = clampf(_sway_y + relative.y * 0.0006, -0.04, 0.04)
	if _camera_pivot != null:
		_camera_pivot.rotation.x = _pitch


func switch_weapon(weapon_id: String) -> void:
	if not owned_weapons.has(weapon_id):
		return
	var old_weapon: String = current_weapon
	current_weapon = weapon_id
	_reloading = false
	# AN1b: lower the old weapon, raise the new one (also cancels
	# any in-progress reload pose — the ammo state follows above).
	if _anim_controller != null:
		_anim_controller.on_switch(old_weapon, weapon_id)


func start_reload() -> void:
	if _reloading:
		return
	var w: Dictionary = WeaponsData.get_weapon(current_weapon)
	if int(mag_ammo.get(current_weapon, 0)) >= int(w["mag"]):
		return
	if int(reserve_ammo.get(current_weapon, 0)) <= 0:
		return
	_reloading = true
	_reload_timer = float(w["reload_time"])
	_reload_total = _reload_timer
	Sfx.play_2d("reload")
	# AN1b: step-by-step reload pose (mag release -> mag out ->
	# fresh mag -> seat -> charge -> back to aim, per family).
	if _anim_controller != null:
		_anim_controller.on_reload_start(current_weapon, _reload_timer)


func _finish_reload() -> void:
	var w: Dictionary = WeaponsData.get_weapon(current_weapon)
	var mag_size: int = int(w["mag"])
	var in_mag: int = int(mag_ammo.get(current_weapon, 0))
	var needed: int = mag_size - in_mag
	var available: int = int(reserve_ammo.get(current_weapon, 0))
	var taken: int = mini(needed, available)
	mag_ammo[current_weapon] = in_mag + taken
	reserve_ammo[current_weapon] = available - taken
	_reloading = false
	# AN1b: reload pose returns to stance/aim.
	if _anim_controller != null:
		_anim_controller.on_reload_finish()


func _physics_process(delta: float) -> void:
	if not alive:
		return
	if spectator:
		return
	# Survival mission timer.
	_survived_timer += delta
	if _survived_timer >= 120.0 and not _survived_rewarded:
		_survived_rewarded = true
		if Progression != null:
			Progression.add_survived_2min()
	# In the plane: follow it until the player jumps.
	if in_plane:
		if plane_node != null and is_instance_valid(plane_node):
			global_position = plane_node.global_position + plane_offset
		if is_local_player() and Input.is_action_just_pressed("jump"):
			deploy_parachute()
		return
	if in_vehicle != null:
		# The vehicle moves us; exit on E.
		if is_local_player() and Input.is_action_just_pressed("interact"):
			if in_vehicle.has_method("exit_vehicle"):
				in_vehicle.exit_vehicle(self)
		return
	if not is_local_player():
		# Remote players are moved by the synchroniser / RPCs; keep
		# gravity only so a desynced remote body does not float.
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		return
	# Knockdown (P1, ragdoll-ish approximation): a close blast
	# leaves the player down briefly — no movement input, gravity
	# only, horizontal speed bleeds off, rig tilts in _process.
	# Timers (reload/fire) pause for this short window; the rig
	# get-up is the _knockdown_timer reaching 0.
	if _knockdown_timer > 0.0:
		_knockdown_timer -= delta
		_was_crouching = _crouching
		if not is_on_floor():
			velocity.y -= gravity * delta
		else:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		move_and_slide()
		return
	# --- Local movement ---
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input_dir += touch_move
	input_dir = input_dir.limit_length(1.0)
	var speed_mult: float = Progression.speed_multiplier() if Progression != null else 1.0
	# Prone (P1): latched toggle on the crouch action. A C press
	# while already crouched toggles prone; a C press from
	# standing just crouches. Jump or sprint exits prone.
	# Documented control: C, C again = prone; C again / Space /
	# Shift+W = stand up. Touch: DUCK button twice (it injects
	# the same "crouch" action — no new touch button needed).
	if Input.is_action_just_pressed("crouch") and _was_crouching and is_on_floor() and not swimming and not parachuting:
		_prone = not _prone
	elif Input.is_action_just_pressed("crouch"):
		_prone = false
	if Input.is_action_just_pressed("jump"):
		_prone = false
	if _prone and Input.is_action_pressed("sprint") and input_dir.y < 0.0:
		_prone = false
	_crouching = Input.is_action_pressed("crouch") or _prone
	var sprinting: bool = Input.is_action_pressed("sprint") and input_dir.y < 0.0 and stamina > 1.0 and not _crouching
	var speed: float = base_speed * speed_mult
	if _prone:
		# Prone crawl: low profile, slow move (1.8 m/s).
		speed = 1.8
	elif _crouching:
		speed = crouch_speed
	elif sprinting:
		speed = sprint_speed * speed_mult
		stamina = maxf(0.0, stamina - 22.0 * delta)
	else:
		stamina = minf(100.0 * (Progression.stamina_multiplier() if Progression != null else 1.0), stamina + 14.0 * delta)
	# Sand slows movement (P1): Dust Valley ground is sand
	# except roads / river / swamp (river/swamp handled below).
	if _on_sand():
		speed *= 0.85
	# Slide (P1): sprint + crouch while fast. Triggered on the
	# crouch press (sprint intent is read directly here because
	# _crouching is already true this frame, which would clear
	# the `sprinting` flag above). Momentum carries the slide.
	if Input.is_action_just_pressed("crouch") and Input.is_action_pressed("sprint") and input_dir.y < 0.0 and Vector2(velocity.x, velocity.z).length() > 5.0 and is_on_floor() and not _sliding:
		_sliding = true
		_slide_timer = 0.7
		_slide_dir = Vector3(velocity.x, 0, velocity.z).normalized()
		_slide_speed = Vector2(velocity.x, velocity.z).length()
		_prone = false
		_crouching = true
	var input_mag: float = input_dir.length() # 0..1: analog stick magnitude (WASD is always 1)
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0, input_dir.y))
	# Smooth response (feel): accelerate toward the target velocity
	# instead of snapping to it — a stick flick no longer jerks
	# the character from 0 to full speed in one frame, but 42 m/s^2
	# still reaches walk speed in ~0.15 s, so it stays responsive.
	# Releasing the stick keeps the old fast stop (240/s) so the
	# character halts promptly instead of sliding.
	if direction.length() > 0.01:
		# NOTE: direction is normalised but speed is scaled by
		# input_mag — the old code normalised AND used full speed,
		# so a 30% stick deflection ran at 100% speed. Analog
		# magnitude must reach the velocity or the stick has no
		# walk/run gradient (verified headless: 30% deflection
		# gave vel 6.0 before this fix).
		direction = direction.normalized()
		var target_vx: float = direction.x * speed * input_mag
		var target_vz: float = direction.z * speed * input_mag
		velocity.x = move_toward(velocity.x, target_vx, 42.0 * delta)
		velocity.z = move_toward(velocity.z, target_vz, 42.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * 4.0 * delta * 10.0)
		velocity.z = move_toward(velocity.z, 0.0, speed * 4.0 * delta * 10.0)
	# Slide momentum override (P1): during a slide the body
	# keeps its slide direction/speed (decaying), steering only
	# slightly with the stick. Dust kicks up behind the slide.
	if _sliding:
		_slide_timer -= delta
		var slide_speed_now: float = maxf(3.0, _slide_speed * clampf(_slide_timer / 0.7, 0.0, 1.0))
		velocity.x = _slide_dir.x * slide_speed_now
		velocity.z = _slide_dir.z * slide_speed_now
		_slide_dust_timer -= delta
		if _slide_dust_timer <= 0.0:
			_slide_dust_timer = 0.15
			var host: Node = get_tree().current_scene
			if host != null:
				ExplosionFx.spawn_dust_burst(host, global_position + Vector3(0, 0.15, 0), 6, Color(0.8, 0.7, 0.5, 0.6), 0.3)
		if _slide_timer <= 0.0 or not is_on_floor():
			_sliding = false
	# Jump buffering (feel): remember a jump press for 0.15 s so a
	# tap just before landing still jumps instead of being eaten.
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = 0.15
	elif _jump_buffer_timer > 0.0:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	# Crouch / prone: lower the capsule (prone is lowest, 0.7 m).
	if _collision != null:
		var shape: CapsuleShape3D = _collision.shape
		if shape != null:
			shape.height = 0.7 if _prone else (1.1 if _crouching else 1.8)
	# Water: river swimming + swamp slowdown.
	swimming = is_in_river()
	in_swamp = is_in_swamp_area()
	if swimming:
		# Buoyancy: slow sink, swim up with Jump, slower movement.
		velocity.y = maxf(velocity.y - 3.0 * delta, -1.5)
		if Input.is_action_pressed("jump"):
			velocity.y = 3.0
		velocity.x *= 0.55
		velocity.z *= 0.55
		# Buoyancy bobbing (P1): gentle sine bob on the surface
		# plus extra water drag (total ~0.47x land speed).
		_swim_bob_phase += delta * 2.2
		if not Input.is_action_pressed("jump"):
			velocity.y += sin(_swim_bob_phase) * 0.35
		velocity.x *= 0.85
		velocity.z *= 0.85
	elif in_swamp:
		velocity.x *= 0.6
		velocity.z *= 0.6
	# Gravity / jump / parachute.
	if swimming:
		pass # Water gravity already applied above.
	elif parachuting:
		velocity.y = maxf(velocity.y - 6.0 * delta, -4.5)
		# Steer the parachute with WASD / stick (analog-scaled).
		velocity.x = direction.x * 5.0 * input_mag
		velocity.z = direction.z * 5.0 * input_mag
		if is_on_floor():
			parachuting = false
			_canopy.visible = false
			Sfx.stop_loop(_wind_player)
			_wind_player = null
			Sfx.play_3d("landing_dust", global_position)
	else:
		# Coyote time (feel): jumping stays possible for 0.12 s
		# after leaving a ledge / the floor, so a tap a hair late
		# still jumps. Combined with the jump buffer above, taps
		# on a phone stop being eaten by frame timing.
		if is_on_floor():
			_coyote_timer = 0.12
		else:
			_coyote_timer = maxf(0.0, _coyote_timer - delta)
		if (is_on_floor() or _coyote_timer > 0.0) and _jump_buffer_timer > 0.0:
			var jump_mult: float = Progression.jump_multiplier() if Progression != null else 1.0
			velocity.y = jump_velocity * jump_mult
			_jump_buffer_timer = 0.0
			_coyote_timer = 0.0
		elif not is_on_floor():
			velocity.y -= gravity * delta
	_fall_speed = -velocity.y if not is_on_floor() else _fall_speed
	move_and_slide()
	# Landing dip: a short crouch on touchdown (not just hard landings).
	if is_on_floor() and not _was_on_floor and _fall_speed > 4.0:
		_land_timer = 0.28
	_was_on_floor = is_on_floor()
	if is_on_floor() and _fall_speed > 16.0 and not parachuting and not swimming:
		# Hard landing: fall damage scales with impact speed.
		var fall_damage: float = (_fall_speed - 16.0) * 4.0
		_fall_speed = 0.0
		take_damage(fall_damage, 0, global_position + Vector3(0, 1.0, 0))
	# Aim: FOV zoom while right mouse is held.
	_aiming = Input.is_action_pressed("aim")
	if _camera != null:
		_camera.fov = lerpf(_camera.fov, 50.0 if _aiming else 75.0, delta * 10.0)
	# Reload / fire timers.
	if _reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_finish_reload()
	if _fire_cooldown > 0.0:
		_fire_cooldown -= delta
	if _muzzle_timer > 0.0:
		_muzzle_timer -= delta
		if _muzzle_timer <= 0.0 and _muzzle != null:
			_muzzle.visible = false
	if _muzzle_light != null:
		_muzzle_light.light_energy = move_toward(_muzzle_light.light_energy, 0.0, delta * 60.0)
	# Combat feel recovery: bloom bleeds off, the recoil offset
	# springs back toward zero, and the gun kickback settles.
	# Recovery rates come from the current weapon's feel fields.
	var _fw: Dictionary = WeaponsData.get_weapon(current_weapon)
	_bloom = maxf(0.0, _bloom - float(_fw.get("bloom_recovery", 0.05)) * delta)
	var _rec: float = float(_fw.get("recoil_recovery", 5.0))
	_recoil_pitch = lerpf(_recoil_pitch, 0.0, clampf(delta * _rec, 0.0, 1.0))
	_recoil_yaw = lerpf(_recoil_yaw, 0.0, clampf(delta * _rec, 0.0, 1.0))
	_gun_kick = lerpf(_gun_kick, 0.0, clampf(delta * 14.0, 0.0, 1.0))
	if Input.is_action_just_pressed("reload"):
		start_reload()
	if Input.is_action_just_pressed("grenade"):
		throw_grenade()
	if Input.is_action_just_pressed("interact"):
		_try_interact()
	var w: Dictionary = WeaponsData.get_weapon(current_weapon)
	if bool(w.get("auto", false)):
		if Input.is_action_pressed("shoot") and _fire_cooldown <= 0.0 and not _reloading:
			_shoot()
	else:
		if Input.is_action_just_pressed("shoot") and _fire_cooldown <= 0.0 and not _reloading:
			_shoot()
	# P1 physics bookkeeping: previous-frame crouch state feeds
	# the prone toggle next frame; prone blend feeds the rig.
	_was_crouching = _crouching
	_prone_blend = lerpf(_prone_blend, 1.0 if _prone else 0.0, delta * 8.0)


func _process(delta: float) -> void:
	# Procedural animation (no copied animation assets): smoothed
	# blends only — speed / crouch / aim / airborne all lerp toward
	# their targets, so poses never snap. See _update_character_animation.
	_update_footsteps_and_dust(delta)
	# world.gd sets variant_index directly after spawning (it does
	# not call set_variant), so re-apply if it changed since _ready.
	if variant_index != _applied_variant and _body_mesh != null:
		_apply_variant()
	if not alive or _camera_pivot == null:
		return
	_aiming = Input.is_action_pressed("aim") if is_local_player() else _aiming
	var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
	var target_speed: float = clampf(horizontal_speed / sprint_speed, 0.0, 1.0)
	_speed_blend = lerpf(_speed_blend, target_speed if is_on_floor() else 0.0, delta * 8.0)
	_crouch_blend = lerpf(_crouch_blend, 1.0 if _crouching else 0.0, delta * 10.0)
	_aim_blend = lerpf(_aim_blend, 1.0 if _aiming else 0.0, delta * 10.0)
	_air_blend = lerpf(_air_blend, 0.0 if is_on_floor() else 1.0, delta * 8.0)
	var strafe: float = Input.get_axis("move_left", "move_right") if is_local_player() else 0.0
	if is_local_player():
		strafe = clampf(strafe + touch_move.x, -1.0, 1.0)
	_strafe_blend = lerpf(_strafe_blend, strafe, delta * 8.0)
	if _land_timer > 0.0:
		_land_timer -= delta
	_update_character_animation(delta, horizontal_speed)
	# Recoil + screen shake on the camera pivot. Recoil is a
	# recovering offset (see _shoot), shake is trauma^2 so small
	# hits barely move the view and big explosions really do.
	if _hit_marker_timer > 0.0:
		_hit_marker_timer -= delta
		if _hit_marker_timer <= 0.0 and _hit_marker != null:
			_hit_marker.visible = false
	_shake_trauma = maxf(0.0, _shake_trauma - delta * 1.4)
	var _shake: float = _shake_trauma * _shake_trauma
	_camera_pivot.rotation.x = _pitch + _recoil_pitch + randf_range(-1.0, 1.0) * _shake * 0.03
	_camera_pivot.rotation.y = _recoil_yaw + randf_range(-1.0, 1.0) * _shake * 0.03
	# Camera bob + gun sway: amplitude follows smoothed speed and
	# shrinks while aiming; strafe leans the camera a little.
	if is_on_floor() and horizontal_speed > 0.5 and in_vehicle == null:
		_bob_phase += delta * horizontal_speed * 1.6
		var bob_amp: float = lerpf(0.045, 0.015, _aim_blend)
		_camera_pivot.position.y = 1.7 + sin(_bob_phase * 2.0) * bob_amp - 0.15 * _crouch_blend - 0.45 * _prone_blend
		_camera_pivot.rotation.z = lerpf(_camera_pivot.rotation.z, -_strafe_blend * 0.045, delta * 8.0)
	else:
		# Prone (P1): camera drops to 1.15 m so the view matches
		# the lying body; crouch stays 1.55 m, standing 1.7 m.
		var rest_y: float = 1.15 if _prone else (1.55 if _crouching else 1.7)
		_camera_pivot.position.y = lerpf(_camera_pivot.position.y, rest_y, delta * 8.0)
		_camera_pivot.rotation.z = lerpf(_camera_pivot.rotation.z, 0.0, delta * 8.0)
	# Gun sway state only (AN1b): mouse flicks + walk bob, springing
	# back to centre. The gun/muzzle POSE itself is owned by the
	# AnimationController (called from _update_character_animation
	# above) — it reads _sway_x/_sway_y/_gun_kick from the context
	# and writes Gun + MuzzleFlash. This block must not write the
	# gun position or it would overwrite the controller's pose.
	_sway_x = lerpf(_sway_x, 0.0, delta * 6.0)
	_sway_y = lerpf(_sway_y, 0.0, delta * 6.0)


func _update_character_animation(delta: float, horizontal_speed: float) -> void:
	if _rig == null:
		return
	# Idle breathing when still on the ground.
	_idle_phase += delta * (1.6 if _speed_blend < 0.05 else 0.0)
	var breathe: float = sin(_idle_phase * 2.0) * 0.012 * (1.0 - _speed_blend)
	# Landing dip curve: 1 at touchdown, easing to 0 over _land_timer.
	var land_dip: float = 0.0
	if _land_timer > 0.0:
		land_dip = 0.12 * (_land_timer / 0.28)
	# Whole-figure pose: crouch dip + landing dip + breathing.
	# Prone (P1) dips the rig a further 0.25 m so the body reads
	# as lying flat, not just crouched.
	_rig.position.y = breathe - 0.28 * _crouch_blend - 0.25 * _prone_blend - land_dip
	_rig.rotation.x = lerpf(_rig.rotation.x, 0.14 * _crouch_blend + 0.08 * _air_blend, delta * 8.0)
	# Knockdown (P1, ragdoll-ish approximation): while down the
	# rig tilts back toward lying flat; it eases back up as the
	# knockdown timer expires.
	if _knockdown_timer > 0.0:
		_rig.rotation.x = lerpf(_rig.rotation.x, 1.1, delta * 6.0)
		_rig.position.y = lerpf(_rig.position.y, -0.55, delta * 6.0)
	_rig.rotation.z = lerpf(_rig.rotation.z, -_strafe_blend * 0.06, delta * 8.0)
	# Limb pivots: stride while moving, tuck while airborne,
	# bend while crouched, raise to aim.
	var stride: float = sin(_bob_phase) * 0.55 * _speed_blend
	var arm_swing: float = sin(_bob_phase) * 0.45 * _speed_blend * (1.0 - _aim_blend)
	var leg_l: Node3D = _parts.get("LegL") as Node3D
	var leg_r: Node3D = _parts.get("LegR") as Node3D
	var arm_l: Node3D = _parts.get("ArmL") as Node3D
	var arm_r: Node3D = _parts.get("ArmR") as Node3D
	if leg_l != null:
		leg_l.rotation.x = lerpf(leg_l.rotation.x, stride - 0.35 * _air_blend - 0.55 * _crouch_blend, delta * 10.0)
	if leg_r != null:
		leg_r.rotation.x = lerpf(leg_r.rotation.x, -stride + 0.25 * _air_blend - 0.55 * _crouch_blend, delta * 10.0)
	if arm_l != null:
		# Left arm steadies the gun forward when aiming, else swings.
		arm_l.rotation.x = lerpf(arm_l.rotation.x, -arm_swing - 1.05 * _aim_blend - 0.25 * _air_blend, delta * 10.0)
	if arm_r != null:
		arm_r.rotation.x = lerpf(arm_r.rotation.x, arm_swing - 1.05 * _aim_blend - 0.25 * _air_blend, delta * 10.0)
	# Parachuting: arms out, legs slightly tucked (overrides stride).
	if parachuting:
		if arm_l != null:
			arm_l.rotation.z = lerpf(arm_l.rotation.z, 0.6, delta * 6.0)
		if arm_r != null:
			arm_r.rotation.z = lerpf(arm_r.rotation.z, -0.6, delta * 6.0)
	else:
		if arm_l != null:
			arm_l.rotation.z = lerpf(arm_l.rotation.z, 0.08, delta * 6.0)
		if arm_r != null:
			arm_r.rotation.z = lerpf(arm_r.rotation.z, -0.08, delta * 6.0)
	# AN1b: weapon layer (per-family stance / aim / fire / reload /
	# switch / melee / throw) — the controller takes the locomotion
	# pose above as its base (arm swing, aim blend, parachute arms)
	# and writes the final ArmL/ArmR, Gun, MuzzleFlash, Head and
	# Rig-lean poses. Legs / rig dip / breathing above are untouched.
	if _anim_controller != null:
		var reload_progress: float = 0.0
		if _reloading and _reload_total > 0.0:
			reload_progress = clampf(1.0 - _reload_timer / _reload_total, 0.0, 1.0)
		_anim_controller.update(delta, {
			"speed_blend": _speed_blend,
			"aim_blend": _aim_blend,
			"crouch_blend": _crouch_blend,
			"air_blend": _air_blend,
			"strafe_blend": _strafe_blend,
			"bob_phase": _bob_phase,
			"arm_swing": arm_swing,
			"aiming": _aiming,
			"reloading": _reloading,
			"reload_progress": reload_progress,
			"parachuting": parachuting,
			"in_vehicle": in_vehicle != null,
			"knockdown": _knockdown_timer > 0.0,
			"sway_x": _sway_x,
			"sway_y": _sway_y,
			"gun_kick": _gun_kick,
		})


func _update_footsteps_and_dust(delta: float) -> void:
	if not alive or not is_local_player():
		return
	# NPC learning input (local player only): every 30 s, record
	# whether the player rushed (>120 m) or camped (<20 m), and
	# record a hiding spot after 10 s standing still.
	if NpcLearning != null:
		_learn_timer += delta
		if _learn_timer >= 30.0:
			_learn_timer = 0.0
			var travelled: float = global_position.distance_to(_learn_start_pos)
			_learn_start_pos = global_position
			if travelled > 120.0:
				NpcLearning.record_event("player_rushed")
			elif travelled < 20.0:
				NpcLearning.record_event("player_camped")
		if Vector2(velocity.x, velocity.z).length() < 0.5 and is_on_floor():
			_learn_hid_timer += delta
			if _learn_hid_timer >= 10.0:
				_learn_hid_timer = 0.0
				NpcLearning.record_event("player_hid", {"position": global_position})
		else:
			_learn_hid_timer = 0.0
	var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
	var moving: bool = is_on_floor() and horizontal_speed > 1.0 and in_vehicle == null
	if _dust != null:
		_dust.emitting = moving and horizontal_speed > 5.0
	if swimming:
		_splash_timer -= delta
		if _splash_timer <= 0.0:
			_splash_timer = 0.6
			Sfx.play_3d("water_splash", global_position, -6.0)
		return
	if moving:
		_footstep_timer -= delta * horizontal_speed
		if _footstep_timer <= 0.0:
			_footstep_timer = 2.2
			var sprinting: bool = Input.is_action_pressed("sprint")
			Sfx.play_3d("footstep_run" if sprinting else "footstep_walk", global_position, -8.0)
		# Footprints in sand (P1): one mark per ~0.9 m travelled.
		if _on_sand():
			_footprint_dist += horizontal_speed * delta
			if _footprint_dist >= 0.9:
				_footprint_dist = 0.0
				_spawn_footprint()
	# Footstep dust is stronger on sand: the base MoveDust
	# already emits above 5 m/s; on sand it starts at a walk.
	if _dust != null and _on_sand():
		_dust.emitting = moving and horizontal_speed > 1.5
	# Door sound when walking up to a house for the first time.
	var near_house: bool = false
	for house in get_tree().get_nodes_in_group("house"):
		if house is Node3D and global_position.distance_to((house as Node3D).global_position) < 7.0:
			near_house = true
			break
	if near_house and not _was_near_house:
		Sfx.play_3d("door", global_position, -4.0)
	_was_near_house = near_house


func _try_interact() -> void:
	# Pickups first.
	var world: Node = get_tree().current_scene
	var best: Node = null
	var best_dist: float = 2.6
	for pickup in get_tree().get_nodes_in_group("pickup"):
		if pickup is Node3D:
			var d: float = global_position.distance_to((pickup as Node3D).global_position)
			if d < best_dist:
				best_dist = d
				best = pickup
	if best != null:
		_collect_pickup(best)
		return
	# Then vehicles.
	for vehicle in get_tree().get_nodes_in_group("vehicle"):
		if vehicle is Node3D:
			var d: float = global_position.distance_to((vehicle as Node3D).global_position)
			if d < 4.0 and vehicle.has_method("enter"):
				vehicle.enter(self)
				return
	# Note: doors are gaps in the walls, so houses need no interact key.


func _collect_pickup(pickup: Node) -> void:
	var p_type: String = String(pickup.get("pickup_type"))
	var amount: int = int(pickup.get("amount"))
	match p_type:
		"health":
			health = minf(max_health, health + float(amount))
		"armour":
			armour = minf(max_armour, armour + float(amount))
		"grenade":
			grenade_count += amount
		"rifle_ammo", "pistol_ammo", "shotgun_ammo", "smg_ammo":
			var weapon_id: String = p_type.trim_prefix("").replace("_ammo", "")
			reserve_ammo[weapon_id] = int(reserve_ammo.get(weapon_id, 0)) + amount
		_:
			if p_type.begins_with("weapon_"):
				var weapon_id: String = p_type.trim_prefix("weapon_")
				if not owned_weapons.has(weapon_id):
					owned_weapons.append(weapon_id)
				reserve_ammo[weapon_id] = int(reserve_ammo.get(weapon_id, 0)) + 30
	loot_count += 1
	Sfx.play_2d("pickup")
	if Progression != null:
		Progression.add_loot()
	if pickup.has_method("collect"):
		pickup.collect()
	var world: Node = get_tree().current_scene
	if world != null and world.has_method("add_kill_feed"):
		world.add_kill_feed("Picked up %s" % p_type)


func throw_grenade() -> void:
	if grenade_count <= 0:
		return
	grenade_count -= 1
	# AN1b: pin pull + wind back (the throw + follow-through
	# play out once the grenade leaves the hand, below).
	if _anim_controller != null:
		_anim_controller.on_throw_start()
	var grenade: Node3D = GrenadeScript.new()
	var world: Node = get_tree().current_scene
	if world == null:
		return
	world.add_child(grenade)
	grenade.global_position = global_position + Vector3(0, 1.5, 0) + -global_transform.basis.z * 0.8
	var throw_dir: Vector3 = -global_transform.basis.z * 14.0 + Vector3(0, 7.0, 0)
	if _camera_pivot != null:
		throw_dir = -global_transform.basis.z * 14.0 + Vector3(0, 7.0, 0)
	grenade.setup(throw_dir, multiplayer.get_unique_id(), world)
	# AN1b: grenade released — arm snaps forward, spoon flies off.
	if _anim_controller != null:
		_anim_controller.on_throw_release()


## AN1b: melee strike with the current weapon. `kind` selects the
## strike ("" = the family's default: rifle/shotgun/LMG butt
## strike, pistol whip, sniper bolt club, rocket tube swing,
## knife slash/backhand/stab/overhead/throw, grenade jab — see
## WeaponAnims.melee_kinds()). Returns false when the strike
## cannot play (dead, in a vehicle, parachuting). No input action
## is bound to this yet (project.godot has no melee action) —
## the key / touch button binding is pending A2 input work; the
## method itself is public and tested (tests/animation_test.gd).
func melee_attack(kind: String = "") -> bool:
	if not alive or spectator or in_vehicle != null or parachuting:
		return false
	if _anim_controller == null:
		return false
	return _anim_controller.on_melee(current_weapon, kind)


func drop_current_weapon() -> void:
	# Throw / drop the current weapon as a pickup so a teammate
	# (or an enemy) can pick it up. Keeps at least one weapon.
	if owned_weapons.size() <= 1:
		return
	var dropped: String = current_weapon
	owned_weapons.erase(dropped)
	# PickupScript is loaded lazily to avoid a preload cycle.
	var pickup_script: GDScript = load("res://scripts/pickup.gd")
	var pickup: Node3D = pickup_script.new()
	var world: Node = get_tree().current_scene
	if world == null:
		return
	world.add_child(pickup)
	pickup.global_position = global_position + -global_transform.basis.z * 1.2 + Vector3(0, 0.6, 0)
	pickup.setup("weapon_" + dropped, 30)
	switch_weapon(owned_weapons[0])


func is_in_river() -> bool:
	# River strip on the east edge of Dust Valley (see map.gd).
	return global_position.x > 162.0 and global_position.x < 188.0 and absf(global_position.z) < 200.0


func is_in_swamp_area() -> bool:
	return global_position.x > -175.0 and global_position.x < -125.0 and global_position.z > 100.0 and global_position.z < 140.0


## P1: true on open sand — on the ground, not in the river /
## swamp, and not on a road (roads are the only hard ground in
## Dust Valley). Drives the sand speed penalty + footprints.
func _on_sand() -> bool:
	if not is_on_floor() or swimming or in_swamp:
		return false
	if absf(global_position.x + 40.0) < 4.0:
		return false
	if absf(global_position.z - 30.0) < 4.0:
		return false
	if absf(global_position.x - 70.0) < 4.0 and global_position.z > -150.0 and global_position.z < 70.0:
		return false
	return true


## P1: one footprint decal at the feet, alternating left/right,
## flat on the sand. Capped at 40 (oldest freed first) and
## fading out over 12 s so a long firefight cannot leak nodes.
func _spawn_footprint() -> void:
	var world: Node = get_tree().current_scene
	if world == null:
		return
	_footprint_side = -_footprint_side
	var mark := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.13
	cyl.bottom_radius = 0.13
	cyl.height = 0.015
	mark.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.35, 0.2, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mark.material_override = mat
	world.add_child(mark)
	var side_offset: Vector3 = global_transform.basis.x * 0.12 * _footprint_side
	var fwd_offset: Vector3 = -global_transform.basis.z * 0.1
	mark.global_position = Vector3(global_position.x + side_offset.x + fwd_offset.x, 0.03, global_position.z + side_offset.z + fwd_offset.z)
	mark.rotation.y = rotation.y
	_footprints.append(mark)
	while _footprints.size() > 40:
		var old: Node = _footprints.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var tween: Tween = mark.create_tween()
	tween.tween_interval(6.0)
	tween.tween_property(mat, "albedo_color:a", 0.0, 6.0)
	tween.tween_callback(mark.queue_free)


## Adds screen shake (trauma 0..1, clamped). Small hits add a
## little, nearby explosions add a lot; decay is in _process.
func add_shake(amount: float) -> void:
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 1.0)


## P1 blast knockback (called by ExplosionForce.apply_blast).
## Real velocity impulse + a brief knockdown when the blast was
## close (strength = falloff 0..1). NOT a full ragdoll: the
## character is knocked down (no input, rig tilts, then gets up
## when _knockdown_timer expires) — see ExplosionForce header.
## Ignored while riding/driving (the vehicle takes the blast).
func apply_knockback(impulse: Vector3, strength: float) -> void:
	if not alive or in_vehicle != null:
		return
	velocity += impulse
	# 0.55 matches ExplosionForce.KNOCKDOWN_FALLOFF (kept as a
	# literal here so player.gd never depends on that file).
	if strength > 0.55 and is_on_floor():
		_knockdown_timer = 0.7
		add_shake(0.6)
	elif strength > 0.3:
		add_shake(0.35)


func _on_vehicle_crashed(strength: float) -> void:
	# Vehicle signal (seat 0 / local driver only — connected in
	# set_in_vehicle). strength is 0..1 from vehicle.gd.
	if not is_local_player() or not alive:
		return
	add_shake(clampf(strength, 0.0, 1.0) * 0.7)


func _show_hit_marker() -> void:
	if _hit_marker == null:
		return
	_hit_marker.visible = true
	_hit_marker_timer = 0.15


## Big explosion presentation, spawned in the world so it outlives
## the shooter: flash sphere + point light, fire burst, dark smoke,
## flying debris chunks and a flat shockwave dust ring. `use_bomb`
## plays the deep bomb boom (rocket impacts); false keeps the
## regular explosion sound (grenades / generic blasts).
func _spawn_explosion_fx(pos: Vector3, radius: float, use_bomb: bool) -> void:
	var world: Node = get_tree().current_scene
	if world == null:
		return
	var flash := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius * 0.35
	sphere.height = radius * 0.7
	flash.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.6, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.1)
	mat.emission_energy_multiplier = 4.0
	flash.material_override = mat
	world.add_child(flash)
	flash.global_position = pos + Vector3(0, 0.8, 0)
	var flash_timer := get_tree().create_timer(0.35)
	flash_timer.timeout.connect(flash.queue_free)
	# Point light so the blast briefly lights nearby walls/ground.
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 6.0
	light.omni_range = radius * 2.5
	world.add_child(light)
	light.global_position = pos + Vector3(0, 1.0, 0)
	var light_timer := get_tree().create_timer(0.4)
	light_timer.timeout.connect(light.queue_free)
	# Fire burst, dark smoke, then debris chunks with real gravity.
	var fire: CPUParticles3D = Sfx.create_dust_particles(48, 1.2, Color(0.9, 0.45, 0.15, 0.85), 0.6)
	fire.one_shot = true
	fire.emitting = true
	fire.initial_velocity_min = 4.0
	fire.initial_velocity_max = 10.0
	world.add_child(fire)
	fire.global_position = pos
	var fire_timer := get_tree().create_timer(1.6)
	fire_timer.timeout.connect(fire.queue_free)
	var smoke: CPUParticles3D = Sfx.create_dust_particles(32, 2.0, Color(0.12, 0.12, 0.12, 0.75), 0.7)
	smoke.one_shot = true
	smoke.emitting = true
	smoke.initial_velocity_min = 2.0
	smoke.initial_velocity_max = 5.0
	world.add_child(smoke)
	smoke.global_position = pos + Vector3(0, 0.5, 0)
	var smoke_timer := get_tree().create_timer(2.4)
	smoke_timer.timeout.connect(smoke.queue_free)
	var debris := CPUParticles3D.new()
	debris.amount = 18
	debris.lifetime = 0.9
	debris.one_shot = true
	debris.explosiveness = 0.9
	debris.direction = Vector3(0, 1, 0)
	debris.spread = 60.0
	debris.initial_velocity_min = 5.0
	debris.initial_velocity_max = 12.0
	debris.gravity = Vector3(0, -14, 0)
	var chunk := BoxMesh.new()
	chunk.size = Vector3(0.16, 0.16, 0.16)
	var chunk_mat := StandardMaterial3D.new()
	chunk_mat.albedo_color = Color(0.15, 0.12, 0.1)
	chunk.material = chunk_mat
	debris.mesh = chunk
	world.add_child(debris)
	debris.global_position = pos + Vector3(0, 0.3, 0)
	debris.emitting = true
	var debris_timer := get_tree().create_timer(1.4)
	debris_timer.timeout.connect(debris.queue_free)
	# Shockwave ring: flat, fast, outward dust.
	var ring: CPUParticles3D = Sfx.create_dust_particles(28, 0.6, Color(0.8, 0.7, 0.5, 0.6), 0.5)
	ring.one_shot = true
	ring.emitting = true
	ring.direction = Vector3(0, 1, 0)
	ring.spread = 90.0
	ring.initial_velocity_min = 8.0
	ring.initial_velocity_max = 15.0
	ring.gravity = Vector3.ZERO
	world.add_child(ring)
	ring.global_position = pos + Vector3(0, 0.4, 0)
	var ring_timer := get_tree().create_timer(1.0)
	ring_timer.timeout.connect(ring.queue_free)
	# Sound: deep bomb boom for rockets, regular explosion otherwise.
	if use_bomb:
		if Sfx.has_sfx("bomb"):
			Sfx.play_3d("bomb", pos, 0.0)
		else:
			var bomb_player := AudioStreamPlayer3D.new()
			bomb_player.stream = WeaponsData.create_bomb_sound()
			world.add_child(bomb_player)
			bomb_player.global_position = pos
			bomb_player.finished.connect(bomb_player.queue_free)
			bomb_player.play()
	else:
		Sfx.play_3d("explosion", pos, 0.0)
	# Shake the local player's camera, scaled by distance.
	if is_local_player() and alive:
		var dist: float = global_position.distance_to(pos)
		add_shake(clampf(1.0 - dist / (radius * 4.0), 0.0, 1.0) * 0.8)


func _spawn_tracer(from_pos: Vector3, to_pos: Vector3, weapon_id: String = "rifle") -> void:
	# Visible bullet tracer: a thin glowing box stretched between
	# the muzzle and the hit point. Width / lifetime are per
	# weapon (rocket = thick and lingering, SMG = thin and brief).
	var world: Node = get_tree().current_scene
	if world == null:
		return
	var tracer := MeshInstance3D.new()
	var box := BoxMesh.new()
	var length: float = from_pos.distance_to(to_pos)
	var width: float = WeaponsData.feel(weapon_id, "tracer_width", 0.03)
	box.size = Vector3(width, width, maxf(length, 0.1))
	tracer.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.9, 0.4)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.8, 0.3)
	mat.emission_energy_multiplier = 3.0
	tracer.material_override = mat
	world.add_child(tracer)
	tracer.global_position = (from_pos + to_pos) * 0.5
	tracer.look_at_from_position(tracer.global_position, to_pos, Vector3.UP)
	var tween: Tween = tracer.create_tween()
	tween.tween_interval(WeaponsData.feel(weapon_id, "tracer_lifetime", 0.08))
	tween.tween_callback(tracer.queue_free)


func _spawn_bullet_mark(hit_pos: Vector3, hit_normal: Vector3, collider: Object) -> void:
	# Bullet mark / decal: a small dark disc stuck to the surface
	# (static world bodies only), capped at 24 marks — the oldest
	# is freed when a new one arrives, so sustained fire cannot
	# leak nodes forever. Marks live 8 s. Ground hits (normal
	# pointing up) kick up tan dust; wall hits throw orange sparks.
	if not (collider is StaticBody3D):
		return
	var world: Node = get_tree().current_scene
	if world == null:
		return
	var mark := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	var mark_r: float = 0.09 * WeaponsData.feel(current_weapon, "muzzle_scale", 1.0)
	cyl.top_radius = mark_r
	cyl.bottom_radius = mark_r
	cyl.height = 0.02
	mark.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.05, 0.05)
	mark.material_override = mat
	world.add_child(mark)
	mark.global_position = hit_pos + hit_normal * 0.03
	mark.look_at_from_position(mark.global_position, hit_pos + hit_normal, Vector3.UP)
	mark.rotate_y(randf() * TAU)
	_bullet_marks.append(mark)
	while _bullet_marks.size() > 24:
		var old: Node = _bullet_marks.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var timer := get_tree().create_timer(8.0)
	timer.timeout.connect(mark.queue_free)
	if hit_normal.y > 0.7:
		# Ground: tan dust puff.
		var dust: CPUParticles3D = Sfx.create_dust_particles(10, 0.5, Color(0.75, 0.68, 0.5, 0.65), 0.14)
		dust.one_shot = true
		dust.emitting = true
		world.add_child(dust)
		dust.global_position = hit_pos
		var dust_timer := get_tree().create_timer(1.0)
		dust_timer.timeout.connect(dust.queue_free)
	else:
		# Wall / hard surface: dust + a short orange spark burst
		# flying back along the surface normal.
		var dust2: CPUParticles3D = Sfx.create_dust_particles(8, 0.4, Color(0.7, 0.65, 0.55, 0.6), 0.12)
		dust2.one_shot = true
		dust2.emitting = true
		world.add_child(dust2)
		dust2.global_position = hit_pos
		var dust2_timer := get_tree().create_timer(1.0)
		dust2_timer.timeout.connect(dust2.queue_free)
		var sparks := CPUParticles3D.new()
		sparks.amount = 10
		sparks.lifetime = 0.3
		sparks.one_shot = true
		sparks.explosiveness = 0.95
		sparks.direction = hit_normal
		sparks.spread = 35.0
		sparks.initial_velocity_min = 3.0
		sparks.initial_velocity_max = 7.0
		sparks.gravity = Vector3(0, -9, 0)
		var spark_mesh := SphereMesh.new()
		spark_mesh.radius = 0.02
		spark_mesh.height = 0.04
		var spark_mat := StandardMaterial3D.new()
		spark_mat.albedo_color = Color(1.0, 0.75, 0.2)
		spark_mat.emission_enabled = true
		spark_mat.emission = Color(1.0, 0.6, 0.1)
		spark_mat.emission_energy_multiplier = 4.0
		spark_mesh.material = spark_mat
		sparks.mesh = spark_mesh
		world.add_child(sparks)
		sparks.global_position = hit_pos + hit_normal * 0.05
		sparks.emitting = true
		var spark_timer := get_tree().create_timer(0.8)
		spark_timer.timeout.connect(sparks.queue_free)


func _shoot() -> void:
	var w: Dictionary = WeaponsData.get_weapon(current_weapon)
	if int(mag_ammo.get(current_weapon, 0)) <= 0:
		start_reload()
		return
	mag_ammo[current_weapon] = int(mag_ammo.get(current_weapon, 0)) - 1
	_fire_cooldown = float(w["fire_rate"])
	# AN1b: trigger pull + per-family recoil pulse (the camera
	# recoil / bloom below is the weapons specialist's feel and
	# is unchanged).
	if _anim_controller != null:
		_anim_controller.on_fire(current_weapon)
	# Per-weapon feel: recoil kick + yaw jitter (recovering
	# offsets, applied to the pivot in _process), bloom growth,
	# gun kickback, and a muzzle flash scaled to the weapon —
	# shotgun and rocket flash much bigger than pistol / SMG.
	var kick: float = float(w.get("recoil_kick", 0.016))
	var yaw_jitter: float = float(w.get("recoil_yaw", 0.004))
	_recoil_pitch = clampf(_recoil_pitch + kick, 0.0, 0.35)
	_recoil_yaw = clampf(_recoil_yaw + randf_range(-yaw_jitter, yaw_jitter), -0.05, 0.05)
	_bloom = minf(_bloom + float(w.get("bloom_per_shot", 0.003)), float(w.get("bloom_max", 0.03)))
	_gun_kick = 0.05 * float(w.get("muzzle_scale", 1.0))
	var flash_scale: float = float(w.get("muzzle_scale", 1.0))
	if _muzzle != null:
		_muzzle.visible = true
		_muzzle_timer = 0.06
		# Random flash size / spin each shot so it never looks
		# like the same still image.
		var flash_sphere: SphereMesh = _muzzle.mesh as SphereMesh
		if flash_sphere != null:
			var r: float = 0.14 * flash_scale * randf_range(0.85, 1.2)
			flash_sphere.radius = r
			flash_sphere.height = r * 2.0
		_muzzle.rotation.z = randf() * TAU
	if _muzzle_light != null:
		_muzzle_light.light_energy = 3.0 * flash_scale
		_muzzle_light.omni_range = 5.0 + 3.0 * flash_scale
	if _audio != null:
		_audio.stream = Sfx.gunshot_stream(current_weapon)
		_audio.pitch_scale = randf_range(0.96, 1.04)
		_audio.play()
	if current_weapon == "rocket":
		Sfx.play_3d("rocket_launch", global_position)
	if _camera == null:
		return
	# Effective spread: base * progression, halved while aiming,
	# tighter crouched, looser on the move — plus bloom from
	# sustained fire, which is what makes bursts matter.
	var spread: float = float(w["spread"]) * (Progression.spread_multiplier() if Progression != null else 1.0)
	spread += _bloom
	if _aiming:
		spread *= 0.5
	if _crouching:
		spread *= 0.8
	elif Vector2(velocity.x, velocity.z).length() > 3.0:
		spread *= 1.3
	var pellets: int = int(w.get("pellets", 1))
	var damage_mult: float = Progression.damage_multiplier() if Progression != null else 1.0
	for i in range(pellets):
		var from: Vector3 = _camera.global_position
		var dir: Vector3 = -_camera.global_transform.basis.z
		dir += _camera.global_transform.basis.x * randf_range(-spread, spread)
		dir += _camera.global_transform.basis.y * randf_range(-spread, spread)
		dir = dir.normalized()
		var query := PhysicsRayQueryParameters3D.create(from, from + dir * float(w["range"]), 0xFFFFFFFF, [self])
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		var end_pos: Vector3 = from + dir * float(w["range"])
		if hit.is_empty():
			_spawn_tracer(from, end_pos, current_weapon)
			# A rocket that hits nothing still detonates at max
			# range instead of vanishing silently.
			if current_weapon == "rocket":
				_spawn_explosion_fx(end_pos, 6.0, true)
				var world2: Node = get_tree().current_scene
				if world2 != null and world2.has_method("explode_grenade"):
					world2.explode_grenade(end_pos, 6.0, float(w["damage"]), multiplayer.get_unique_id())
			continue
		var target: Object = hit.get("collider")
		if target == null:
			continue
		var hit_pos: Vector3 = hit.get("position", from + dir * 10.0)
		_spawn_tracer(from, hit_pos, current_weapon)
		_spawn_bullet_mark(hit_pos, hit.get("normal", Vector3.UP), target)
		# Rocket launcher: big area explosion (flash + light +
		# fire / smoke / debris / shockwave + deep bomb boom +
		# distance-scaled shake) instead of a single hit.
		if current_weapon == "rocket":
			_spawn_explosion_fx(hit_pos, 6.0, true)
			var world: Node = get_tree().current_scene
			if world != null and world.has_method("explode_grenade"):
				world.explode_grenade(hit_pos, 6.0, float(w["damage"]), multiplayer.get_unique_id())
			continue
		if target.has_method("take_damage"):
			var dmg: float = float(w["damage"]) * damage_mult
			if target is Node and (target as Node).is_in_group("player") or (target is Node and (target as Node).is_in_group("bot")):
				# Friendly fire off inside a team.
				if target != self and int(target.get("team_id")) == team_id and team_id != 0:
					continue
			# Hit marker only when the hit can actually deal
			# damage (F1 fix 2026-12-02): it used to show before
			# take_damage, so shooting a civilian that cannot
			# be harmed flashed the marker anyway.
			# can_be_harmed() is the authority where it exists.
			# Players/bots have no such method, so the marker
			# still shows for them.
			var _target_harmable: bool = true
			if target.has_method("can_be_harmed"):
				_target_harmable = target.call("can_be_harmed") == true
			if _target_harmable:
				_show_hit_marker()
			if Network != null and Network.is_multiplayer_active():
				target.take_damage.rpc(dmg, multiplayer.get_unique_id(), hit_pos)
			else:
				target.take_damage(dmg, multiplayer.get_unique_id(), hit_pos)


@rpc("any_peer", "call_local")
func take_damage(amount: float, attacker_id: int, hit_pos: Vector3 = Vector3.ZERO) -> void:
	if not alive:
		return
	# Armour absorbs half the damage until it is depleted.
	var absorbed: float = 0.0
	if armour > 0.0:
		absorbed = minf(armour, amount * 0.5)
		armour -= absorbed
	health -= (amount - absorbed)
	spawn_blood(hit_pos if hit_pos != Vector3.ZERO else global_position + Vector3(0, 1.3, 0))
	# BLOOD HOOK (P1): scripts/blood.gd landed (P3 specialist)
	# DURING this task — verified present 2026-12-02 with static
	# `spawn_blood(pos, direction, amount, victim_kind)` and
	# `spawn_blood_on(victim, pos, direction, amount, victim_kind)`.
	# Called ONLY through this guarded dynamic load — never a
	# hard reference to the Blood class, so the project still
	# imports if blood.gd is ever removed. The local
	# spawn_blood() above stays as the fallback so hits still
	# show blood if the hook is refused (blood Off).
	# Direction: from the hit point into the body (the spray
	# flies along the shot); victim_kind "player" (adult).
	var _blood_dir: Vector3 = (global_position + Vector3(0, 1.3, 0) - hit_pos).normalized() if hit_pos != Vector3.ZERO else Vector3(0, 1, 0)
	_spawn_blood_hook(hit_pos if hit_pos != Vector3.ZERO else global_position + Vector3(0, 1.3, 0), amount, _blood_dir)
	spawn_damage_number(amount, hit_pos if hit_pos != Vector3.ZERO else global_position + Vector3(0, 2.0, 0))
	# Damage feedback for the local player: a shake scaled to
	# the hit — a bullet nudges the view, a grenade / rocket
	# blast (large amount) shakes it hard.
	if is_local_player():
		add_shake(clampf(amount / 120.0, 0.05, 0.6))
	if health <= 0.0:
		health = 0.0
		die(attacker_id)


func heal(amount: float) -> void:
	health = minf(max_health, health + amount)


## BLOOD HOOK (P1) — call site: take_damage() above (player
## damage path). Bot damage path (bot.gd take_damage) carries
## the same guarded call (kind "bot"). Contract, VERIFIED
## against the landed blood.gd (P3): static
## `spawn_blood_on(victim, pos, direction, amount, victim_kind)`
## — kind "player" here, victim `self`, so the spray + decals
## spawn AND a body stain attaches to the victim (High only).
## FIX 2026-12-02 (F1): this used to call spawn_blood() NOT
## spawn_blood_on(), because blood.gd's old victim guard
## errored on a player victim — it read a property players do
## not have and threw "Nonexistent 'bool' constructor"
## (verified headless: 6 errors from 3 hits). The guard was
## fixed (null-guarded read), the repro error is gone,
## blood_test.gd still passes, and the in-scene test
## (tests/blood_inscene_test.gd) proves a BloodStain attaches
## to a real player victim — so the call was swapped to
## spawn_blood_on() on 2026-12-02. NC1 2026-12-02: the old
## guard is gone entirely with the no-children rule.
## If blood.gd's signature ever changes, update this helper
## (and only this helper). While blood.gd is absent this is a
## silent no-op.
func _spawn_blood_hook(at_pos: Vector3, amount: float, direction: Vector3) -> void:
	if not FileAccess.file_exists("res://scripts/blood.gd"):
		return
	var blood_script: GDScript = load("res://scripts/blood.gd")
	if blood_script == null:
		return
	var has_spawn: bool = false
	var is_static: bool = false
	for m in blood_script.get_script_method_list():
		if String(m.get("name", "")) == "spawn_blood_on":
			has_spawn = true
			# MethodInfo flags: bit 0 (METHOD_FLAG_STATIC).
			is_static = (int(m.get("flags", 0)) & 1) != 0
	if has_spawn and is_static:
		blood_script.spawn_blood_on(self, at_pos, direction, amount, "player")


func spawn_blood(at_pos: Vector3) -> void:
	# Two bursts: a bright red spray (28 particles, faster and
	# wider than before) plus a few darker, heavier droplets
	# that fall to the ground — reads as a hit at a glance.
	var particles := CPUParticles3D.new()
	particles.amount = 28
	particles.lifetime = 0.6
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 60.0
	particles.initial_velocity_min = 2.0
	particles.initial_velocity_max = 6.0
	particles.gravity = Vector3(0, -9, 0)
	particles.mesh = SphereMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.05, 0.05)
	particles.material_override = mat
	particles.position = at_pos
	# Particles must live in the world, not on a body that may be freed.
	var world: Node = get_tree().current_scene
	if world != null:
		world.add_child(particles)
		particles.global_position = at_pos
		particles.emitting = true
		var timer := get_tree().create_timer(1.0)
		timer.timeout.connect(particles.queue_free)
		var drops := CPUParticles3D.new()
		drops.amount = 8
		drops.lifetime = 0.8
		drops.one_shot = true
		drops.explosiveness = 0.8
		drops.direction = Vector3(0, 1, 0)
		drops.spread = 30.0
		drops.initial_velocity_min = 1.0
		drops.initial_velocity_max = 2.5
		drops.gravity = Vector3(0, -14, 0)
		var drop_mesh := SphereMesh.new()
		drop_mesh.radius = 0.03
		drop_mesh.height = 0.06
		drops.mesh = drop_mesh
		var drop_mat := StandardMaterial3D.new()
		drop_mat.albedo_color = Color(0.45, 0.02, 0.02)
		drops.material_override = drop_mat
		world.add_child(drops)
		drops.global_position = at_pos
		drops.emitting = true
		var drop_timer := get_tree().create_timer(1.2)
		drop_timer.timeout.connect(drops.queue_free)


func spawn_damage_number(amount: float, at_pos: Vector3) -> void:
	# Floating damage number: colour and size scale with the
	# hit — light hits are yellow-white, heavy hits (shotgun
	# blast, rocket, grenade) are big and red — and it now
	# fades out as it rises instead of popping away.
	var label := Label3D.new()
	label.text = str(int(amount))
	label.font_size = 96 if amount < 30.0 else 128
	label.pixel_size = 0.006
	if amount >= 50.0:
		label.modulate = Color(1.0, 0.1, 0.05)
	elif amount >= 25.0:
		label.modulate = Color(1.0, 0.45, 0.1)
	else:
		label.modulate = Color(1.0, 0.85, 0.3)
	label.outline_size = 12
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var world: Node = get_tree().current_scene
	if world == null:
		return
	world.add_child(label)
	label.global_position = at_pos + Vector3(randf_range(-0.15, 0.15), 0, 0)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y + 1.0, 0.7)
	tween.tween_property(label, "modulate:a", 0.0, 0.7)
	tween.chain().tween_callback(label.queue_free)


func die(attacker_id: int) -> void:
	if not alive:
		return
	alive = false
	health = 0.0
	if attacker_id != multiplayer.get_unique_id() and attacker_id != 0:
		pass # The world records the kill from the attacker's side.
	visible = false
	set_collision_layer_value(2, false)
	spectator = true
	# Spectator: keep the camera, release the mouse.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var world: Node = get_tree().current_scene
	if world != null and world.has_method("on_player_died"):
		world.on_player_died(self, attacker_id)


func respawn_at(pos: Vector3) -> void:
	alive = true
	spectator = false
	health = max_health
	armour = 0.0
	global_position = pos
	velocity = Vector3.ZERO
	visible = true
	set_collision_layer_value(2, true)
	if is_local_player():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
