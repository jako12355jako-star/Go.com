extends CanvasLayer
## Touch controls + in-game HUD responsive polish (Desert Storm).
##
## Two jobs, one layer (this is the only new script Phase 2 allows):
##  1. REAL touch controls — on-screen virtual joystick (left) for
##     movement, action buttons (right) for fire / aim / jump /
##     crouch / reload / grenade / interact / sprint, and a
##     drag-to-look area on the right half of the screen.
##     Movement drives player.touch_move DIRECTLY (player.gd adds
##     it to Input.get_vector): the input map in project.godot has
##     a 0.5 deadzone on all four move actions, so the old path
##     (Input.action_press with the stick strength) was swallowed
##     by Input.get_vector for the whole first half of the stick
##     travel — the character did not move until the stick was
##     pushed past ~50%. Buttons still use Input.action_press /
##     release (button actions are not deadzone-gated for
##     is_action_pressed). Drag-to-look calls
##     player.apply_touch_look directly: the old path fed a
##     synthetic InputEventMouseMotion through
##     Input.parse_input_event, which never reaches
##     player._unhandled_input, so drag-to-look did nothing.
##     Keyboard/mouse controls are untouched.
##     Layout follows research-reference/reference-summary.md §2b:
##     joystick centre (10% W, 78% H), fire (88%, 70%); button
##     diameters scale with screen HEIGHT (the stable dimension in
##     landscape) with phone/tablet caps, never with width.
##     Shown on any touchscreen device, on any mobile device
##     (OS.has_feature("mobile")), or when the "touch_controls"
##     toggle in the menu settings is on — no settings visit is
##     needed to move on a phone.
##  2. HUD polish — world.gd builds the HUD in code and this script
##     must not rename or remove any of its nodes, so it re-anchors
##     the existing HUD labels/panels for phone aspect ratios,
##     adds readable backing panels, and colour-codes health/ammo.
##     Every HUD node name world.gd references is kept intact.

const SETTINGS_PATH := "user://settings.cfg"
const STICK_DEADZONE := 0.12 # <= 12% of stick travel (reference spec §3f)
const STICK_TRAVEL_FRAC := 0.31 # knob travel as a fraction of base diameter

var _touch_wanted: bool = false
var _stick_base: Control = null
var _stick_knob: Panel = null
var _stick_active: bool = false
var _stick_touch_id: int = -2 # -1 = mouse drag, >= 0 = screen touch index
var _stick_scale: float = 1.0 # height-based scale (viewport height / 720)
var _stick_base_size: Vector2 = Vector2(150, 150) # set in _layout_touch
var _stick_travel: float = 46.0 # px the knob may travel; set in _layout_touch
var _local_player_cache: Node = null
var _look_area: Control = null
var _look_dragging: bool = false
var _look_touch_id: int = -2
var _sprint_on: bool = false
var _sprint_button: Button = null
var _pause_button: Button = null
var _hint_label: Label = null
var _hint_time: float = 0.0
var _buttons: Dictionary = {} # action name -> Button
var _poll_timer: float = 0.0

# HUD polish refs (found by text/position on first pass; world.gd
# keeps owning the nodes, this only re-anchors and re-colours them).
var _hud: CanvasLayer = null
var _hud_refs: Dictionary = {}
var _hud_panels: Array[Panel] = []
var _hud_ready: bool = false
var _num_re: RegEx = null


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_touch_wanted = _touch_enabled()
	_num_re = RegEx.new()
	_num_re.compile("\\d+")
	_build_touch_ui()
	_layout_touch()
	get_viewport().size_changed.connect(_on_viewport_resized)
	# HUD is built by world.gd in its own _ready (parent runs first),
	# so it already exists here; defer one frame to be safe.
	_polish_hud.call_deferred()


func _touch_enabled() -> bool:
	# On first launch on a phone the controls must already be
	# there: no settings visit, no toggle. Touchscreen detection
	# is the primary signal; OS.has_feature("mobile") is the
	# belt-and-braces fallback in case a device ever reports no
	# touchscreen (if it failed, the whole touch UI was invisible
	# and the character could not move at all).
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("mobile"):
		return true
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		return bool(cfg.get_value("settings", "touch_controls", false))
	return false


