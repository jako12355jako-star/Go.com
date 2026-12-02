extends CanvasLayer
class_name FollowerHud
## Follower list display — self-contained CanvasLayer.
## WIRING (integration step, one line in world.gd _build_hud or
## in civilian_manager.gd, which already does it):
##   var hud := FollowerHud.new()
##   hud.name = "FollowerHud"
##   add_child(hud)   # parent: the World node (or the HUD CanvasLayer's parent)
## Then call hud.update_followers(followers_array, player_coins)
## whenever the follower list changes — CivilianManager does this
## automatically. No edits to world.gd / minimap.gd are needed for
## this panel itself.
##
## Layout target (research-reference/reference-summary.md §2b):
## squad list beneath the alive counter, top-left. Anchored
## top-left with % offsets so it adapts to phone/tablet.
## Each row: follower name + kind + a health bar. Coins earned
## from civilians are shown underneath ("Coins: N").

var _panel: PanelContainer = null
var _title_label: Label = null
var _rows: VBoxContainer = null
var _coins_label: Label = null
var _last_text: String = ""


func _ready() -> void:
	layer = 6
	_panel = PanelContainer.new()
	_panel.name = "FollowerPanel"
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.position = Vector2(20, 84)
	_panel.size = Vector2(240, 90)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.55)
	style.border_color = Color(1, 1, 1, 0.3)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var vbox := VBoxContainer.new()
	vbox.name = "Rows"
	_panel.add_child(vbox)
	_title_label = _make_label("Followers (0/2)", 16)
	vbox.add_child(_title_label)
	_rows = VBoxContainer.new()
	vbox.add_child(_rows)
	_coins_label = _make_label("Coins: 0", 14)
	vbox.add_child(_coins_label)
	_panel.visible = false


func _make_label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label


## followers: Array of Civilian nodes (or dicts with
## display_name / kind / health). coins: the manager's coin total.
func update_followers(followers: Array, coins: int = 0) -> void:
	var alive_followers: Array = []
	for f in followers:
		if f == null or not is_instance_valid(f):
			continue
		if f is Node and bool(f.get("alive")):
			alive_followers.append(f)
	var key: String = "%d|%d|" % [alive_followers.size(), coins]
	for f in alive_followers:
		key += "%s:%d|" % [String(f.get("display_name")), int(f.get("health"))]
	if key == _last_text:
		return
	_last_text = key
	for child in _rows.get_children():
		child.queue_free()
	_title_label.text = "Followers (%d/2)" % alive_followers.size()
	_coins_label.text = "Coins: %d" % coins
	for f in alive_followers:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var name_label := _make_label("%s (%s)" % [String(f.get("display_name")), String(f.get("kind"))], 14)
		row.add_child(name_label)
		var bar := ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.value = float(f.get("health"))
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(80, 12)
		row.add_child(bar)
		_rows.add_child(row)
	_panel.visible = true
