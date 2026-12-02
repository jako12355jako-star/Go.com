class_name UiTheme
## Desert Storm shared UI theme (F2 visual rebuild).
##
## One place owns the look: Rajdhani (OFL, see assets/fonts/OFL.txt),
## gold accent, translucent dark panels, height-scaled type.
## Font sizes are a % of viewport HEIGHT, never fixed px, so a 22 px
## label does not look the same size on a 720p phone and a 1080p
## tablet. Design canvas is 1280x720; scale = clamp(h / 720, 0.7, 1.6).
## Buttons get icons from res://assets/icons/ (never text-only) and
## hover/press tweens (scale + colour fade) via animate_button().

const GOLD := Color(0.95, 0.78, 0.35)
const GOLD_BRIGHT := Color(1.0, 0.85, 0.30)
const GOLD_DARK := Color(0.85, 0.62, 0.20)
const PANEL_BG := Color(0.07, 0.08, 0.12, 0.82)
const PANEL_BG_LIGHT := Color(0.10, 0.11, 0.16, 0.85)
const PANEL_BORDER := Color(1, 1, 1, 0.16)
const TEXT_MAIN := Color(0.96, 0.95, 0.92)
const TEXT_DIM := Color(0.75, 0.77, 0.80)
const TEXT_GREEN := Color(0.60, 0.90, 0.60)
const TEXT_BLUE := Color(0.65, 0.82, 1.0)
const DANGER := Color(1.0, 0.35, 0.30)

const FONT_BOLD := "res://assets/fonts/Rajdhani-Bold.ttf"
const FONT_SEMI := "res://assets/fonts/Rajdhani-SemiBold.ttf"
const FONT_REG := "res://assets/fonts/Rajdhani-Regular.ttf"
const FONT_MED := "res://assets/fonts/Rajdhani-Medium.ttf"
## Display face: Orbitron (OFL) for the title + primary START buttons,
## per research-reference/open-source-assets.md §7.1 (verified entry).
const FONT_DISPLAY := "res://assets/fonts/Orbitron-Bold.ttf"
const FONT_DISPLAY_BLACK := "res://assets/fonts/Orbitron-Black.ttf"
## Arabic fallback (R5 mega-ui-audio.md §1.3): Cairo, downloaded ONLY
## from the google/fonts repo (a Latin-only "Cairo" on aggregator
## sites is personal-use only — never use it). Rajdhani has no Arabic
## glyphs, so every Rajdhani/Orbitron face gets Cairo as a fallback
## via FontFile.fallbacks — mixed Arabic/Latin renders with no tofu.
const FONT_CAIRO_REG := "res://assets/fonts/Cairo-Regular.ttf"
const FONT_CAIRO_BOLD := "res://assets/fonts/Cairo-Bold.ttf"
## Tajawal + Almarai (OFL, google/fonts) — second/third Arabic
## fallbacks after Cairo, for glyphs Cairo lacks.
const FONT_TAJAWAL_REG := "res://assets/fonts/Tajawal-Regular.ttf"
const FONT_TAJAWAL_BOLD := "res://assets/fonts/Tajawal-Bold.ttf"
const FONT_ALMARAI_REG := "res://assets/fonts/Almarai-Regular.ttf"
const FONT_ALMARAI_BOLD := "res://assets/fonts/Almarai-Bold.ttf"
## Timers / countdowns (R5 §1.2): Chakra Petch, angular cut-corner face.
const FONT_CHAKRA_SEMI := "res://assets/fonts/ChakraPetch-SemiBold.ttf"
const FONT_CHAKRA_BOLD := "res://assets/fonts/ChakraPetch-Bold.ttf"

static var _font_bold: Font = null
static var _font_semi: Font = null
static var _font_reg: Font = null
static var _font_med: Font = null
static var _font_display: Font = null
static var _font_display_black: Font = null
static var _font_cairo_reg: Font = null
static var _font_cairo_bold: Font = null
static var _font_tajawal_reg: Font = null
static var _font_tajawal_bold: Font = null
static var _font_almarai_reg: Font = null
static var _font_almarai_bold: Font = null
static var _font_chakra_semi: Font = null
static var _font_chakra_bold: Font = null
static var _icons: Dictionary = {}

static var _lut_3d: Texture3D = null