## The local player: world.gd exposes it as `local_player`;
## anything else (tests, future scenes) falls back to the player
## group + is_local_player(). Cached, re-resolved if freed.
func _local_player() -> Node:
	if _local_player_cache != null and is_instance_valid(_local_player_cache):
		return _local_player_cache
	var parent: Node = get_parent()
	if parent != null and parent.get("local_player") != null:
		var lp: Node = parent.get("local_player")
		if is_instance_valid(lp):
			_local_player_cache = lp
			return lp
	for node in get_tree().get_nodes_in_group("player"):
		if node.has_method("is_local_player") and bool(node.call("is_local_player")):
			_local_player_cache = node
			return node
	return null


# ---------------------------------------------------------------- touch UI

func _circle_stylebox(bg: Color, border: Color, border_width: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(999)
	style.content_margin_left = 4
	style.content_margin_right = 4
	return style


func _rect_stylebox(bg: Color, border: Color, radius: int = 10, border_width: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	return style


func _build_touch_ui() -> void:
	# --- Look area: right ~55% of the screen, drag to look. ---
	_look_area = Control.new()
	_look_area.name = "LookArea"
	_look_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	_look_area.anchor_left = 0.45
	_look_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_look_area.gui_input.connect(_on_look_gui_input)
	add_child(_look_area)
	# --- Virtual joystick (bottom-left). ---
	_stick_base = Control.new()
	_stick_base.name = "MoveStick"
	_stick_base.mouse_filter = Control.MOUSE_FILTER_STOP
	_stick_base.gui_input.connect(_on_stick_gui_input)
	add_child(_stick_base)
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.add_theme_stylebox_override("panel", _circle_stylebox(Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.35), 3))
	_stick_base.add_child(ring)
	_stick_knob = Panel.new()
	_stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_knob.add_theme_stylebox_override("panel", _circle_stylebox(Color(1, 1, 1, 0.28), Color(1, 1, 1, 0.6), 2))
	_stick_base.add_child(_stick_knob)
	# --- Action buttons (bottom-right cluster). ---
	# name, text, action, mode ("hold" / "tap" / "toggle"), icon.
	# F2: every touch button gets its icon from res://assets/icons/.
	# Icon-only circles (genre convention, matches concept art): the
	# old 3-4 letter abbreviations ("GRND") overflowed the small
	# circles and grew them past their layout size. Positions and
	# diameters below are UNCHANGED (A2's verified layout).
	var defs: Array = [
		["fire", "FIRE", "shoot", "hold", "fire"],
		["jump", "JUMP", "jump", "tap", "jump"],
		["aim", "AIM", "aim", "hold", "crosshair"],
		["crouch", "DUCK", "crouch", "hold", "crouch"],
		["reload", "RLD", "reload", "tap", "reload"],
		["grenade", "GRND", "grenade", "tap", "grenade"],
		["interact", "USE", "interact", "tap", "pickup"],
		["sprint", "RUN", "sprint", "toggle", "sprint"],
	]
	for d in defs:
		var b := Button.new()
		b.name = "TouchBtn_" + String(d[0])
		b.text = "" # icon-only: text abbreviations overflowed the circles
		b.tooltip_text = String(d[1])
		b.focus_mode = Control.FOCUS_NONE
		b.icon = UiTheme.icon(String(d[4]))
		b.expand_icon = true
		b.add_theme_font_override("font", UiTheme.font_semi())
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		b.add_theme_constant_override("shadow_offset_x", 1)
		b.add_theme_constant_override("shadow_offset_y", 1)
		var is_fire: bool = String(d[0]) == "fire"
		b.add_theme_stylebox_override("normal", _circle_stylebox(
			Color(0.75, 0.25, 0.15, 0.55) if is_fire else Color(0.05, 0.07, 0.10, 0.55),
			Color(1.0, 0.55, 0.35, 0.9) if is_fire else Color(0.95, 0.8, 0.4, 0.7), 2))
		b.add_theme_stylebox_override("pressed", _circle_stylebox(
			Color(0.95, 0.4, 0.2, 0.8) if is_fire else Color(0.85, 0.65, 0.25, 0.8),
			Color.WHITE, 2))
		var action: StringName = StringName(String(d[2]))
		var mode: String = String(d[3])
		match mode:
			"hold":
				b.button_down.connect(func() -> void: Input.action_press(action))
				b.button_up.connect(func() -> void: Input.action_release(action))
			"tap":
				b.button_down.connect(func() -> void: _tap_action(action))
			"toggle":
				b.button_down.connect(_on_sprint_toggle)
		add_child(b)
		_buttons[String(d[0])] = b
	_sprint_button = _buttons["sprint"]
	# --- Pause button (bottom-centre; phones have no Esc key). ---
	_pause_button = Button.new()
	_pause_button.name = "TouchBtn_pause"
	_pause_button.text = ""
	_pause_button.tooltip_text = "Pause"
	_pause_button.icon = UiTheme.icon("pause")
	_pause_button.expand_icon = true
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.add_theme_font_size_override("font_size", 20)
	_pause_button.add_theme_color_override("font_color", Color.WHITE)
	_pause_button.add_theme_stylebox_override("normal", _rect_stylebox(Color(0.05, 0.07, 0.10, 0.55), Color(0.95, 0.8, 0.4, 0.7)))
	_pause_button.add_theme_stylebox_override("pressed", _rect_stylebox(Color(0.85, 0.65, 0.25, 0.8), Color.WHITE))
	_pause_button.button_down.connect(func() -> void: _tap_action("pause"))
	add_child(_pause_button)
	# --- First-run hint (fades away). ---
	_hint_label = Label.new()
	_hint_label.name = "TouchHint"
	_hint_label.text = "Left stick: move  •  Drag right side: look  •  Red button: fire"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_override("font", UiTheme.font_semi())
	_hint_label.add_theme_font_size_override("font_size", 16)
	_hint_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	_hint_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_hint_label.add_theme_constant_override("shadow_offset_x", 1)
	_hint_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_hint_label)
	_update_touch_visibility()


