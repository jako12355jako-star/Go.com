extends "res://scripts/main.gd"
## Main menu rebuild (Phase 2, concept-art image 01).
##
## Visual target: dark angled left rail with the DESERT STORM title,
## map / character / team cards and daily missions; a top currency
## strip; a season banner over the desert backdrop; and the large
## gold START button at bottom centre. All lobby behaviour is reused
## from scripts/main.gd (solo vs bots, LAN host/join + discovery,
## settings, progression); this script only replaces the layout and
## keeps the selected map instead of forcing Dust Valley.

var _selected_map_id: String = "dust_valley"
var _map_card: Button = null
var _char_card: Button = null
var _team_card: Button = null
var _start_button: Button = null
var _ready_label: Label = null
var _menu_status_label: Label = null
var _coins_label: Label = null
var _gems_label: Label = null
var _level_chip_label: Label = null
var _lan_dim: ColorRect = null
var _lan_panel: PanelContainer = null

const CHAR_NAMES: Array[String] = ["Falcon", "Viper", "Titan"]
const CHAR_DESCS: Array[String] = ["Tall / slim", "Medium", "Heavy build"]
const TEAM_NAMES: Array[String] = ["Solo", "Team A", "Team B"]
const TEAM_DESCS: Array[String] = ["Free-for-all", "Friends", "Enemies"]


func _ready() -> void:
	if theme == null:
		theme = UiTheme.build_theme()
	UiTheme.apply_fallback_chain()

	_settings_panel = $SettingsPanel
	_settings_dim = $SettingsDim
	_settings_dim.gui_input.connect(func(_e: InputEvent) -> void: _hide_settings())
	_lan_dim = $LanDim
	_lan_panel = $LanPanel
	_lan_dim.gui_input.connect(func(_e: InputEvent) -> void: _hide_lan_panel())

	_top_level_label = $TopBar/TopBarHBox/ProfileVBox/LevelLabel
	_top_name_label = $TopBar/TopBarHBox/ProfileVBox/NameLabel
	_coins_label = $TopBar/TopBarHBox/CoinsLabel
	_gems_label = $TopBar/TopBarHBox/GemsLabel
	_level_chip_label = $TopBar/TopBarHBox/LevelChipLabel
	_level_label = $LeftRail/LeftVBox/ProgressionLabel
	_progress_bar = $LeftRail/LeftVBox/ProgressionBar
	_stats_label = $LeftRail/LeftVBox/StatsLabel
	_ready_label = $ReadyLabel
	_menu_status_label = $StatusLabel

	_style_top_bar()
	_style_left_rail()
	_build_lan_panel($LanPanel/LanScroll/LanVBox)
	_build_settings_panel($SettingsPanel/SettingsVBox)
	_style_start_area()

	_select_map("dust_valley")
	_select_character(1)
	_select_team(0)
	_refresh_local_ip()
	_refresh_progress()
	_set_status("")

	if Network != null:
		Network.host_found.connect(_on_host_found)
		Network.connection_failed.connect(_on_connection_failed)
		Network.room_created.connect(_on_room_created)
		Network.room_joined.connect(_on_room_joined)
		Network.start_discovery()

	_rescale_menu()
	get_viewport().size_changed.connect(_rescale_menu)
	UiTheme.fade_in(self, 0.3)


# ---------------------------------------------------------------- styling

func _wire_click(button: Button) -> void:
	button.pressed.connect(func() -> void: Sfx.play_2d("ui_click"))


