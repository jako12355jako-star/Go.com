extends Control
## Main menu (F2 visual rebuild): the layout skeleton lives in
## scenes/main.tscn (background, top bar with profile/coins/settings,
## DESERT STORM title banner, two-column scroll area, settings
## overlay); this script populates the named columns and wires the
## actions. Look: Rajdhani (OFL) via UiTheme, gold accent, translucent
## gradient panels, an icon on every button, hover/press tweens,
## animated settings overlay. All lobby logic (LAN host/join,
## discovery, solo vs bots, map/character/team, settings, progression)
## is unchanged from the pre-rebuild script.
##
## Icons (res://assets/icons/): play, host, join, copy, settings,
## map, lock, character, solo, team, bot, search, check, close.

var _status_label: Label = null
var _ip_field: LineEdit = null
var _name_field: LineEdit = null
var _ip_value_label: Label = null
var _local_ips: Array[String] = []
var _discovery_list: VBoxContainer = null
var _empty_rooms_label: Label = null
var _room_buttons: Dictionary = {} # ip -> Button
var _settings_panel: PanelContainer = null
var _settings_dim: ColorRect = null
var _quality_option: OptionButton = null
var _sensitivity_slider: HSlider = null
var _sensitivity_value: Label = null
var _volume_slider: HSlider = null
var _volume_value: Label = null
var _touch_check: CheckButton = null
var _bot_option: OptionButton = null
var _level_label: Label = null
var _progress_bar: ProgressBar = null
var _stats_label: Label = null
var _top_level_label: Label = null
var _top_name_label: Label = null
var _selected_map_button: Button = null
var _selected_char: int = 1
var _selected_team: int = 0
var _char_buttons: Array[Button] = []
var _team_buttons: Array[Button] = []
var _map_buttons: Array[Button] = []


func _ready() -> void:
	# Theme: prefer the saved Theme resource (set on the scene root
	# in the .tscn); fall back to building it at runtime.
	if theme == null:
		theme = UiTheme.build_theme()
	# R5 §1.4: Rajdhani primary + Cairo fallback on every face, so
	# mixed Arabic/Latin text renders without tofu boxes.
	UiTheme.apply_fallback_chain()
	_rescale_title()
	_settings_panel = $SettingsPanel
	_settings_dim = $SettingsDim
	_settings_dim.gui_input.connect(func(_e: InputEvent) -> void: _hide_settings())
	var top_settings: Button = $TopBar/TopBarHBox/SettingsButton
	UiTheme.style_button(top_settings, "ghost", "settings")
	top_settings.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	top_settings.pressed.connect(_on_toggle_settings)
	_top_level_label = $TopBar/TopBarHBox/ProfileVBox/LevelLabel
	_top_name_label = $TopBar/TopBarHBox/ProfileVBox/NameLabel
	_build_left_column($MainScroll/MainHBox/LeftColumn)
	_build_right_column($MainScroll/MainHBox/RightColumn)
	_build_settings_panel($SettingsPanel/SettingsVBox)
	UiTheme.fade_in(self, 0.3)
	_refresh_local_ip()
	_refresh_progress()
	if Network != null:
		Network.host_found.connect(_on_host_found)
		Network.connection_failed.connect(_on_connection_failed)
		Network.room_created.connect(_on_room_created)
		Network.room_joined.connect(_on_room_joined)
		Network.start_discovery()
	get_viewport().size_changed.connect(_rescale_title)


## Title + section type scale with viewport HEIGHT (UiTheme.fs),
## so the title is not the same absolute size on 720p and 1080p.
func _rescale_title() -> void:
	var h: float = get_viewport().get_visible_rect().size.y if get_viewport() != null else 720.0
	var title: Label = $TitleBanner/TitleLabel
	title.add_theme_font_override("font", UiTheme.font_display_black())
	title.add_theme_font_size_override("font_size", UiTheme.fs(56, h))
	var sub: Label = $TitleBanner/SubtitleLabel
	sub.add_theme_font_size_override("font_size", UiTheme.fs(20, h))