func _layout_touch() -> void:
	# Layout per research-reference/reference-summary.md §2b/§3b:
	# positions are % of the viewport; sizes scale with screen
	# HEIGHT (stable in landscape) with caps, never with width,
	# so buttons keep the same physical size on a tablet.
	# Design canvas 1280x720: joystick base Ø150, fire Ø130,
	# jump/aim/crouch Ø72, reload/grenade/interact/sprint Ø64.
	# Two positions differ from the spec table by 2% so the
	# Ø130 fire button does not overlap its neighbours:
	# crouch (82%, 68%) -> (80%, 68%), reload (76%, 58%) ->
	# (74%, 60%). All other positions match the spec exactly.
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var s: float = clampf(vp.y / 720.0, 0.65, 1.5)
	_stick_scale = s
	# Joystick: centre (10% W, 78% H).
	var base_d: float = _scaled_size(150.0, 120.0, 190.0)
	_stick_base_size = Vector2(base_d, base_d)
	_stick_travel = base_d * STICK_TRAVEL_FRAC
	_place_centred(_stick_base, vp.x * 0.10, vp.y * 0.78, base_d)
	var knob_d: float = _scaled_size(84.0, 56.0, 110.0)
	_stick_knob.size = Vector2(knob_d, knob_d)
	_stick_knob.position = (_stick_base_size - Vector2(knob_d, knob_d)) * 0.5
	# Buttons: centre (% of viewport), design diameter, min/max px.
	# [key, cx_frac, cy_frac, design_d, min_d, max_d]
	var table: Array = [
		["fire", 0.88, 0.70, 130.0, 96.0, 160.0],
		["jump", 0.90, 0.50, 72.0, 64.0, 90.0],
		["aim", 0.80, 0.55, 72.0, 64.0, 90.0],
		["crouch", 0.80, 0.68, 72.0, 64.0, 90.0],
		["reload", 0.74, 0.60, 64.0, 56.0, 80.0],
		["grenade", 0.70, 0.40, 64.0, 56.0, 80.0],
		["interact", 0.78, 0.82, 64.0, 56.0, 80.0],
		["sprint", 0.62, 0.72, 64.0, 56.0, 80.0],
	]
	for row in table:
		var b: Button = _buttons[String(row[0])]
		var d: float = _scaled_size(float(row[3]), float(row[4]), float(row[5]))
		_place_centred(b, vp.x * float(row[1]), vp.y * float(row[2]), d)
		# Font proportional to the button: a fixed 20*s font made
		# "GRND" wider than the Ø64 small buttons, and Control
		# clamps size to its combined minimum size, so the button
		# grew past its circle (verified headless: grenade d=94).
		b.add_theme_font_size_override("font_size", clampi(int(round(d * 0.28)), 12, 24))
	# Pause: bottom-centre (spec §2b wants a top-right gear, but
	# the minimap owns the top-right corner — keep it clear).
	_pause_button.anchor_left = 0.5
	_pause_button.anchor_top = 1.0
	_pause_button.anchor_right = 0.5
	_pause_button.anchor_bottom = 1.0
	_pause_button.offset_left = -38.0 * s
	_pause_button.offset_top = -64.0 * s
	_pause_button.offset_right = 38.0 * s
	_pause_button.offset_bottom = -16.0 * s
	# Hint: top-centre, under the zone label.
	_hint_label.anchor_left = 0.5
	_hint_label.anchor_top = 0.0
	_hint_label.anchor_right = 0.5
	_hint_label.anchor_bottom = 0.0
	_hint_label.offset_left = -340.0
	_hint_label.offset_top = 48.0
	_hint_label.offset_right = 340.0
	_hint_label.offset_bottom = 76.0
	if _hud_ready:
		_layout_hud()


