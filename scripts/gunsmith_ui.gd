class_name GunsmithUI
extends Control
## Gunsmith screen (AN2b) — slots + what each attachment
## changes + a rotatable 3D weapon preview.
##
## Scene: scenes/gunsmith.tscn (this script is its root).
## Spec: research-reference/weapons-animation.md §4.3
## (left: 3D model, rotatable by dragging; right: stat bars
## that move green/red; bottom: slot icons; tapping a slot
## shows only attachments that fit THIS weapon).
##
## Opening (the menu / world integration — Stage 2, F2's job —
## only has to call one of these; it does NOT rebuild the menu):
##   GunsmithUI.open_for_weapon(parent, "sniper")
##   GunsmithUI.open_for_weapon(parent, "sniper", loadout_dict)
## In-match the same call opens it over the HUD; closing
## restores the mouse mode the game had before.
## Original designs only — no copied gunsmith UI from any game.

signal closed
signal loadout_changed(weapon_id: String, loadout: Dictionary)

const STAT_ROWS: Array = [
	# key, label, bar max, invert bar?, better when higher?
	{"key": "damage", "label": "Damage", "max": 120.0, "invert": false, "better_up": true, "fmt": "%.0f"},
	{"key": "range", "label": "Range", "max": 300.0, "invert": false, "better_up": true, "fmt": "%.0f m"},
	{"key": "fire_rate", "label": "Fire rate", "max": 12.5, "invert": false, "better_up": true, "fmt": "%.1f /s", "as_shots_per_sec": true},
	{"key": "recoil_kick", "label": "Recoil", "max": 0.08, "invert": true, "better_up": false, "fmt": "%.3f"},
	{"key": "spread", "label": "Spread", "max": 0.09, "invert": true, "better_up": false, "fmt": "%.1f mrad", "as_mrad": true},
	{"key": "mag", "label": "Magazine", "max": 150.0, "invert": false, "better_up": true, "fmt": "%d"},
	{"key": "reload_time", "label": "Reload", "max": 4.0, "invert": true, "better_up": false, "fmt": "%.1f s"},
	{"key": "zoom", "label": "Zoom", "max": 8.0, "invert": false, "better_up": true, "fmt": "x%.1f"},
	{"key": "move_mult", "label": "Move speed", "max": 1.1, "invert": false, "better_up": true, "fmt": "%.0f%%", "as_pct": true},
	{"key": "ads_mult", "label": "ADS speed", "max": 1.2, "invert": true, "better_up": false, "fmt": "%.0f%%", "as_pct": true},
]

const GREEN: Color = Color(0.35, 0.9, 0.45)
const RED: Color = Color(1.0, 0.4, 0.35)
const GREY: Color = Color(0.65, 0.65, 0.65)

var weapon_id: String = "rifle"
var _gunsmith: Gunsmith = null
var _pending_weapon: String = ""
var _pending_loadout: Dictionary = {}
var _selected_slot: String = "scope"
var _stat_rows: Dictionary = {}
var _slot_buttons: Dictionary = {}
var _prev_mouse_mode: int = Input.MOUSE_MODE_VISIBLE

# Attach-animation state (the 1.2 s flow, played on the preview).
var _anim_active: bool = false
var _anim_t: float = 0.0
var _anim_slot: String = ""
var _anim_attachment: String = ""
var _anim_part: MeshInstance3D = null

# 3D preview.
var _preview_root: Node3D = null
var _preview_gun: Node3D = null
var _preview_camera: Camera3D = null
var _dragging: bool = false


## One-call open from the menu / HUD / world. `parent` is any
## node in the current scene tree (usually the menu root or the
## world root). Returns the opened UI.
static func open_for_weapon(parent: Node, weapon: String, loadout: Dictionary = {}) -> GunsmithUI:
	var scene: PackedScene = load("res://scenes/gunsmith.tscn") as PackedScene
	var ui: GunsmithUI = scene.instantiate() as GunsmithUI
	var host: Node = parent
	if host == null:
		host = Engine.get_main_loop().current_scene
	host.add_child(ui)
	ui.setup(weapon, loadout)
	return ui


static func open_for_family(parent: Node, weapon_family: String) -> GunsmithUI:
	return open_for_weapon(parent, weapon_family, {})