## Desert Dusk 3D LUT (33x33x33) built at runtime from
## res://assets/theme/desert_dusk_lut.png (1089x33 HaldCLUT strip,
## green-down, warm grade). Godot 4.7.2's editor import does NOT
## accept a hand-written "texture3d" .import (verified 2026-12-02:
## --import rewrites it to a plain Texture2D), so the LUT is built
## in code instead — no editor import mode needed.
## Wiring (map.gd, INT2's file): after loading
## desert_dusk_environment.tres, set
##   env.adjustment_color_correction = UiTheme.desert_dusk_lut()
## with env.adjustment_enabled = true. The .tres itself carries the
## BCS grade (contrast 1.06 / saturation 1.08); the LUT adds the
## warm channel grade on top. Cached after first build.
static func desert_dusk_lut() -> Texture3D:
	if _lut_3d != null:
		return _lut_3d
	var img := Image.load_from_file("res://assets/theme/desert_dusk_lut.png")
	if img == null:
		push_warning("UiTheme: desert_dusk_lut.png missing, LUT unavailable")
		return null
	var n := 33
	var slices: Array[Image] = []
	for bi in n:
		slices.append(img.get_region(Rect2i(bi * n, 0, n, n)))
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGB8, n, n, n, false, slices)
	_lut_3d = tex
	return _lut_3d

static func cairo_reg() -> Font:
	if _font_cairo_reg == null:
		_font_cairo_reg = load(FONT_CAIRO_REG) as Font
	return _font_cairo_reg

static func cairo_bold() -> Font:
	if _font_cairo_bold == null:
		_font_cairo_bold = load(FONT_CAIRO_BOLD) as Font
	return _font_cairo_bold

static func tajawal_reg() -> Font:
	if _font_tajawal_reg == null:
		_font_tajawal_reg = load(FONT_TAJAWAL_REG) as Font
	return _font_tajawal_reg

static func tajawal_bold() -> Font:
	if _font_tajawal_bold == null:
		_font_tajawal_bold = load(FONT_TAJAWAL_BOLD) as Font
	return _font_tajawal_bold

static func almarai_reg() -> Font:
	if _font_almarai_reg == null:
		_font_almarai_reg = load(FONT_ALMARAI_REG) as Font
	return _font_almarai_reg

static func almarai_bold() -> Font:
	if _font_almarai_bold == null:
		_font_almarai_bold = load(FONT_ALMARAI_BOLD) as Font
	return _font_almarai_bold

static func chakra_semi() -> Font:
	if _font_chakra_semi == null:
		_font_chakra_semi = load(FONT_CHAKRA_SEMI) as Font
	return _font_chakra_semi

static func chakra_bold() -> Font:
	if _font_chakra_bold == null:
		_font_chakra_bold = load(FONT_CHAKRA_BOLD) as Font
	return _font_chakra_bold

## Attach the Arabic fallback chain to a Latin face (shared cached
## instance, so the theme's default font gets it too once any loader
## has run). Order: Cairo (best bilingual pick, R5 §1.3), then
## Tajawal, then Almarai — a glyph missing from Cairo still renders
## instead of a tofu box.
static func _with_cairo(font: Font, bold: bool) -> Font:
	var ff := font as FontFile
	if ff != null:
		if bold:
			ff.fallbacks = [cairo_bold(), tajawal_bold(), almarai_bold()]
		else:
			ff.fallbacks = [cairo_reg(), tajawal_reg(), almarai_reg()]
	return font

## Force every face's fallback chain now (call once from main _ready).
static func apply_fallback_chain() -> void:
	font_bold()
	font_semi()
	font_reg()
	font_med()
	font_display()
	font_display_black()

static func font_bold() -> Font:
	if _font_bold == null:
		_font_bold = _with_cairo(load(FONT_BOLD) as Font, true)
	return _font_bold

static func font_semi() -> Font:
	if _font_semi == null:
		_font_semi = _with_cairo(load(FONT_SEMI) as Font, true)
	return _font_semi

static func font_reg() -> Font:
	if _font_reg == null:
		_font_reg = _with_cairo(load(FONT_REG) as Font, false)
	return _font_reg

static func font_med() -> Font:
	if _font_med == null:
		_font_med = _with_cairo(load(FONT_MED) as Font, false)
	return _font_med

