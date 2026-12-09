extends ScreenBase
## Настройки: звук, язык, доступность, ручные слоты сохранений.


func _build() -> void:
	add_paper_background()
	add_top_bar(UIStrings.t("MENU_SETTINGS", "Настройки"))

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 170
	scroll.offset_bottom = -40
	scroll.offset_left = 40
	scroll.offset_right = -40
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var col := UIKit.vbox(22)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)

	col.add_child(_sound_panel())
	col.add_child(_language_panel())
	col.add_child(_accessibility_panel())
	col.add_child(_saves_panel())


func _section(title: String, icon_name: StringName) -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(14)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(icon_name, title, 36))
	return panel


func _section_body(panel: PanelContainer) -> VBoxContainer:
	return panel.get_child(0) as VBoxContainer


func _sound_panel() -> PanelContainer:
	var panel := _section(UIStrings.t("SET_SOUND", "Звук"), &"sound")
	var col := _section_body(panel)
	col.add_child(_slider_row(UIStrings.t("SET_MASTER", "Общая громкость"), &"sound", "master_volume"))
	col.add_child(_slider_row(UIStrings.t("SET_MUSIC", "Музыка"), &"music", "music_volume"))
	col.add_child(_slider_row(UIStrings.t("SET_SFX", "Эффекты"), &"vibration", "sfx_volume"))
	return panel


func _slider_row(title: String, icon_name: StringName, setting_key: String) -> HBoxContainer:
	var row := UIKit.hbox(16)
	var label := UIKit.icon_text(icon_name, title, 28)
	label.custom_minimum_size = Vector2(330, 0)
	row.add_child(label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = float(SettingsService.get_value(setting_key))
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(0, 64)
	row.add_child(slider)

	var value_label := UIKit.label("%d%%" % int(round(slider.value * 100.0)), 26, PometTheme.INK_SOFT)
	value_label.custom_minimum_size = Vector2(90, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)

	slider.value_changed.connect(func(value: float) -> void:
		SettingsService.set_value(setting_key, value)
		value_label.text = "%d%%" % int(round(value * 100.0)))
	return row


func _language_panel() -> PanelContainer:
	var panel := _section(UIStrings.t("SET_LANGUAGE", "Язык"), &"language")
	var col := _section_body(panel)
	var row := UIKit.hbox(16)
	var current := SettingsService.get_locale()
	for code in ["ru", "en"]:
		var label_text := "Русский" if code == "ru" else "English"
		var btn := UIKit.button(label_text, &"", 30)
		btn.custom_minimum_size = Vector2(0, 100)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIKit.set_enabled_state(btn, current != code)
		btn.pressed.connect(func() -> void:
			SettingsService.set_locale(code)
			SceneRouter.replace(&"settings"))
		row.add_child(btn)
	col.add_child(row)
	return panel


func _accessibility_panel() -> PanelContainer:
	var panel := _section(UIStrings.t("SET_ACCESS", "Доступность"), &"accessibility")
	var col := _section_body(panel)

	var motion := CheckButton.new()
	motion.text = UIStrings.t("SET_REDUCE_MOTION", "Уменьшить движение")
	motion.button_pressed = SettingsService.reduce_motion()
	motion.add_theme_font_size_override("font_size", 30)
	motion.toggled.connect(func(value: bool) -> void: SettingsService.set_value("reduce_motion", value))
	col.add_child(motion)

	var colorblind := CheckButton.new()
	colorblind.text = UIStrings.t("SET_COLORBLIND", "Режим для дальтоников")
	colorblind.button_pressed = bool(SettingsService.get_value("colorblind"))
	colorblind.add_theme_font_size_override("font_size", 30)
	colorblind.toggled.connect(func(value: bool) -> void: SettingsService.set_value("colorblind", value))
	col.add_child(colorblind)

	var scale_row := UIKit.hbox(16)
	scale_row.add_child(UIKit.icon_text(&"sort", UIStrings.t("SET_TEXT_SCALE", "Масштаб текста"), 28))
	var options := OptionButton.new()
	options.add_theme_font_size_override("font_size", 28)
	options.custom_minimum_size = Vector2(260, 84)
	var values := [1.0, 1.25, 1.5]
	for i in range(values.size()):
		options.add_item("%d%%" % int(values[i] * 100.0), i)
	options.selected = values.find(float(SettingsService.get_value("text_scale")))
	if options.selected < 0:
		options.selected = 0
	options.item_selected.connect(func(index: int) -> void:
		SettingsService.set_value("text_scale", values[index])
		get_tree().root.content_scale_factor = values[index])
	scale_row.add_child(options)
	col.add_child(scale_row)
	return panel


func _saves_panel() -> PanelContainer:
	var panel := _section(UIStrings.t("SET_SAVES", "Сохранения"), &"save")
	var col := _section_body(panel)
	for slot in [SaveService.AUTOSAVE_SLOT, 1, 2, 3]:
		col.add_child(_slot_row(slot))
	return panel


func _slot_row(slot: int) -> HBoxContainer:
	var row := UIKit.hbox(12)
	var title := UIStrings.t("SET_AUTOSAVE", "Автосейв") if slot == 0 else "%s %d" % [UIStrings.t("SET_SLOT", "Слот"), slot]
	var summary := SaveService.slot_summary(slot)
	var subtitle := UIStrings.t("SET_SLOT_EMPTY", "пусто")
	if not summary.is_empty():
		subtitle = UIStrings.tf("SET_SLOT_INFO", "День %d · %d собак", [summary["day"], summary["dogs"]])

	var info := UIKit.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UIKit.label(title, 32))
	info.add_child(UIKit.label(subtitle, 24, PometTheme.INK_SOFT))
	row.add_child(info)

	if slot != 0:
		var save_btn := UIKit.button(UIStrings.t("SET_SAVE", "Сохранить"), &"save", 22)
		save_btn.custom_minimum_size = Vector2(230, 92)
		UIKit.set_enabled_state(save_btn, GameState.started)
		save_btn.pressed.connect(func() -> void:
			if SaveService.save_game(slot):
				toast(UIStrings.t("SET_SAVED", "Сохранено"))
				SceneRouter.replace(&"settings"))
		row.add_child(save_btn)

	var load_btn := UIKit.button(UIStrings.t("SET_LOAD", "Загрузить"), &"load", 22)
	load_btn.custom_minimum_size = Vector2(230, 92)
	UIKit.set_enabled_state(load_btn, not summary.is_empty())
	load_btn.pressed.connect(func() -> void:
		if SaveService.load_game(slot):
			SceneRouter.replace(&"hub")
		else:
			toast(UIStrings.t("ERROR_SAVE_DAMAGED", "Сейв повреждён")))
	row.add_child(load_btn)
	return row