# ---------------------------------------------------------------- styling helpers

## Style + icon + click sound, in one call.
func _btn(kind: String, icon_name: String = "") -> Button:
	var b := UiTheme.style_button(Button.new(), kind, icon_name)
	b.pressed.connect(func() -> void: Sfx.play_2d("ui_click"))
	return b


func _set_selected(button: Button, selected: bool) -> void:
	UiTheme.set_selected(button, selected)


func _section_label(text: String) -> Label:
	return UiTheme.section_label(text)


func _field_label(text: String) -> Label:
	return UiTheme.field_label(text)


func _card() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.panel_stylebox())
	return p


# ---------------------------------------------------------------- build (into the .tscn columns)

func _build_left_column(left: VBoxContainer) -> void:
	# Progression card: level + XP bar + career stats.
	var prog_panel := _card()
	left.add_child(prog_panel)
	var prog_vbox := VBoxContainer.new()
	prog_vbox.add_theme_constant_override("separation", 4)
	prog_panel.add_child(prog_vbox)
	_level_label = Label.new()
	_level_label.add_theme_font_override("font", UiTheme.font_semi())
	_level_label.add_theme_font_size_override("font_size", 18)
	_level_label.add_theme_color_override("font_color", UiTheme.TEXT_GREEN)
	prog_vbox.add_child(_level_label)
	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(0, 10)
	_progress_bar.max_value = 100
	_progress_bar.show_percentage = false
	_progress_bar.add_theme_stylebox_override("background", UiTheme.panel_stylebox(Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), 5, 0))
	_progress_bar.add_theme_stylebox_override("fill", UiTheme.panel_stylebox(UiTheme.GOLD_DARK, Color(0, 0, 0, 0), 5, 0))
	prog_vbox.add_child(_progress_bar)
	_stats_label = Label.new()
	_stats_label.add_theme_font_override("font", UiTheme.font_semi())
	_stats_label.add_theme_font_size_override("font_size", 16)
	_stats_label.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	prog_vbox.add_child(_stats_label)
	# Player name.
	left.add_child(_field_label("PLAYER NAME"))
	_name_field = LineEdit.new()
	_name_field.placeholder_text = "Your player name"
	_name_field.text = Network.player_name if Network != null else "Player"
	_name_field.custom_minimum_size = Vector2(0, 48)
	_name_field.add_theme_font_override("font", UiTheme.font_semi())
	_name_field.add_theme_font_size_override("font_size", 19)
	left.add_child(_name_field)
	# Primary action: solo vs bots (the big gold START of the menu).
	var solo_button := _btn("primary", "play")
	solo_button.text = "Play Solo vs Bots"
	solo_button.pressed.connect(_on_play_solo)
	left.add_child(solo_button)
	# Bots in a solo match.
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 10)
	left.add_child(bot_row)
	var bot_label := _field_label("Bots in solo match:")
	bot_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_row.add_child(bot_label)
	_bot_option = OptionButton.new()
	_bot_option.add_item("4 bots", 0)
	_bot_option.add_item("6 bots", 1)
	_bot_option.add_item("8 bots", 2)
	_bot_option.selected = 1
	_bot_option.add_theme_font_override("font", UiTheme.font_semi())
	bot_row.add_child(_bot_option)
	# LAN host.
	var host_button := _btn("secondary", "host")
	host_button.text = "Create Room  (Host LAN)"
	host_button.pressed.connect(_on_create_room)
	left.add_child(host_button)
	# Join by IP.
	left.add_child(_field_label("JOIN A FRIEND'S ROOM"))
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 10)
	left.add_child(join_row)
	_ip_field = LineEdit.new()
	_ip_field.placeholder_text = "Host IP, e.g. 192.168.43.1"
	_ip_field.custom_minimum_size = Vector2(0, 48)
	_ip_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ip_field.add_theme_font_override("font", UiTheme.font_semi())
	_ip_field.add_theme_font_size_override("font_size", 19)
	join_row.add_child(_ip_field)
	var join_button := _btn("secondary", "join")
	join_button.text = "Join"
	join_button.custom_minimum_size = Vector2(130, 48)
	join_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	join_button.pressed.connect(_on_join_room)
	join_row.add_child(join_button)
	# Host IP card: the address friends need, with a Copy button.
	var ip_panel := _card()
	ip_panel.add_theme_stylebox_override("panel", UiTheme.panel_stylebox(Color(0.09, 0.12, 0.18, 0.92), Color(0.4, 0.55, 0.8, 0.5), 12, 1))
	left.add_child(ip_panel)
	var ip_vbox := VBoxContainer.new()
	ip_vbox.add_theme_constant_override("separation", 4)
	ip_panel.add_child(ip_vbox)
	ip_vbox.add_child(_field_label("YOUR LOCAL IP  •  PORT 7777"))
	_ip_value_label = Label.new()
	_ip_value_label.text = "…"
	_ip_value_label.add_theme_font_override("font", UiTheme.font_semi())
	_ip_value_label.add_theme_font_size_override("font_size", 20)
	_ip_value_label.add_theme_color_override("font_color", UiTheme.TEXT_BLUE)
	_ip_value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ip_vbox.add_child(_ip_value_label)
	var copy_button := _btn("ghost", "copy")
	copy_button.text = "Copy IP"
	copy_button.custom_minimum_size = Vector2(0, 48)
	copy_button.pressed.connect(_on_copy_ip)
	ip_vbox.add_child(copy_button)
	# Status line + controls hint.
	_status_label = Label.new()
	_status_label.text = ""
	_status_label.add_theme_font_override("font", UiTheme.font_semi())
	_status_label.add_theme_font_size_override("font_size", 16)
	_status_label.add_theme_color_override("font_color", UiTheme.TEXT_BLUE)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_status_label)
	var hint := Label.new()
	hint.text = "Controls: WASD move • Mouse look • Space jump • C crouch • Shift sprint • LMB shoot • RMB aim • R reload • E use • G grenade • T chat • Esc pause"
	hint.add_theme_font_override("font", UiTheme.font_reg())
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(hint)