func _ready() -> void:
	_prev_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_preview_root = $Margin/Main/Content/Left/Preview/PreviewViewport/PreviewRoot
	_preview_camera = $Margin/Main/Content/Left/Preview/PreviewViewport/PreviewCamera
	_preview_camera.look_at(Vector3(0, 0.0, 0.0), Vector3.UP)
	_preview_root.rotation.y = -0.6
	$Margin/Main/Content/Left/Preview.gui_input.connect(_on_preview_gui_input)
	$Margin/Main/Bottom/CloseButton.pressed.connect(close)
	_build_stat_rows()
	_build_slot_buttons()
	if _pending_weapon != "":
		_do_setup(_pending_weapon, _pending_loadout)
		_pending_weapon = ""
	elif _gunsmith == null:
		_do_setup("rifle", {})


## (Re)build the screen for a weapon. `loadout` is
## {slot: attachment_id}; {} means all defaults. Safe to call
## before the node is in the tree — the setup is deferred to
## _ready in that case.
func setup(weapon: String, loadout: Dictionary = {}) -> void:
	if not is_inside_tree():
		_pending_weapon = weapon
		_pending_loadout = loadout.duplicate()
		return
	_do_setup(weapon, loadout)


func _do_setup(weapon: String, loadout: Dictionary) -> void:
	weapon_id = weapon
	_gunsmith = Gunsmith.create_for_family(weapon)
	for slot in loadout.keys():
		_gunsmith.attach(String(slot), String(loadout[slot]))
	_selected_slot = "scope"
	var w: Dictionary = WeaponsData.get_weapon(weapon)
	$Margin/Main/WeaponName.text = "%s  —  %s" % [String(w.get("name", weapon)), weapon]
	_build_preview_gun()
	_refresh_all()
	$Margin/Main/Content/Left/StatusLabel.text = "Select a slot, then pick a part. Attachments never change damage."


func get_gunsmith() -> Gunsmith:
	return _gunsmith


## Show one slot's attachments in the list (same as tapping
## the slot button).
func select_slot(slot: String) -> void:
	if Attachments.SLOTS.has(slot):
		_on_slot_pressed(slot)


func current_loadout() -> Dictionary:
	return _gunsmith.loadout() if _gunsmith != null else {}


## Attach with the 1.2 s animation on the preview. Returns
## false when another attach animation is still running.
func equip(slot: String, attachment_id: String) -> bool:
	if _anim_active:
		$Margin/Main/Content/Left/StatusLabel.text = "Wait for the current attach to finish."
		return false
	if _gunsmith == null:
		return false
	var before: String = _gunsmith.get_attachment(slot)
	var res: Dictionary = _gunsmith.attach(slot, attachment_id)
	if not bool(res["ok"]):
		$Margin/Main/Content/Left/StatusLabel.text = "Cannot attach: %s" % String(res["reason"])
		return false
	# Play the 1.2 s animation on the preview, then mount the
	# real part. Detaching (to the default) plays the same
	# lower/raise flow with no incoming part — the old part is
	# removed when mount_on() runs at the end.
	_anim_active = true
	_anim_t = 0.0
	_anim_slot = slot
	_anim_attachment = attachment_id
	_anim_part = Attachments.build_part_mesh(attachment_id)
	if _anim_part != null and _preview_gun != null:
		_preview_gun.add_child(_anim_part)
	var a_name: String = String(Attachments.get_attachment(attachment_id).get("name", attachment_id))
	if attachment_id == Attachments.default_for_slot(slot):
		$Margin/Main/Content/Left/StatusLabel.text = "Removing %s from %s..." % [before, Attachments.SLOT_NAMES.get(slot, slot)]
	else:
		$Margin/Main/Content/Left/StatusLabel.text = "Attaching %s..." % a_name
	_refresh_slot_buttons()
	return true


func _finish_anim() -> void:
	_anim_active = false
	if _anim_part != null and is_instance_valid(_anim_part):
		_anim_part.queue_free()
	_anim_part = null
	if _preview_gun != null and _gunsmith != null:
		_gunsmith.mount_on(_preview_gun)
	_refresh_all()
	emit_signal("loadout_changed", weapon_id, current_loadout())
	var eff: Dictionary = _gunsmith.effective_weapon()
	$Margin/Main/Content/Left/StatusLabel.text = "Done — Zoom x%.1f  |  Aim FOV %.1f deg  |  Recoil %.3f" % [float(eff.get("zoom", 1.0)), _gunsmith.aim_fov(), float(eff.get("recoil_kick", 0.0))]


func _process(delta: float) -> void:
	if not _anim_active:
		return
	_anim_t += delta
	var pose: Dictionary = Gunsmith.attach_animation_pose(_anim_t, _anim_slot)
	if _preview_gun != null:
		_preview_gun.position = pose["gun_offset"]
		_preview_gun.rotation = pose["gun_rotation"]
	if _anim_part != null and is_instance_valid(_anim_part):
		_anim_part.visible = bool(pose["part_visible"])
		_anim_part.position = pose["part_offset"]
	if _anim_t >= Gunsmith.ATTACH_DURATION:
		if _preview_gun != null:
			_preview_gun.position = Vector3.ZERO
			_preview_gun.rotation = Vector3.ZERO
		_finish_anim()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			close()
			get_viewport().set_input_as_handled()


