class_name ScreenBase
extends Control
## База экрана: полноэкранный Control, который строит содержимое в _build().
## Роутер вызывает setup(payload) ДО добавления в дерево.

var payload: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build()


func setup(p: Dictionary) -> void:
	payload = p if p != null else {}


func _build() -> void:
	pass


## Бумажный фон на весь экран + мягкая виньетка.
func add_paper_background() -> void:
	var tex := UIKit.art("ui/paper_bg.png")
	if tex == null:
		var fallback := ColorRect.new()
		fallback.color = PometTheme.PAPER
		fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fallback)
		return
	var tr := TextureRect.new()
	tr.texture = tex
	tr.stretch_mode = TextureRect.STRETCH_TILE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	move_child(tr, 0)

	var vig := UIKit.art("ui/vignette.png")
	if vig != null:
		var vt := TextureRect.new()
		vt.texture = vig
		vt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vt.stretch_mode = TextureRect.STRETCH_SCALE
		vt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(vt)


## Верхняя панель с кнопкой «назад», заголовком и (необязательно) картинкой места.
func add_top_bar(title: String, back_enabled: bool = true, scene_art: String = "") -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 16)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 28
	bar.offset_right = -28
	bar.offset_top = 36
	bar.offset_bottom = 160
	bar.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(bar)
	if back_enabled:
		var back_btn := UIKit.icon_button(&"back", "Назад", 96)
		back_btn.pressed.connect(func() -> void: SceneRouter.back())
		bar.add_child(back_btn)
	var title_label := UIKit.heading(title, 52)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(title_label)
	# Маленькая картинка места (комната, поле) справа в заголовке.
	# Спрайты ~180 px, поэтому показываем их без растяжения — 1:1.
	if not scene_art.is_empty():
		var tex := UIKit.art("env/" + scene_art + ".png")
		if tex != null:
			var pic := UIKit.texture_rect(tex, Vector2(124, 100))
			pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bar.add_child(pic)
	return bar


## Тост внизу экрана: короткое сообщение без модалки.
func toast(text: String) -> void:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.23, 0.16, 0.09, 0.92)
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", sb)
	var lbl := UIKit.label(text, 30, PometTheme.PAPER)
	panel.add_child(lbl)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.position.y -= 180
	add_child(panel)
	panel.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.18)
	tween.tween_interval(1.7)
	tween.tween_property(panel, "modulate:a", 0.0, 0.35)
	tween.tween_callback(panel.queue_free)