func _build_right_column(right: VBoxContainer) -> void:
	right.add_child(_section_label("MAP SELECTION"))
	var map1 := _btn("option", "map")
	map1.text = "Dust Valley — Available"
	map1.pressed.connect(func() -> void: _select_map("dust_valley"))
	right.add_child(map1)
	_map_buttons.append(map1)
	var map2 := _btn("ghost", "lock")
	map2.text = "Ember Coast — Coming in Phase 2"
	map2.disabled = true
	right.add_child(map2)
	right.add_child(_section_label("CHARACTER  (body / clothes / skin)"))
	var char_row := HBoxContainer.new()
	char_row.add_theme_constant_override("separation", 8)
	right.add_child(char_row)
	var char_names: Array[String] = ["Falcon\ntall / slim", "Viper\nmedium", "Titan\nheavy build"]
	for i in range(3):
		var button := _btn("option", "character")
		button.text = char_names[i]
		var idx: int = i
		button.pressed.connect(func() -> void: _select_character(idx))
		_char_buttons.append(button)
		char_row.add_child(button)
	right.add_child(_section_label("TEAM"))
	var team_row := HBoxContainer.new()
	team_row.add_theme_constant_override("separation", 8)
	right.add_child(team_row)
	var team_names: Array[String] = ["Solo\nfree-for-all", "Team A\nfriends", "Team B\nenemies"]
	var team_icons: Array[String] = ["solo", "team", "team"]
	for i in range(3):
		var button := _btn("option", team_icons[i])
		button.text = team_names[i]
		var idx: int = i
		button.pressed.connect(func() -> void: _select_team(idx))
		_team_buttons.append(button)
		team_row.add_child(button)
	# Rooms found on this Wi-Fi, with a refresh action.
	var rooms_header := HBoxContainer.new()
	rooms_header.add_theme_constant_override("separation", 10)
	right.add_child(rooms_header)
	var rooms_label := _section_label("ROOMS FOUND ON THIS WI-FI")
	rooms_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_header.add_child(rooms_label)
	var refresh_button := _btn("ghost", "refresh")
	refresh_button.text = "Refresh"
	refresh_button.custom_minimum_size = Vector2(130, 48)
	refresh_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	refresh_button.pressed.connect(_on_refresh_discovery)
	rooms_header.add_child(refresh_button)
	var rooms_panel := _card()
	rooms_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(rooms_panel)
	_discovery_list = VBoxContainer.new()
	_discovery_list.add_theme_constant_override("separation", 6)
	rooms_panel.add_child(_discovery_list)
	_empty_rooms_label = Label.new()
	_empty_rooms_label.text = "No rooms found yet — searching this Wi-Fi…\nHost a room, or ask the host for their IP."
	_empty_rooms_label.add_theme_font_override("font", UiTheme.font_reg())
	_empty_rooms_label.add_theme_font_size_override("font_size", 16)
	_empty_rooms_label.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	_empty_rooms_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_discovery_list.add_child(_empty_rooms_label)
	_select_map("dust_valley")
	_select_character(1)
	_select_team(0)