func _style_top_bar() -> void:
	var bar: PanelContainer = $TopBar
	bar.add_theme_stylebox_override("panel", UiTheme.panel_stylebox(Color(0.03, 0.03, 0.05, 0.92), Color(0.95, 0.78, 0.35, 0.35), 0, 1))
	var settings_button: Button = $TopBar/TopBarHBox/SettingsButton
	UiTheme.style_button(settings_button, "ghost", "settings")
	settings_button.text = ""
	settings_button.custom_minimum_size = Vector2(52, 48)
	settings_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_wire_click(settings_button)
	settings_button.pressed.connect(_on_toggle_settings)
	var mail_button: Button = $TopBar/TopBarHBox/MailButton
	UiTheme.style_button(mail_button, "ghost", "mail")
	mail_button.text = ""
	mail_button.custom_minimum_size = Vector2(52, 48)
	mail_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_wire_click(mail_button)
	mail_button.pressed.connect(func() -> void: _set_status("No new mail — the inbox arrives in a later phase."))
	var store_button: Button = $TopBar/TopBarHBox/StoreButton
	UiTheme.style_button(store_button, "ghost", "loot")
	store_button.text = ""
	store_button.custom_minimum_size = Vector2(52, 48)
	store_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_wire_click(store_button)
	store_button.pressed.connect(func() -> void: _set_status("The store opens in a later phase — play and earn XP now."))
	var menu_button: Button = $TopBar/TopBarHBox/MenuButton
	UiTheme.style_button(menu_button, "ghost", "missions")
	menu_button.text = ""
	menu_button.custom_minimum_size = Vector2(52, 48)
	menu_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_wire_click(menu_button)
	menu_button.pressed.connect(_show_lan_panel)


func _style_left_rail() -> void:
	var rail: PanelContainer = $LeftRail
	rail.add_theme_stylebox_override("panel", UiTheme.panel_stylebox(Color(0.02, 0.03, 0.06, 0.88), Color(0.95, 0.78, 0.35, 0.45), 0, 1))
	var banner: PanelContainer = $SeasonBanner
	banner.add_theme_stylebox_override("panel", UiTheme.panel_stylebox(Color(0.05, 0.05, 0.08, 0.82), UiTheme.GOLD_DARK, 8, 1))

	_map_card = $LeftRail/LeftVBox/MapCard
	UiTheme.style_button(_map_card, "option", "map")
	_map_card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_wire_click(_map_card)
	_map_card.pressed.connect(func() -> void:
		_select_map("dust_valley")
		_set_status("Dust Valley selected. Ember Coast unlocks at level 40."))
	_map_buttons.append(_map_card)

	_char_card = $LeftRail/LeftVBox/CharacterCard
	UiTheme.style_button(_char_card, "option", "character")
	_char_card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_wire_click(_char_card)
	_char_card.pressed.connect(func() -> void: _select_character((_selected_char + 1) % 3))
	_char_buttons.append(_char_card)

	_team_card = $LeftRail/LeftVBox/TeamCard
	UiTheme.style_button(_team_card, "option", "team")
	_team_card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_wire_click(_team_card)
	_team_card.pressed.connect(func() -> void: _select_team((_selected_team + 1) % 3))
	_team_buttons.append(_team_card)

	var daily_button: Button = $LeftRail/LeftVBox/DailyButton
	UiTheme.style_button(daily_button, "secondary", "missions")
	daily_button.text = "المهام اليومية  •  Daily Missions"
	daily_button.custom_minimum_size = Vector2(0, 44)
	_wire_click(daily_button)
	daily_button.pressed.connect(_on_daily_missions)

	var lan_button: Button = $LeftRail/LeftVBox/LanButton
	UiTheme.style_button(lan_button, "secondary", "host")
	lan_button.text = "غرف LAN  •  Host / Join"
	lan_button.custom_minimum_size = Vector2(0, 44)
	_wire_click(lan_button)
	lan_button.pressed.connect(_show_lan_panel)

	_progress_bar.custom_minimum_size = Vector2(0, 10)
	_progress_bar.max_value = 100
	_progress_bar.show_percentage = false
	_progress_bar.add_theme_stylebox_override("background", UiTheme.panel_stylebox(Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), 5, 0))
	_progress_bar.add_theme_stylebox_override("fill", UiTheme.panel_stylebox(UiTheme.GOLD_DARK, Color(0, 0, 0, 0), 5, 0))