func close() -> void:
	Input.mouse_mode = _prev_mouse_mode
	emit_signal("closed")
	queue_free()


# ----------------------------------------------------------------
# 3D preview
# ----------------------------------------------------------------

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.55
	m.metallic = 0.45
	return m


func _preview_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_preview_gun() -> void:
	if _preview_gun != null and is_instance_valid(_preview_gun):
		# Immediate free (not queue_free): setup() can be called
		# twice in the same frame (default in _ready, then the
		# opener's setup) and a deferred free would leave two
		# preview guns alive at once.
		_preview_gun.free()
	_preview_gun = null
	var gun := Node3D.new()
	gun.name = "PreviewGun"
	_preview_root.add_child(gun)
	_preview_gun = gun
	var dark := Color(0.12, 0.12, 0.12)
	var steel := Color(0.20, 0.20, 0.21)
	var wood := Color(0.35, 0.24, 0.14)
	# Per-family silhouette (same receiver-centre origin, +Z =
	# muzzle, as Attachments.PART_OFFSETS assumes).
	var recv_len: float = 0.70
	var barrel_len: float = 0.45
	var barrel_z: float = 0.55
	match weapon_id:
		"sniper":
			recv_len = 1.00
			barrel_len = 0.62
			barrel_z = 0.78
		"pistol":
			recv_len = 0.45
			barrel_len = 0.22
			barrel_z = 0.32
		"shotgun":
			barrel_len = 0.55
			barrel_z = 0.62
		"lmg":
			recv_len = 0.85
			barrel_len = 0.55
			barrel_z = 0.68
	_preview_box(gun, Vector3(0.09, 0.12, recv_len), Vector3.ZERO, dark)
	var barrel := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.028
	cyl.bottom_radius = 0.028
	cyl.height = barrel_len
	barrel.mesh = cyl
	barrel.rotation.x = PI / 2.0
	barrel.position = Vector3(0, 0.01, barrel_z)
	barrel.material_override = _mat(steel)
	gun.add_child(barrel)
	_preview_box(gun, Vector3(0.07, 0.11, 0.25), Vector3(0, 0.0, -recv_len / 2.0 - 0.08), wood if weapon_id == "shotgun" else dark)
	_preview_box(gun, Vector3(0.05, 0.11, 0.06), Vector3(0, -0.10, -0.08), dark)
	_preview_box(gun, Vector3(0.06, 0.18, 0.10), Vector3(0, -0.13, 0.0), steel)
	if _gunsmith != null:
		_gunsmith.mount_on(gun)


func _on_preview_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_preview_root.rotation.y += mm.relative.x * 0.01
		_preview_root.rotation.x = clampf(_preview_root.rotation.x + mm.relative.y * 0.005, -0.5, 0.5)


# ----------------------------------------------------------------
# Stats / slots / attachment list
# ----------------------------------------------------------------

func _build_stat_rows() -> void:
	var list: VBoxContainer = $Margin/Main/Content/Right/StatsList
	for child in list.get_children():
		child.queue_free()
	_stat_rows.clear()
	for row in STAT_ROWS:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		var name_l := Label.new()
		name_l.text = String(row["label"])
		name_l.custom_minimum_size = Vector2(86, 0)
		hb.add_child(name_l)
		var bar := ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 1.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(150, 14)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(bar)
		var val_l := Label.new()
		val_l.custom_minimum_size = Vector2(70, 0)
		hb.add_child(val_l)
		var delta_l := Label.new()
		delta_l.custom_minimum_size = Vector2(64, 0)
		hb.add_child(delta_l)
		list.add_child(hb)
		_stat_rows[String(row["key"])] = {"bar": bar, "value": val_l, "delta": delta_l, "row": row}


func _build_slot_buttons() -> void:
	var grid: GridContainer = $Margin/Main/SlotsGrid
	for child in grid.get_children():
		child.queue_free()
	_slot_buttons.clear()
	for slot in Attachments.SLOTS:
		var b := Button.new()
		b.toggle_mode = true
		# Clip the text: without this the longest part name sets
		# the whole column's minimum width and the layout
		# overflows a 1280x720 window (measured: 1507 px wide).
		# clip_text collapses the minimum width to ~8 px, so the
		# button ALSO needs EXPAND_FILL, or the GridContainer
		# leaves every column at that 8 px minimum (measured).
		b.clip_text = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_slot_pressed.bind(slot))
		grid.add_child(b)
		_slot_buttons[slot] = b


