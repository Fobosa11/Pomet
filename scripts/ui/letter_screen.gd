extends ScreenBase
## Экран письма: иллюстрация, имя семьи, текст и кнопка «в дневник».
## Экран только читает письмо; запись в дневник делает LetterService.mark_read().

var _letter_id: String = ""


func _build() -> void:
	_letter_id = String(payload.get("letter_id", ""))
	var letter := LetterService.get_letter(_letter_id)
	if letter.is_empty():
		_build_missing()
		return

	add_paper_background()
	add_top_bar(UIStrings.t("LETTER_TITLE", "Письмо из семьи"), true, "room_kitchen")

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_top = 170
	margin.offset_bottom = -40
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	add_child(margin)

	var col := UIKit.vbox(16)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(col)

	# Иллюстрация: 3:2 под ширину экрана, поэтому в кадр попадает весь стол.
	var art := UIKit.art("illo/letters_card.png")
	if art == null:
		art = UIKit.art("illo/letters.png")
	if art != null:
		var frame := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#f7ecd7")
		sb.set_corner_radius_all(16)
		sb.set_border_width_all(4)
		sb.border_color = Color("#b98d5e")
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		frame.add_theme_stylebox_override("panel", sb)
		var picture := UIKit.texture_rect(art, Vector2(0, 560))
		picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.clip_contents = true
		frame.add_child(picture)
		col.add_child(frame)

	var head := UIKit.hbox(12)
	head.add_child(UIKit.icon_text(&"envelope", LetterService.family_name(letter), 32))
	head.add_child(UIKit.flexible_spacer())
	if bool(letter.get("read", false)):
		head.add_child(UIKit.chip(&"letter", UIStrings.t("LETTER_READ", "прочитано"),
			PometTheme.INK_SOFT))
	col.add_child(head)

	var body := UIKit.label(LetterService.body_text(letter), 30, PometTheme.INK, true)
	col.add_child(body)

	col.add_child(UIKit.flexible_spacer())
	var button := UIKit.button(UIStrings.t("LETTER_TO_JOURNAL", "Записать в дневник"),
		&"letter", 30)
	button.custom_minimum_size = Vector2(0, 104)
	button.pressed.connect(_on_keep)
	col.add_child(button)


func _build_missing() -> void:
	add_paper_background()
	add_top_bar(UIStrings.t("LETTER_TITLE", "Письмо из семьи"))
	var col := UIKit.vbox(16)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_top = 220
	col.offset_left = 40
	col.offset_right = -40
	add_child(col)
	col.add_child(UIKit.label(UIStrings.t("LETTER_NOT_FOUND", "Письмо не найдено"),
		34, PometTheme.INK_SOFT, true))


func _on_keep() -> void:
	# Прочитанное письмо остаётся в истории и попадает в дневник.
	LetterService.mark_read(_letter_id)
	toast(UIStrings.t("LETTER_KEPT", "Письмо записано в дневник"))
	SceneRouter.back()