func _build_settings_panel(vbox: VBoxContainer) -> void:
	_settings_panel.add_theme_stylebox_override("panel", UiTheme.panel_stylebox(Color(0.10, 0.11, 0.15, 0.97), UiTheme.GOLD_DARK, 14, 1))
	vbox.add_child(_section_label("SETTINGS"))
	vbox.add_child(_field_label("Graphics quality"))
	_quality_option = OptionButton.new()
	_quality_option.add_item("Low", 0)
	_quality_option.add_item("Medium", 1)
	_quality_option.add_item("High", 2)
	_quality_option.selected = 1
	_quality_option.add_theme_font_override("font", UiTheme.font_semi())
	vbox.add_child(_quality_option)
	vbox.add_child(_field_label("Mouse sensitivity"))
	var sens_row := HBoxContainer.new()
	sens_row.add_theme_constant_override("separation", 10)
	vbox.add_child(sens_row)
	_sensitivity_slider = HSlider.new()
	_sensitivity_slider.min_value = 0.2
	_sensitivity_slider.max_value = 3.0
	_sensitivity_slider.step = 0.1
	_sensitivity_slider.value = 1.0
	_sensitivity_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sens_row.add_child(_sensitivity_slider)
	_sensitivity_value = Label.new()
	_sensitivity_value.text = "1.0"
	_sensitivity_value.add_theme_font_override("font", UiTheme.font_semi())
	_sensitivity_value.add_theme_font_size_override("font_size", 17)
	_sensitivity_value.add_theme_color_override("font_color", UiTheme.TEXT_MAIN)
	sens_row.add_child(_sensitivity_value)
	_sensitivity_slider.value_changed.connect(func(v: float) -> void: _sensitivity_value.text = "%.1f" % v)
	vbox.add_child(_field_label("Master volume"))
	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 10)
	vbox.add_child(vol_row)
	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 1.0
	_volume_slider.step = 0.05
	_volume_slider.value = 0.8
	_volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_row.add_child(_volume_slider)
	_volume_value = Label.new()
	_volume_value.text = "80%"
	_volume_value.add_theme_font_override("font", UiTheme.font_semi())
	_volume_value.add_theme_font_size_override("font_size", 17)
	_volume_value.add_theme_color_override("font_color", UiTheme.TEXT_MAIN)
	vol_row.add_child(_volume_value)
	_volume_slider.value_changed.connect(func(v: float) -> void: _volume_value.text = "%d%%" % int(round(v * 100.0)))
	# Touch controls toggle (applies on the next match).
	_touch_check = CheckButton.new()
	_touch_check.text = "Show touch controls (joystick + buttons)"
	_touch_check.add_theme_font_override("font", UiTheme.font_semi())
	_touch_check.add_theme_font_size_override("font_size", 18)
	_touch_check.add_theme_color_override("font_color", UiTheme.TEXT_MAIN)
	vbox.add_child(_touch_check)
	var touch_hint := Label.new()
	touch_hint.text = "Touch controls also appear automatically on devices with a touchscreen."
	touch_hint.add_theme_font_override("font", UiTheme.font_reg())
	touch_hint.add_theme_font_size_override("font_size", 14)
	touch_hint.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	touch_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(touch_hint)
	var save_button := _btn("primary", "check")
	save_button.text = "Save Settings"
	save_button.custom_minimum_size = Vector2(0, 52)
	save_button.pressed.connect(_on_save_settings)
	vbox.add_child(save_button)
	var close_button := _btn("ghost", "close")
	close_button.text = "Close"
	close_button.pressed.connect(_on_toggle_settings)
	vbox.add_child(close_button)
	var saved: SettingsManager = SettingsManager.load_settings()
	_quality_option.selected = ["Low", "Medium", "High"].find(saved.quality)
	_sensitivity_slider.value = saved.sensitivity
	_sensitivity_value.text = "%.1f" % saved.sensitivity
	_volume_slider.value = saved.volume
	_volume_value.text = "%d%%" % int(round(saved.volume * 100.0))
	_touch_check.button_pressed = _load_touch_toggle()