static func font_display() -> Font:
	if _font_display == null:
		_font_display = _with_cairo(load(FONT_DISPLAY) as Font, true)
	return _font_display

static func font_display_black() -> Font:
	if _font_display_black == null:
		_font_display_black = _with_cairo(load(FONT_DISPLAY_BLACK) as Font, true)
	return _font_display_black

## Height-based scale for the current viewport (1.0 at 720p).
static func scale_for(viewport_h: float) -> float:
	if viewport_h <= 0.0:
		return 1.0
	return clampf(viewport_h / 720.0, 0.7, 1.6)

## Font size in design px at 720p -> scaled px for this viewport.
static func fs(design_px: float, viewport_h: float) -> int:
	return int(round(design_px * scale_for(viewport_h)))

## Icon helper — the single way menu/HUD code gets an icon.
## Two sources, one call, cached:
##   1. The original PIL set (82 line icons, same style):
##      res://assets/icons/{name}.png
##   2. game-icons.net (29 silhouettes, CC BY 3.0 — see
##      docs/attribution-f2.md for the per-author credit):
##      res://assets/icons/game-icons/{name}.png
## Lookup order is 1 then 2, so a name present in both resolves to
## the style-consistent PIL version. Returns null when the name
## exists in neither — callers must handle null (never ship a gap
## silently: log it and fall back to a related icon).
## Use game_icon(name) when you explicitly want the game-icons.net
## version (e.g. "crossed-swords" has no PIL equivalent).
static func icon(path_name: String) -> Texture2D:
	if _icons.has(path_name):
		return _icons[path_name]
	var p := "res://assets/icons/" + path_name + ".png"
	if not FileAccess.file_exists(p):
		p = "res://assets/icons/game-icons/" + path_name + ".png"
		if not FileAccess.file_exists(p):
			return null
	var tex := load(p) as Texture2D
	_icons[path_name] = tex
	return tex

static func game_icon(path_name: String) -> Texture2D:
	var key := "gi:" + path_name
	if _icons.has(key):
		return _icons[key]
	var p := "res://assets/icons/game-icons/" + path_name + ".png"
	if not FileAccess.file_exists(p):
		return null
	var tex := load(p) as Texture2D
	_icons[key] = tex
	return tex

static func has_icon(path_name: String) -> bool:
	return FileAccess.file_exists("res://assets/icons/" + path_name + ".png") or FileAccess.file_exists("res://assets/icons/game-icons/" + path_name + ".png")

## Apply the theme font + size to a control. bold=true for headings/numbers.
static func apply_font(ctrl: Control, design_px: float, bold: bool = false) -> void:
	var h: float = 720.0
	var vp: Viewport = ctrl.get_viewport()
	if vp != null:
		h = vp.get_visible_rect().size.y
	ctrl.add_theme_font_override("font", font_bold() if bold else font_semi())
	ctrl.add_theme_font_size_override("font_size", fs(design_px, h))