## Button diameter: design px scaled by viewport height, clamped
## to [min_px, max_px] so a tablet does not grow giant buttons
## (reference spec §3b scaling rule; minimums keep every touch
## target comfortably above the 48 dp floor).
func _scaled_size(design_px: float, min_px: float, max_px: float) -> float:
	return clampf(design_px * _stick_scale, min_px, max_px)


## Place a control by its centre in absolute viewport px
## (anchors 0,0 so it never stretches on resize; _layout_touch
## re-runs on viewport resize).
func _place_centred(ctrl: Control, cx: float, cy: float, size_px: float) -> void:
	ctrl.anchor_left = 0.0
	ctrl.anchor_top = 0.0
	ctrl.anchor_right = 0.0
	ctrl.anchor_bottom = 0.0
	ctrl.offset_left = cx - size_px * 0.5
	ctrl.offset_top = cy - size_px * 0.5
	ctrl.offset_right = cx + size_px * 0.5
	ctrl.offset_bottom = cy + size_px * 0.5


# ---------------------------------------------------------------- input injection

func _tap_action(action: StringName) -> void:
	# One-shot actions (jump / reload / grenade / interact / pause)
	# use is_action_just_pressed in player.gd / world.gd, so hold the
	# press for a few frames instead of releasing in the same frame.
	Input.action_press(action)
	get_tree().create_timer(0.12, true).timeout.connect(func() -> void: Input.action_release(action))


func _on_sprint_toggle() -> void:
	_sprint_on = not _sprint_on
	if _sprint_on:
		Input.action_press("sprint")
		_sprint_button.icon = UiTheme.icon("check")
	else:
		Input.action_release("sprint")
		_sprint_button.icon = UiTheme.icon("sprint")


func _apply_stick(v: Vector2) -> void:
	# v: -1..1, up = forward. Drives player.touch_move DIRECTLY
	# (player.gd adds it to Input.get_vector) instead of pressing
	# the move actions: the input map in project.godot has a 0.5
	# deadzone on all four move actions, so the old path
	# (Input.action_press with the stick strength) was swallowed
	# by Input.get_vector for the whole first half of the stick
	# travel — verified headless: action_press(move_forward, 0.3)
	# gives get_vector (0, 0) and the character does not move.
	# touch_move bypasses that deadzone, so movement starts the
	# same frame the stick leaves its own 12% dead zone.
	# Keyboard/WASD still uses get_vector and is untouched.
	var player: Node = _local_player()
	if player != null:
		player.set("touch_move", v)
	# Full forward deflection = sprint (reference spec §3f); the
	# RUN toggle still works independently (see _on_sprint_toggle).
	if not _sprint_on:
		if v.length() >= 0.95 and v.y < -0.5:
			Input.action_press("sprint")
		else:
			Input.action_release("sprint")