func _load_touch_toggle() -> bool:
	if DisplayServer.is_touchscreen_available():
		return true
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		return bool(cfg.get_value("settings", "touch_controls", false))
	return false


# ---------------------------------------------------------------- state

func _refresh_local_ip() -> void:
	var ips: PackedStringArray = IP.get_local_addresses()
	_local_ips.clear()
	for ip in ips:
		if ip.begins_with("192.168.") or ip.begins_with("10."):
			_local_ips.append(ip)
	if _local_ips.is_empty():
		_local_ips.append_array(ips)
	var shown: String = ", ".join(_local_ips) if not _local_ips.is_empty() else "—"
	if _ip_value_label != null:
		_ip_value_label.text = shown
	if _status_label != null and _status_label.text.is_empty():
		_status_label.text = "Share this IP with friends on the same Wi-Fi hotspot."


func _refresh_progress() -> void:
	if Progression == null:
		return
	# XP_PER_LEVEL is 100 (scripts/progression.gd): level = xp / 100 + 1.
	var xp_into_level: int = Progression.xp % 100
	if _level_label != null:
		_level_label.text = "Level %d  •  %d XP  (%d XP to next level)" % [Progression.level, Progression.xp, 100 - xp_into_level]
	if _top_level_label != null:
		_top_level_label.text = "LVL %d" % Progression.level
	if _top_name_label != null and Network != null:
		_top_name_label.text = Network.player_name
	if _progress_bar != null:
		_progress_bar.value = xp_into_level
	if _stats_label != null:
		_stats_label.text = "Kills: %d    Wins: %d    Matches: %d" % [Progression.total_kills, Progression.total_wins, Progression.matches_played]


func _apply_lobby_choices() -> void:
	if Network == null:
		return
	Network.player_name = _name_field.text.strip_edges() if not _name_field.text.strip_edges().is_empty() else "Player"
	Network.character_variant = _selected_char
	Network.team_id = _selected_team
	Network.selected_map = "dust_valley"
	Network.bot_count = [4, 6, 8][_bot_option.selected]


func _select_map(map_id: String) -> void:
	if Network != null:
		Network.selected_map = map_id
	for b in _map_buttons:
		_set_selected(b, true)


func _select_character(idx: int) -> void:
	_selected_char = idx
	for i in range(_char_buttons.size()):
		_set_selected(_char_buttons[i], i == idx)


func _select_team(idx: int) -> void:
	_selected_team = idx
	for i in range(_team_buttons.size()):
		_set_selected(_team_buttons[i], i == idx)