static func panel_stylebox(bg: Color = PANEL_BG, border: Color = PANEL_BORDER, radius: int = 12, border_width: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

## Translucent panel with the subtle vertical gradient texture.
static func gradient_panel_stylebox(radius: int = 12) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/theme/panel_gradient.png") as Texture2D
	s.texture_margin_left = 14
	s.texture_margin_right = 14
	s.texture_margin_top = 10
	s.texture_margin_bottom = 10
	return s

static func gold_stylebox() -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/theme/gold_gradient.png") as Texture2D
	s.texture_margin_left = 12
	s.texture_margin_right = 12
	s.texture_margin_top = 6
	s.texture_margin_bottom = 6
	return s

static func circle_stylebox(bg: Color, border: Color, border_width: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(999)
	s.content_margin_left = 4
	s.content_margin_right = 4
	return s

## Style a Button: kind primary (gold START) / secondary / ghost / option / room.
## Sets font, min height (>= 48 px touch floor at 720p, scaled), styleboxes
## and the hover/press tween. icon_name may be "" for no icon.
static func style_button(button: Button, kind: String = "secondary", icon_name: String = "") -> Button:
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h: float = 720.0
	var vp: Viewport = button.get_viewport()
	if vp != null:
		h = vp.get_visible_rect().size.y
	var sc: float = scale_for(h)
	if icon_name != "":
		var tex := icon(icon_name)
		if tex != null:
			button.icon = tex
			button.expand_icon = true
			button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	match kind:
		"primary":
			button.custom_minimum_size = Vector2(0, maxf(56.0, 64.0 * sc))
			button.add_theme_font_override("font", font_display())
			button.add_theme_font_size_override("font_size", fs(22, h))
			button.add_theme_color_override("font_color", Color(0.12, 0.10, 0.02))
			button.add_theme_color_override("font_hover_color", Color(0.05, 0.04, 0.0))
			button.add_theme_stylebox_override("normal", gold_stylebox())
			button.add_theme_stylebox_override("hover", gold_stylebox())
			button.add_theme_stylebox_override("pressed", panel_stylebox(Color(0.70, 0.52, 0.18, 1.0), GOLD, 10, 1))
			button.add_theme_stylebox_override("disabled", panel_stylebox(Color(0.25, 0.25, 0.25, 0.9), PANEL_BORDER, 10, 1))
		"secondary":
			button.custom_minimum_size = Vector2(0, maxf(48.0, 52.0 * sc))
			button.add_theme_font_override("font", font_semi())
			button.add_theme_font_size_override("font_size", fs(20, h))
			button.add_theme_color_override("font_color", TEXT_MAIN)
			button.add_theme_stylebox_override("normal", panel_stylebox(Color(0.16, 0.17, 0.22, 0.92), GOLD_DARK, 10, 1))
			button.add_theme_stylebox_override("hover", panel_stylebox(Color(0.24, 0.25, 0.33, 0.95), GOLD, 10, 1))
			button.add_theme_stylebox_override("pressed", panel_stylebox(Color(0.10, 0.11, 0.15, 0.95), GOLD, 10, 1))
		"ghost":
			button.custom_minimum_size = Vector2(0, maxf(48.0, 46.0 * sc))
			button.add_theme_font_override("font", font_semi())
			button.add_theme_font_size_override("font_size", fs(18, h))
			button.add_theme_color_override("font_color", TEXT_DIM)
			button.add_theme_stylebox_override("normal", panel_stylebox(Color(0, 0, 0, 0), PANEL_BORDER, 10, 1))
			button.add_theme_stylebox_override("hover", panel_stylebox(Color(1, 1, 1, 0.07), GOLD_DARK, 10, 1))
			button.add_theme_stylebox_override("pressed", panel_stylebox(Color(1, 1, 1, 0.12), GOLD, 10, 1))
		"option":
			button.custom_minimum_size = Vector2(0, maxf(48.0, 50.0 * sc))
			button.add_theme_font_override("font", font_semi())
			button.add_theme_font_size_override("font_size", fs(18, h))
			button.add_theme_color_override("font_color", TEXT_MAIN)
			button.add_theme_stylebox_override("normal", panel_stylebox(Color(0.13, 0.14, 0.18, 0.92), PANEL_BORDER, 10, 1))
			button.add_theme_stylebox_override("hover", panel_stylebox(Color(0.19, 0.20, 0.26, 0.95), GOLD_DARK, 10, 1))
			button.add_theme_stylebox_override("pressed", panel_stylebox(Color(0.10, 0.11, 0.15, 0.95), GOLD, 10, 1))
		"room":
			button.custom_minimum_size = Vector2(0, maxf(48.0, 44.0 * sc))
			button.add_theme_font_override("font", font_semi())
			button.add_theme_font_size_override("font_size", fs(17, h))
			button.add_theme_color_override("font_color", TEXT_BLUE)
			button.add_theme_stylebox_override("normal", panel_stylebox(Color(0.13, 0.16, 0.22, 0.92), Color(0.4, 0.55, 0.8, 0.5), 10, 1))
			button.add_theme_stylebox_override("hover", panel_stylebox(Color(0.18, 0.22, 0.32, 0.95), Color(0.4, 0.55, 0.8, 0.9), 10, 1))
	animate_button(button)
	return button

## Gold selected state for option buttons (map/character/team).
static func set_selected(button: Button, selected: bool) -> void:
	if selected:
		button.add_theme_stylebox_override("normal", gold_stylebox())
		button.add_theme_stylebox_override("hover", gold_stylebox())
		button.add_theme_color_override("font_color", Color(0.12, 0.10, 0.02))
	else:
		button.add_theme_stylebox_override("normal", panel_stylebox(Color(0.13, 0.14, 0.18, 0.92), PANEL_BORDER, 10, 1))
		button.add_theme_stylebox_override("hover", panel_stylebox(Color(0.19, 0.20, 0.26, 0.95), GOLD_DARK, 10, 1))
		button.add_theme_color_override("font_color", TEXT_MAIN)

## Hover: gentle scale-up + brighten; press: quick scale-down. Killed
## with the button (tween bound to it), so no dangling tweens.
static func animate_button(button: Button) -> void:
	button.pivot_offset = button.size * 0.5
	button.resized.connect(func() -> void: button.pivot_offset = button.size * 0.5)
	button.mouse_entered.connect(func() -> void:
		if button.disabled:
			return
		var tw := button.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(button, "scale", Vector2(1.03, 1.03), 0.12))
	button.mouse_exited.connect(func() -> void:
		var tw := button.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(button, "scale", Vector2.ONE, 0.15))
	button.button_down.connect(func() -> void:
		var tw := button.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(button, "scale", Vector2(0.97, 0.97), 0.08))
	button.button_up.connect(func() -> void:
		var tw := button.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(button, "scale", Vector2.ONE, 0.12))

## Fade + slight rise-in for a panel/control appearing on screen.
static func fade_in(ctrl: Control, duration: float = 0.25) -> void:
	ctrl.modulate.a = 0.0
	var tw := ctrl.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "modulate:a", 1.0, duration)

## Animated show/hide for overlay panels (settings): scale from 0.96 + fade.
static func animate_panel_show(panel: Control, show: bool) -> void:
	panel.visible = true
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.96, 0.96) if show else Vector2.ONE
	panel.modulate.a = 0.0 if show else 1.0
	var tw := panel.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if show:
		tw.tween_property(panel, "scale", Vector2.ONE, 0.18)
		tw.parallel().tween_property(panel, "modulate:a", 1.0, 0.18)
	else:
		tw.tween_property(panel, "modulate:a", 0.0, 0.15)
		tw.tween_callback(func() -> void: panel.visible = false)

