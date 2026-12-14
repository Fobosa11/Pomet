class_name PometTheme
extends RefCounted
## Единый Theme игры: цвета, шрифты, панели, кнопки — только отсюда.
## Кэшируется, поэтому создаётся один раз за сессию.

const INK := Color("#3b2a1b")
const INK_SOFT := Color("#6d543c")
const PAPER := Color("#f5e6c8")
const PAPER_DARK := Color("#e6cfa4")
const TERRACOTTA := Color("#8b3f2b")
const GOLD := Color("#c98b33")
const GREEN := Color("#6d8f4e")
const BLUE := Color("#4b6f8a")
const RED := Color("#a63e2e")

const UI := "res://assets/art/ui/"
const FONT_DIR := "res://assets/fonts/"

static var _cached: Theme
static var _body: Font
static var _body_bold: Font
static var _display: Font


static func get_theme() -> Theme:
	if _cached == null:
		_cached = _build()
	return _cached


static func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	return null


static func _system_font(names: Array, weight: int = 400) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(names)
	font.font_weight = weight
	font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	font.allow_system_fallback = true
	return font


## Свои шрифты (OFL, полная кириллица). Системные — только аварийный запас:
## на Android Georgia и PT Serif отсутствуют, и без файлов игра теряет облик.
static func _font_file(file: String, fallback_names: Array) -> Font:
	var path := FONT_DIR + file
	if ResourceLoader.exists(path):
		var font: FontFile = load(path)
		return font
	return _system_font(fallback_names)


static func body_font() -> Font:
	if _body == null:
		_body = _font_file("PTSans-Regular.ttf",
			["PT Sans", "Noto Sans", "DejaVu Sans", "Roboto"])
	return _body


static func body_bold_font() -> Font:
	if _body_bold == null:
		_body_bold = _font_file("PTSans-Bold.ttf",
			["PT Sans", "Noto Sans", "DejaVu Sans", "Roboto"])
	return _body_bold


static func display_font() -> Font:
	if _display == null:
		_display = _font_file("PTSerif-Bold.ttf",
			["PT Serif", "Noto Serif", "Georgia", "DejaVu Serif"])
	return _display


static func _texture_box(path: String, margin: int, content: Vector4) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = _tex(path)
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = content.x
	sb.content_margin_top = content.y
	sb.content_margin_right = content.z
	sb.content_margin_bottom = content.w
	return sb


static func _flat(color: Color, radius: int, border: int, border_color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.border_color = border_color
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	sb.shadow_color = Color(0.23, 0.15, 0.07, 0.25)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func _build() -> Theme:
	var theme := Theme.new()
	theme.default_font = body_font()
	theme.default_font_size = 32

	# --- Label ---
	theme.set_color("font_color", "Label", INK)
	theme.set_font_size("font_size", "Label", 32)

	# --- Buttons ---
	var normal := _texture_box(UI + "btn_wood.png", 42, Vector4(46, 18, 46, 18))
	var hover := _texture_box(UI + "btn_wood.png", 42, Vector4(46, 18, 46, 18))
	hover.modulate_color = Color(1.07, 1.05, 0.98)
	var pressed := _texture_box(UI + "btn_wood.png", 42, Vector4(46, 18, 46, 18))
	pressed.modulate_color = Color(0.86, 0.82, 0.75)
	var disabled := _texture_box(UI + "btn_wood.png", 42, Vector4(46, 18, 46, 18))
	disabled.modulate_color = Color(0.7, 0.68, 0.64)
	theme.set_stylebox("normal", "Button", normal)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("disabled", "Button", disabled)
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_font("font", "Button", display_font())
	theme.set_font_size("font_size", "Button", 38)
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", Color("#2b1d10"))
	theme.set_color("font_pressed_color", "Button", Color("#241708"))
	theme.set_color("font_disabled_color", "Button", Color("#7d6c58"))
	theme.set_constant("icon_max_width", "Button", 56)
	theme.set_constant("h_separation", "Button", 14)

	# --- Panels ---
	var panel := _texture_box(UI + "panel_dialog.png", 26, Vector4(40, 30, 40, 30))
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_stylebox("panel", "Panel", panel)

	var card := _flat(PAPER, 22, 4, Color("#c9a878"))
	theme.set_type_variation("CardPanel", "PanelContainer")
	theme.set_stylebox("panel", "CardPanel", card)

	# --- ProgressBar ---
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("#d8bf95")
	bar_bg.set_corner_radius_all(12)
	bar_bg.content_margin_top = 12
	bar_bg.content_margin_bottom = 12
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = GREEN
	bar_fill.set_corner_radius_all(12)
	theme.set_stylebox("background", "ProgressBar", bar_bg)
	theme.set_stylebox("fill", "ProgressBar", bar_fill)
	theme.set_color("font_color", "ProgressBar", INK)

	# --- RichTextLabel ---
	theme.set_color("default_color", "RichTextLabel", INK)
	theme.set_font("normal_font", "RichTextLabel", body_font())
	theme.set_font_size("normal_font_size", "RichTextLabel", 32)

	# --- CheckButton: только переключатель и подпись, без деревянной плашки ---
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		theme.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())
	theme.set_font_size("font_size", "CheckButton", 30)
	theme.set_color("font_color", "CheckButton", INK)
	theme.set_color("font_hover_color", "CheckButton", INK)
	theme.set_constant("h_separation", "CheckButton", 16)

	# --- HSlider ---
	var slider_bg := StyleBoxFlat.new()
	slider_bg.bg_color = Color("#dcc49b")
	slider_bg.set_corner_radius_all(10)
	slider_bg.content_margin_top = 10
	slider_bg.content_margin_bottom = 10
	var slider_fill := StyleBoxFlat.new()
	slider_fill.bg_color = GOLD
	slider_fill.set_corner_radius_all(10)
	theme.set_stylebox("slider", "HSlider", slider_bg)
	theme.set_stylebox("grabber_area", "HSlider", slider_fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", slider_fill)
	var grabber := _tex(UI + "slider_grabber.png")
	if grabber != null:
		theme.set_icon("grabber", "HSlider", grabber)
		theme.set_icon("grabber_highlight", "HSlider", grabber)

	# --- ScrollContainer / VScrollBar ---
	var scroll := StyleBoxFlat.new()
	scroll.bg_color = Color(0, 0, 0, 0)
	theme.set_stylebox("panel", "ScrollContainer", scroll)

	# --- LineEdit (слоты сохранений, имена) ---
	var le := _flat(Color("#fbf0d8"), 14, 3, Color("#c2a374"))
	theme.set_stylebox("normal", "LineEdit", le)
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_font("font", "LineEdit", body_font())
	theme.set_font_size("font_size", "LineEdit", 32)

	return theme


## Цвет состояния для полосок и чипов.
static func stat_color(value: float) -> Color:
	if value >= 66.0:
		return GREEN
	if value >= 33.0:
		return GOLD
	return RED
