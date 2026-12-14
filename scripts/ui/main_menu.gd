extends ScreenBase
## Главное меню: лого на доске, «Продолжить», «Новая игра», «Настройки».


func _build() -> void:
	add_paper_background()
	AudioService.play_music("menu")

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 84)
	margin.add_theme_constant_override("margin_right", 84)
	margin.add_theme_constant_override("margin_top", 90)
	margin.add_theme_constant_override("margin_bottom", 70)
	add_child(margin)

	var col := UIKit.vbox(22)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(col)

	col.add_child(_logo())
	col.add_child(UIKit.spacer(18))

	if SaveService.has_save(SaveService.AUTOSAVE_SLOT):
		var summary := SaveService.slot_summary(SaveService.AUTOSAVE_SLOT)
		var continue_btn := UIKit.button(UIStrings.t("MENU_CONTINUE", "Продолжить"), &"fast_forward", 40)
		continue_btn.pressed.connect(_on_continue)
		col.add_child(continue_btn)
		var hint := UIKit.label(
			UIStrings.tf("MENU_LAST_SAVE", "День %d · %d собак", [summary.get("day", 1), summary.get("dogs", 0)]),
			24, PometTheme.INK_SOFT)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(hint)

	var new_btn := UIKit.button(UIStrings.t("MENU_NEW", "Новая игра"), &"plus", 40)
	new_btn.pressed.connect(_on_new_game)
	col.add_child(new_btn)

	var settings_btn := UIKit.button(UIStrings.t("MENU_SETTINGS", "Настройки"), &"gear", 40)
	settings_btn.pressed.connect(func() -> void: SceneRouter.goto(&"settings"))
	col.add_child(settings_btn)

	col.add_child(UIKit.flexible_spacer())
	col.add_child(_intro())
	col.add_child(UIKit.flexible_spacer())
	col.add_child(_postcard())
	col.add_child(_footer())


func _intro() -> PanelContainer:
	var panel := UIKit.card_panel(16)
	var col := UIKit.vbox(12)
	panel.add_child(col)
	var text := UIKit.label(UIStrings.t("MENU_INTRO",
		"Питомник, который растёт вместе с вами: щенки и родословные, выставки и семьи, письма, которые приходят через годы."),
		29, PometTheme.INK, true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(text)

	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 10)
	chips.add_child(UIKit.chip(&"dna", UIStrings.t("MENU_CHIP_GENETICS", "генетика")))
	chips.add_child(UIKit.chip(&"cup", UIStrings.t("MENU_CHIP_SHOWS", "выставки")))
	chips.add_child(UIKit.chip(&"letter", UIStrings.t("MENU_CHIP_LETTERS", "письма")))
	col.add_child(chips)
	return panel


func _postcard() -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(0, 250)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#f7ecd7")
	sb.set_border_width_all(6)
	sb.border_color = Color("#b98d5e")
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0.28, 0.18, 0.09, 0.24)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 5)
	frame.add_theme_stylebox_override("panel", sb)
	var picture := TextureRect.new()
	picture.texture = UIKit.yard_background("summer", false)
	if picture.texture == null:
		picture.texture = UIKit.art("env/bg_farm.png")
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(picture)
	return frame


func _logo() -> PanelContainer:
	var board := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	var tex := UIKit.art("ui/panel_board.png")
	sb.texture = tex
	sb.texture_margin_left = 46
	sb.texture_margin_right = 46
	sb.texture_margin_top = 52
	sb.texture_margin_bottom = 40
	sb.content_margin_left = 70
	sb.content_margin_right = 70
	sb.content_margin_top = 120
	sb.content_margin_bottom = 80
	board.add_theme_stylebox_override("panel", sb)

	var col := UIKit.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	board.add_child(col)

	var title := UIKit.heading(UIStrings.t("GAME_TITLE", "Помёт"), 104)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	var subtitle := UIKit.label(UIStrings.t("GAME_SUBTITLE", "тихий питомник немецких овчарок"), 28, PometTheme.INK_SOFT)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(subtitle)
	return board


func _footer() -> VBoxContainer:
	var box := UIKit.vbox(4)
	var note := UIKit.label(UIStrings.t("MENU_OFFLINE", "Полностью офлайн · без рекламы и покупок"), 24, PometTheme.INK_SOFT)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	var version := UIKit.label("v0.1 · этап M0 — каркас", 22, Color(PometTheme.INK_SOFT, 0.7))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(version)
	return box


func _on_continue() -> void:
	if SaveService.load_game(SaveService.AUTOSAVE_SLOT):
		SceneRouter.replace(&"hub")
	else:
		toast(UIStrings.t("ERROR_SAVE_DAMAGED", "Сейв повреждён"))


func _on_new_game() -> void:
	GameState.new_game()
	SaveService.autosave()
	SceneRouter.replace(&"hub")