static func section_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font_bold())
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", GOLD)
	return label

static func field_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font_semi())
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", TEXT_DIM)
	return label

## Build the shared Desert Storm Theme resource (font + colours +
## button styles) and return it. Used by tools/make_theme.gd to
## write assets/theme/desert_storm_theme.tres; main.gd also applies
## it at runtime so the scene never depends on the .tres existing.
static func build_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = font_semi()
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", TEXT_MAIN)
	theme.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.85))
	theme.set_constant("shadow_offset_x", "Label", 1)
	theme.set_constant("shadow_offset_y", "Label", 1)
	theme.set_font("font", "Label", font_semi())
	theme.set_font("font", "Button", font_semi())
	theme.set_font("font", "LineEdit", font_semi())
	theme.set_font("font", "OptionButton", font_semi())
	theme.set_color("font_color", "Button", TEXT_MAIN)
	theme.set_color("font_hover_color", "Button", TEXT_MAIN)
	theme.set_color("font_pressed_color", "Button", GOLD_BRIGHT)
	theme.set_color("font_color", "LineEdit", TEXT_MAIN)
	theme.set_color("font_placeholder_color", "LineEdit", TEXT_DIM)
	theme.set_stylebox("normal", "Button", panel_stylebox(Color(0.16, 0.17, 0.22, 0.92), GOLD_DARK, 10, 1))
	theme.set_stylebox("hover", "Button", panel_stylebox(Color(0.24, 0.25, 0.33, 0.95), GOLD, 10, 1))
	theme.set_stylebox("pressed", "Button", panel_stylebox(Color(0.10, 0.11, 0.15, 0.95), GOLD, 10, 1))
	theme.set_stylebox("disabled", "Button", panel_stylebox(Color(0.20, 0.20, 0.20, 0.85), PANEL_BORDER, 10, 1))
	theme.set_stylebox("panel", "PanelContainer", panel_stylebox())
	theme.set_stylebox("normal", "LineEdit", panel_stylebox(Color(0.08, 0.09, 0.12, 0.95), PANEL_BORDER, 8, 1))
	theme.set_stylebox("focus", "LineEdit", panel_stylebox(Color(0.08, 0.09, 0.12, 0.95), GOLD, 8, 1))
	return theme