func _on_slot_pressed(slot: String) -> void:
	_selected_slot = slot
	_refresh_slot_buttons()
	_refresh_attach_list()


func _fmt_stat(row: Dictionary, value: float) -> String:
	if bool(row.get("as_shots_per_sec", false)):
		return row["fmt"] % (1.0 / maxf(value, 0.001))
	if bool(row.get("as_mrad", false)):
		return row["fmt"] % (value * 1000.0)
	if bool(row.get("as_pct", false)):
		return row["fmt"] % (value * 100.0)
	if String(row["key"]) == "mag":
		return row["fmt"] % int(round(value))
	return row["fmt"] % value


func _stat_value(w: Dictionary, key: String) -> float:
	match key:
		"fire_rate":
			return 1.0 / maxf(float(w.get("fire_rate", 0.12)), 0.001)
		"move_mult":
			return float(w.get("move_mult", 1.0))
		"ads_mult":
			return float(w.get("ads_mult", 1.0))
		"zoom":
			return float(w.get("zoom", 1.0))
		_:
			return float(w.get(key, 0.0))


func _refresh_stats() -> void:
	if _gunsmith == null:
		return
	var base: Dictionary = _gunsmith.base_weapon
	var eff: Dictionary = _gunsmith.effective_weapon()
	for key in _stat_rows.keys():
		var entry: Dictionary = _stat_rows[key]
		var row: Dictionary = entry["row"]
		var b0: float = _stat_value(base, key)
		var b1: float = _stat_value(eff, key)
		var bar: ProgressBar = entry["bar"]
		var maxv: float = float(row["max"])
		var frac: float = clampf(b1 / maxv, 0.0, 1.0)
		if bool(row["invert"]):
			frac = 1.0 - frac
		bar.value = frac
		(entry["value"] as Label).text = _fmt_stat(row, b1)
		var delta_l: Label = entry["delta"]
		if key == "damage":
			delta_l.text = "fixed"
			delta_l.add_theme_color_override("font_color", GREY)
		elif is_equal_approx(b0, b1):
			delta_l.text = "—"
			delta_l.add_theme_color_override("font_color", GREY)
		else:
			var pct: float = (b1 - b0) / maxf(absf(b0), 0.001) * 100.0
			var better: bool = (pct > 0.0) == bool(row["better_up"])
			delta_l.text = "%s%d%%" % ["+" if pct > 0.0 else "", int(round(pct))]
			delta_l.add_theme_color_override("font_color", GREEN if better else RED)


func _refresh_slot_buttons() -> void:
	if _gunsmith == null:
		return
	for slot in _slot_buttons.keys():
		var b: Button = _slot_buttons[slot]
		var att_id: String = _gunsmith.get_attachment(slot)
		var att_name: String = String(Attachments.get_attachment(att_id).get("name", att_id))
		b.text = "%s: %s" % [String(Attachments.SLOT_NAMES.get(slot, slot)), att_name]
		b.tooltip_text = "%s — %s" % [String(Attachments.SLOT_NAMES.get(slot, slot)), att_name]
		b.button_pressed = (slot == _selected_slot)
		b.disabled = not _gunsmith.has_slots()


func _refresh_attach_list() -> void:
	var list: VBoxContainer = $Margin/Main/AttachList
	for child in list.get_children():
		child.queue_free()
	var title: Label = $Margin/Main/AttachTitle
	if _gunsmith == null:
		return
	if not _gunsmith.has_slots():
		title.text = "ATTACHMENTS — this weapon has no gunsmith slots"
		return
	title.text = "ATTACHMENTS — %s" % String(Attachments.SLOT_NAMES.get(_selected_slot, _selected_slot))
	var mounted: String = _gunsmith.get_attachment(_selected_slot)
	for a in Attachments.compatible_attachments(weapon_id, _selected_slot):
		var att_id: String = String(a["id"])
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		var mark: String = "● " if att_id == mounted else ""
		b.text = "%s%s — %s" % [mark, String(a["name"]), Attachments.delta_summary(att_id)]
		b.tooltip_text = "%s\n%s" % [String(a["name"]), String(a.get("desc", ""))]
		b.pressed.connect(_on_attachment_chosen.bind(_selected_slot, att_id))
		list.add_child(b)


func _on_attachment_chosen(slot: String, attachment_id: String) -> void:
	equip(slot, attachment_id)


func _refresh_all() -> void:
	_refresh_stats()
	_refresh_slot_buttons()
	_refresh_attach_list()