func _style_start_area() -> void:
	_start_button = $StartButton
	UiTheme.style_button(_start_button, "primary", "play")
	_start_button.text = "ابدأ / START"
	_wire_click(_start_button)
	_start_button.pressed.connect(_on_play_solo)
	var battle_pass: Button = $BattlePassButton
	UiTheme.style_button(battle_pass, "secondary", "trophy")
	battle_pass.text = "باتل باس\nBattle Pass"
	_wire_click(battle_pass)
	battle_pass.pressed.connect(func() -> void: _set_status("Battle Pass arrives in a later phase — your XP progress is saved."))


func _rescale_menu() -> void:
	var h: float = get_viewport().get_visible_rect().size.y if get_viewport() != null else 720.0
	var sc: float = UiTheme.scale_for(h)
	var title: Label = $LeftRail/LeftVBox/TitleLabel
	title.add_theme_font_override("font", UiTheme.font_display_black())
	title.add_theme_font_size_override("font_size", UiTheme.fs(38, h))
	var sub: Label = $LeftRail/LeftVBox/SubtitleLabel
	sub.add_theme_font_override("font", UiTheme.font_bold())
	sub.add_theme_font_size_override("font_size", UiTheme.fs(16, h))
	var arabic_title: Label = $LeftRail/LeftVBox/ArabicTitleLabel
	arabic_title.add_theme_font_override("font", UiTheme.font_bold())
	arabic_title.add_theme_font_size_override("font_size", UiTheme.fs(28, h))
	var season: Label = $SeasonBanner/SeasonLabel
	season.add_theme_font_override("font", UiTheme.font_semi())
	season.add_theme_font_size_override("font_size", UiTheme.fs(17, h))
	for card in [_map_card, _char_card, _team_card]:
		if card != null:
			card.custom_minimum_size = Vector2(0, maxf(58.0, 72.0 * sc))
			card.add_theme_font_size_override("font_size", UiTheme.fs(18, h))
	if _start_button != null:
		_start_button.custom_minimum_size = Vector2(0, maxf(64.0, 84.0 * sc))
		_start_button.add_theme_font_size_override("font_size", UiTheme.fs(34, h))
	if _ready_label != null:
		_ready_label.add_theme_font_override("font", UiTheme.font_semi())
		_ready_label.add_theme_font_size_override("font_size", UiTheme.fs(16, h))
	if _menu_status_label != null:
		_menu_status_label.add_theme_font_override("font", UiTheme.font_semi())
		_menu_status_label.add_theme_font_size_override("font_size", UiTheme.fs(15, h))


# ---------------------------------------------------------------- LAN panel

func _build_lan_panel(vbox: VBoxContainer) -> void:
	_lan_panel.add_theme_stylebox_override("panel", UiTheme.panel_stylebox(Color(0.05, 0.06, 0.10, 0.96), UiTheme.GOLD_DARK, 14, 1))
	vbox.add_child(_section_label("LAN ROOMS  •  غرف الشبكة"))
	vbox.add_child(_field_label("PLAYER NAME"))
	_name_field = LineEdit.new()
	_name_field.placeholder_text = "Your player name"
	_name_field.text = Network.player_name if Network != null else "Player"
	_name_field.custom_minimum_size = Vector2(0, 48)
	_name_field.add_theme_font_override("font", UiTheme.font_semi())
	_name_field.add_theme_font_size_override("font_size", 19)
	vbox.add_child(_name_field)

	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 10)
	vbox.add_child(bot_row)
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

	var host_button := _btn("secondary", "host")
	host_button.text = "Create Room  (Host LAN)"
	host_button.pressed.connect(_on_create_room)
	vbox.add_child(host_button)

	vbox.add_child(_field_label("JOIN A FRIEND'S ROOM"))
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 10)
	vbox.add_child(join_row)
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

	var ip_panel := _card()
	ip_panel.add_theme_stylebox_override("panel", UiTheme.panel_stylebox(Color(0.09, 0.12, 0.18, 0.92), Color(0.4, 0.55, 0.8, 0.5), 12, 1))
	vbox.add_child(ip_panel)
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
	var copy_button := _btn("ghost", "profile")
	copy_button.text = "Copy IP"
	copy_button.custom_minimum_size = Vector2(0, 48)
	copy_button.pressed.connect(_on_copy_ip)
	ip_vbox.add_child(copy_button)

	var rooms_header := HBoxContainer.new()
	rooms_header.add_theme_constant_override("separation", 10)
	vbox.add_child(rooms_header)
	var rooms_label := _section_label("ROOMS FOUND ON THIS WI-FI")
	rooms_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_header.add_child(rooms_label)
	var refresh_button := _btn("ghost", "search")
	refresh_button.text = "Refresh"
	refresh_button.custom_minimum_size = Vector2(130, 48)
	refresh_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	refresh_button.pressed.connect(_on_refresh_discovery)
	rooms_header.add_child(refresh_button)
	var rooms_panel := _card()
	rooms_panel.custom_minimum_size = Vector2(0, 120)
	vbox.add_child(rooms_panel)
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

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.add_theme_font_override("font", UiTheme.font_semi())
	_status_label.add_theme_font_size_override("font_size", 16)
	_status_label.add_theme_color_override("font_color", UiTheme.TEXT_BLUE)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_status_label)

	var close_button := _btn("ghost", "close")
	close_button.text = "Close"
	close_button.pressed.connect(_hide_lan_panel)
	vbox.add_child(close_button)