func _on_copy_ip() -> void:
	if _local_ips.is_empty():
		_status_label.text = "No local IP found yet."
		return
	DisplayServer.clipboard_set(_local_ips[0])
	_status_label.text = "IP %s copied — send it to your friends." % _local_ips[0]


func _on_refresh_discovery() -> void:
	for ip in _room_buttons.keys():
		(_room_buttons[ip] as Button).queue_free()
	_room_buttons.clear()
	if _empty_rooms_label != null:
		_empty_rooms_label.visible = true
	if Network != null:
		Network.start_discovery()
	_status_label.text = "Searching this Wi-Fi for rooms…"


# ---------------------------------------------------------------- actions

func _on_play_solo() -> void:
	_apply_lobby_choices()
	Network.solo_vs_bots = true
	Network.is_host = false
	Network.is_client = false
	get_tree().change_scene_to_file("res://scenes/world.tscn")


func _on_create_room() -> void:
	_apply_lobby_choices()
	Network.solo_vs_bots = false
	if Network.host_room(7777):
		_status_label.text = "Room created! Friends: join with your local IP (port 7777).\nStarting match…"
		# Small delay so the player can read the message.
		await get_tree().create_timer(0.8).timeout
		get_tree().change_scene_to_file("res://scenes/world.tscn")
	else:
		_status_label.text = "Could not host on port 7777. Is another room already running?"


func _on_join_room() -> void:
	_apply_lobby_choices()
	Network.solo_vs_bots = false
	var ip: String = _ip_field.text.strip_edges()
	if ip.is_empty():
		_status_label.text = "Enter the host IP first (see Rooms found, or ask the host)."
		return
	_status_label.text = "Connecting to %s:7777…" % ip
	Network.join_room(ip, 7777)


func _on_room_created() -> void:
	pass # Handled in _on_create_room.


func _on_room_joined() -> void:
	_status_label.text = "Connected! Starting match…"
	get_tree().change_scene_to_file("res://scenes/world.tscn")


func _on_connection_failed(reason: String) -> void:
	_status_label.text = "Connection failed: %s" % reason


func _on_host_found(ip: String, room_name: String) -> void:
	if _room_buttons.has(ip):
		return # Same room announced again — don't duplicate the row.
	if _empty_rooms_label != null:
		_empty_rooms_label.visible = false
	var button := _btn("room", "host")
	button.text = "Room: %s  (%s) — tap to use this IP" % [room_name, ip]
	var found_ip: String = ip
	button.pressed.connect(func() -> void:
		_ip_field.text = found_ip
		_status_label.text = "Room %s selected — tap Join to connect." % found_ip)
	_discovery_list.add_child(button)
	_room_buttons[ip] = button


func _on_toggle_settings() -> void:
	if _settings_panel.visible:
		_hide_settings()
	else:
		_settings_dim.visible = true
		UiTheme.animate_panel_show(_settings_panel, true)


func _hide_settings() -> void:
	if not _settings_panel.visible:
		_settings_dim.visible = false
		return
	UiTheme.animate_panel_show(_settings_panel, false)
	get_tree().create_timer(0.16).timeout.connect(func() -> void: _settings_dim.visible = false)


func _on_save_settings() -> void:
	var settings := SettingsManager.new()
	settings.quality = ["Low", "Medium", "High"][_quality_option.selected]
	settings.sensitivity = float(_sensitivity_slider.value)
	settings.volume = float(_volume_slider.value)
	settings.save()
	# Touch toggle lives in the same file; SettingsManager.save()
	# only writes its own three keys, so store this one separately.
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	cfg.set_value("settings", "touch_controls", _touch_check.button_pressed)
	cfg.save("user://settings.cfg")
	settings.apply_to_tree(get_tree())
	_status_label.text = "Settings saved." + (" Touch controls will show in your next match." if _touch_check.button_pressed else "")
	_hide_settings()