func _release_stick() -> void:
	_stick_active = false
	_stick_touch_id = -2
	_apply_stick(Vector2.ZERO)
	if _stick_knob != null:
		_stick_knob.position = (_stick_base_size - _stick_knob.size) * 0.5


func _on_stick_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not _stick_active:
			_stick_active = true
			_stick_touch_id = event.index
			_update_stick_from_local(event.position)
		elif not event.pressed and _stick_active and event.index == _stick_touch_id:
			_release_stick()
	elif event is InputEventScreenDrag:
		if _stick_active and event.index == _stick_touch_id:
			_update_stick_from_local(event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and not _stick_active:
				_stick_active = true
				_stick_touch_id = -1
				_update_stick_from_local(event.position)
			elif not event.pressed and _stick_active and _stick_touch_id == -1:
				_release_stick()
	elif event is InputEventMouseMotion:
		if _stick_active and _stick_touch_id == -1:
			_update_stick_from_local(event.position)


func _update_stick_from_local(local_pos: Vector2) -> void:
	if _stick_base == null or _stick_knob == null:
		return
	var center: Vector2 = _stick_base_size * 0.5
	var travel: float = _stick_travel
	var offset: Vector2 = local_pos - center
	if offset.length() > travel:
		offset = offset.normalized() * travel
	_stick_knob.position = center + offset - _stick_knob.size * 0.5
	var v: Vector2 = offset / travel
	if v.length() < STICK_DEADZONE:
		v = Vector2.ZERO
	_apply_stick(v)


func _on_look_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not _look_dragging:
			_look_dragging = true
			_look_touch_id = event.index
		elif not event.pressed and _look_dragging and event.index == _look_touch_id:
			_look_dragging = false
			_look_touch_id = -2
	elif event is InputEventScreenDrag:
		if _look_dragging and event.index == _look_touch_id:
			_inject_look(event.relative)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and not _look_dragging:
				_look_dragging = true
				_look_touch_id = -1
			elif not event.pressed and _look_dragging and _look_touch_id == -1:
				_look_dragging = false
				_look_touch_id = -2
	elif event is InputEventMouseMotion:
		if _look_dragging and _look_touch_id == -1:
			_inject_look(event.relative)


func _inject_look(relative: Vector2) -> void:
	# Direct call to player.apply_touch_look: the old path fed a
	# synthetic InputEventMouseMotion through Input.parse_input_event,
	# which never reaches player._unhandled_input, so drag-to-look
	# did nothing (verified headless: rot_y delta 0 after
	# _inject_look(120, -40)). Mouse look is untouched.
	var player: Node = _local_player()
	if player != null and player.has_method("apply_touch_look"):
		player.call("apply_touch_look", relative)


# ---------------------------------------------------------------- visibility

func _panels_open() -> bool:
	# Pause / winner panels (HUD) or the chat panel: touch controls
	# must not sit on top of their buttons / text field.
	if _hud != null:
		for child in _hud.get_children():
			if child is PanelContainer and child.visible:
				return true
	var chat: Node = get_parent().get_node_or_null("Chat") if get_parent() != null else null
	if chat != null and bool(chat.get("_visible_chat")):
		return true
	return false


func _update_touch_visibility() -> void:
	var show: bool = _touch_wanted and not get_tree().paused and not _panels_open()
	visible = show
	if not show and _stick_active:
		_release_stick()
	if not show and _sprint_on:
		_sprint_on = false
		Input.action_release("sprint")
		if _sprint_button != null:
			_sprint_button.icon = UiTheme.icon("sprint")


func _process(delta: float) -> void:
	_hint_time += delta
	if _hint_label != null and _hint_label.visible:
		if _hint_time > 5.0: # 5-second first-match hint (reference spec §3a.3)
			_hint_label.modulate.a = maxf(0.0, _hint_label.modulate.a - delta * 0.5)
			if _hint_label.modulate.a <= 0.0:
				_hint_label.visible = false
	_poll_timer += delta
	if _poll_timer >= 0.25:
		_poll_timer = 0.0
		_update_touch_visibility()
		if not _hud_ready:
			_polish_hud()
		elif _hud_ready:
			_poll_hud_colours()


func _on_viewport_resized() -> void:
	_layout_touch()


# ---------------------------------------------------------------- HUD polish
# world.gd owns every HUD node; this only re-anchors the existing
# nodes for phone aspect ratios and adds backing panels. No node is
# renamed, removed, or re-created, so world.gd keeps working.

func _polish_hud() -> void:
	if _hud_ready:
		return
	var parent: Node = get_parent()
	if parent == null:
		return
	_hud = parent.get_node_or_null("HUD") as CanvasLayer
	if _hud == null:
		return
	for child in _hud.get_children():
		if child is Label:
			var label: Label = child
			var t: String = label.text
			if t == "+":
				_hud_refs["crosshair"] = label
			elif t.begins_with("Health"):
				_hud_refs["health"] = label
			elif t.begins_with("Shield"):
				_hud_refs["shield"] = label
			elif t.begins_with("Ammo"):
				_hud_refs["ammo"] = label
			elif t.begins_with("Grenades"):
				_hud_refs["grenades"] = label
			elif t.begins_with("Zone"):
				_hud_refs["zone"] = label
			elif t.begins_with("Alive"):
				_hud_refs["alive"] = label
			elif t.begins_with("Players:"):
				_hud_refs["team"] = label
			elif t.contains(":") and t.length() <= 6:
				_hud_refs["timer"] = label
			elif label.position.y > 550.0 and label.position.x > 900.0:
				_hud_refs["weapon"] = label
		elif child is VBoxContainer:
			_hud_refs["killfeed"] = child
		elif child is Control and child.has_method("set_world_data"):
			_hud_refs["minimap"] = child
	if _hud_refs.is_empty():
		return
	# Backing panels (added behind the labels) for readability.
	_hud_panels.clear()
	for panel_key in ["health_panel", "ammo_panel", "team_panel"]:
		var p := Panel.new()
		p.name = "TouchPolish_" + panel_key
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", _rect_stylebox(Color(0.04, 0.05, 0.08, 0.55), Color(1, 1, 1, 0.12), 10, 1))
		_hud.add_child(p)
		_hud.move_child(p, 0)
		_hud_panels.append(p)
	_hud_ready = true
	_layout_hud()


func _place(ctrl: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, orr: float, ob: float) -> void:
	ctrl.anchor_left = al
	ctrl.anchor_top = at
	ctrl.anchor_right = ar
	ctrl.anchor_bottom = ab
	ctrl.offset_left = ol
	ctrl.offset_top = ot
	ctrl.offset_right = orr
	ctrl.offset_bottom = ob


func _layout_hud() -> void:
	if not _hud_ready:
		return
	# F2: Rajdhani Bold on every HUD label (world.gd still owns the
	# nodes and their text; this only restyles them).
	for key in _hud_refs.keys():
		var node: Node = _hud_refs[key]
		if node is Label:
			(node as Label).add_theme_font_override("font", UiTheme.font_bold())
	# R5 §1.2: Chakra Petch for timers/countdowns (zone + match timer).
	if _hud_refs.has("timer"):
		(_hud_refs["timer"] as Label).add_theme_font_override("font", UiTheme.chakra_semi())
	if _hud_refs.has("zone"):
		(_hud_refs["zone"] as Label).add_theme_font_override("font", UiTheme.chakra_semi())
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var fs: float = clampf(vp.y / 720.0, 0.85, 1.6)
	var minimap_size: float = clampf(vp.y * 0.30, 150.0, 260.0)
	if _hud_refs.has("crosshair"):
		var c: Label = _hud_refs["crosshair"]
		_place(c, 0.5, 0.5, 0.5, 0.5, -24, -24, 24, 24)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_theme_font_size_override("font_size", int(round(30.0 * fs)))
	if _hud_refs.has("health"):
		var h: Label = _hud_refs["health"]
		_place(h, 0.0, 1.0, 0.0, 1.0, 28, -96, 228, -64)
		h.add_theme_font_size_override("font_size", int(round(24.0 * fs)))
	if _hud_refs.has("shield"):
		var sh: Label = _hud_refs["shield"]
		_place(sh, 0.0, 1.0, 0.0, 1.0, 28, -64, 228, -36)
		sh.add_theme_font_size_override("font_size", int(round(20.0 * fs)))
		sh.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
	if _hud_panels.size() > 0:
		_place(_hud_panels[0], 0.0, 1.0, 0.0, 1.0, 16, -108, 240, -24)
	if _hud_refs.has("weapon"):
		var w: Label = _hud_refs["weapon"]
		_place(w, 1.0, 1.0, 1.0, 1.0, -272, -112, -28, -82)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		w.add_theme_font_size_override("font_size", int(round(18.0 * fs)))
	if _hud_refs.has("ammo"):
		var a: Label = _hud_refs["ammo"]
		_place(a, 1.0, 1.0, 1.0, 1.0, -272, -82, -28, -44)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		a.add_theme_font_size_override("font_size", int(round(26.0 * fs)))
	if _hud_refs.has("grenades"):
		var g: Label = _hud_refs["grenades"]
		_place(g, 1.0, 1.0, 1.0, 1.0, -272, -44, -28, -18)
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		g.add_theme_font_size_override("font_size", int(round(18.0 * fs)))
	if _hud_panels.size() > 1:
		_place(_hud_panels[1], 1.0, 1.0, 1.0, 1.0, -284, -124, -16, -12)
	if _hud_refs.has("zone"):
		var z: Label = _hud_refs["zone"]
		_place(z, 0.5, 0.0, 0.5, 0.0, -280, 12, 280, 40)
		z.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		z.add_theme_font_size_override("font_size", int(round(20.0 * fs)))
	if _hud_refs.has("timer"):
		var t: Label = _hud_refs["timer"]
		_place(t, 0.0, 0.0, 0.0, 0.0, 16, 12, 140, 44)
		t.add_theme_font_size_override("font_size", int(round(22.0 * fs)))
	if _hud_refs.has("alive"):
		var al: Label = _hud_refs["alive"]
		_place(al, 1.0, 0.0, 1.0, 0.0, -160, 12, -16, 44)
		al.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		al.add_theme_font_size_override("font_size", int(round(22.0 * fs)))
	if _hud_refs.has("team"):
		var tm: Label = _hud_refs["team"]
		_place(tm, 0.0, 0.0, 0.0, 0.0, 16, 48, 476, 128)
		tm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tm.add_theme_font_size_override("font_size", int(round(16.0 * fs)))
	if _hud_panels.size() > 2:
		_place(_hud_panels[2], 0.0, 0.0, 0.0, 0.0, 8, 42, 488, 134)
	if _hud_refs.has("minimap"):
		var m: Control = _hud_refs["minimap"]
		_place(m, 1.0, 0.0, 1.0, 0.0, -16.0 - minimap_size, 52, -16, 52 + minimap_size)
	if _hud_refs.has("killfeed"):
		var k: Control = _hud_refs["killfeed"]
		_place(k, 1.0, 0.0, 1.0, 0.0, -330, 60 + minimap_size, -16, 280 + minimap_size)


func _poll_hud_colours() -> void:
	# Health: white > 50, amber 26-50, red <= 25. Ammo: red at 0.
	if _hud_refs.has("health"):
		var h: Label = _hud_refs["health"]
		var hp: int = _first_int(h.text, 100)
		if hp <= 25:
			h.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
		elif hp <= 50:
			h.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
		else:
			h.add_theme_color_override("font_color", Color(0.65, 1.0, 0.65))
	if _hud_refs.has("ammo"):
		var a: Label = _hud_refs["ammo"]
		var mag: int = _first_int(a.text, -1)
		if mag == 0:
			a.add_theme_color_override("font_color", Color(1.0, 0.4, 0.35))
		else:
			a.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))


func _first_int(text: String, fallback: int) -> int:
	var m: RegExMatch = _num_re.search(text)
	if m != null:
		return int(m.get_string())
	return fallback