func _show_lan_panel() -> void:
	_lan_dim.visible = true
	UiTheme.animate_panel_show(_lan_panel, true)
	_refresh_local_ip()


func _hide_lan_panel() -> void:
	if not _lan_panel.visible:
		_lan_dim.visible = false
		return
	UiTheme.animate_panel_show(_lan_panel, false)
	get_tree().create_timer(0.16).timeout.connect(func() -> void: _lan_dim.visible = false)


func _on_daily_missions() -> void:
	if Progression != null:
		_set_status("Daily missions: first kill, loot 5, survive 2 min, win a match — XP %d, level %d." % [Progression.xp, Progression.level])
	else:
		_set_status("Daily missions: first kill, loot 5, survive 2 min, win a match.")


func _set_status(text: String) -> void:
	if _menu_status_label != null:
		_menu_status_label.text = text
	if _status_label != null and not text.is_empty():
		_status_label.text = text


# ---------------------------------------------------------------- state

func _refresh_progress() -> void:
	super._refresh_progress()
	if Progression == null:
		return
	if _coins_label != null:
		_coins_label.text = "%d XP" % Progression.xp
	if _gems_label != null:
		_gems_label.text = "%d Wins" % Progression.total_wins
	if _level_chip_label != null:
		_level_chip_label.text = "LV %d" % Progression.level
	_update_cards()


func _update_cards() -> void:
	var level: int = Progression.level if Progression != null else 1
	if _map_card != null:
		_map_card.text = "خريطة: وادي الغبار\nDust Valley • Desert • SELECTED\nEmber Coast — Locked (Level 40)"
	if _char_card != null:
		_char_card.text = "الشخصية: %s\n%s • Level %d" % [CHAR_NAMES[_selected_char], CHAR_DESCS[_selected_char], level]
	if _team_card != null:
		_team_card.text = "الفريق: %s\n%s" % [TEAM_NAMES[_selected_team], TEAM_DESCS[_selected_team]]
	if _ready_label != null:
		_ready_label.text = "جاهز للعب • Dust Valley • %s • %s" % [CHAR_NAMES[_selected_char], TEAM_NAMES[_selected_team]]


func _apply_lobby_choices() -> void:
	if Network == null:
		return
	Network.player_name = _name_field.text.strip_edges() if not _name_field.text.strip_edges().is_empty() else "Player"
	Network.character_variant = _selected_char
	Network.team_id = _selected_team
	Network.selected_map = _selected_map_id
	Network.bot_count = [4, 6, 8][_bot_option.selected]


func _select_map(map_id: String) -> void:
	_selected_map_id = map_id
	super._select_map(map_id)
	_update_cards()


func _select_character(idx: int) -> void:
	super._select_character(idx)
	if _char_card != null:
		_set_selected(_char_card, false)
	_update_cards()


func _select_team(idx: int) -> void:
	super._select_team(idx)
	if _team_card != null:
		_set_selected(_team_card, false)
	_update_cards()
