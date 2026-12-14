extends ScreenBase


func _build() -> void:
	add_paper_background()
	add_top_bar(UIStrings.t("HUB_EVENTS", "События"))
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 170
	scroll.offset_bottom = -32
	scroll.offset_left = 32
	scroll.offset_right = -32
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var col := UIKit.vbox(12)
	scroll.add_child(col)
	col.add_child(UIKit.heading(Calendar.season_name(GameState.day), 38))
	col.add_child(_calendar())
	col.add_child(_today())
	col.add_child(_letters())


func _calendar() -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(10)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"week", UIStrings.t("EVENT_CALENDAR", "Календарь сезона"), 34))
	var grid := GridContainer.new()
	grid.columns = 7
	for i in range(28):
		var day_number := i + 1
		var lbl := UIKit.label("%d" % day_number, 28, PometTheme.INK if day_number == Calendar.day_of_season(GameState.day) else PometTheme.INK_SOFT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.custom_minimum_size = Vector2(0, 58)
		grid.add_child(lbl)
	col.add_child(grid)
	return panel


func _today() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(8)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"letter", UIStrings.t("EVENT_TODAY", "Сегодня"), 32))
	if GameState.pending_events.is_empty():
		col.add_child(UIKit.label(UIStrings.t("EVENT_NONE", "Спокойный день"), 28))
	else:
		for ev in GameState.pending_events:
			var row := UIKit.hbox(12)
			var person := person_art_for(StringName(ev.get("id", "")))
			if person != null:
				var pic := UIKit.texture_rect(person, Vector2(96, 96))
				pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
				row.add_child(pic)
			var texts := UIKit.vbox(4)
			texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			texts.add_child(UIKit.label(String(ev.get("title", "")), 28, PometTheme.INK, false, true))
			texts.add_child(UIKit.label(String(ev.get("body", "")), 28, PometTheme.INK_SOFT, true))
			row.add_child(texts)
			col.add_child(row)
	return panel


## Кто изображён в событии: берём person из данных события.
func person_art_for(event_id: StringName) -> Texture2D:
	var ev: EventDef = Database.events.get(event_id)
	if ev == null:
		return null
	return UIKit.person_art(ev.person)


func _letters() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(8)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"envelope", UIStrings.t("EVENT_LETTERS", "Письма"), 32))
	var letters := LetterService.all_for_list()
	if letters.is_empty():
		col.add_child(UIKit.label(UIStrings.t("EVENT_NO_LETTERS", "Новых писем нет"),
			28, PometTheme.INK_SOFT))
		return panel
	# Каждое письмо — кнопка: открывает экран с иллюстрацией и текстом.
	for entry in letters:
		var letter: Dictionary = entry
		var unread := not bool(letter.get("read", false))
		var row := UIKit.hbox(10)
		row.add_child(UIKit.icon_text(&"letter" if unread else &"envelope",
			LetterService.family_name(letter), 28,
			PometTheme.INK if unread else PometTheme.INK_SOFT))
		row.add_child(UIKit.flexible_spacer())
		if unread:
			row.add_child(UIKit.chip(&"letter", UIStrings.t("LETTER_UNREAD", "новое"),
				PometTheme.TERRACOTTA))
		var button := Button.new()
		button.flat = true
		button.custom_minimum_size = Vector2(0, 72)
		button.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.pressed.connect(func() -> void:
			AudioService.play_ui()
			SceneRouter.goto(&"letter", {"letter_id": String(letter.get("id", ""))}))
		col.add_child(button)
	return panel
