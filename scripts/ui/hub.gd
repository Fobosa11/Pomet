extends ScreenBase
## Хаб: двор, календарь, собаки, разделы, кнопка «Дальше».


func _build() -> void:
	add_paper_background()

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 32)
	add_child(margin)

	var col := UIKit.vbox(16)
	margin.add_child(col)
	col.add_child(_top_bar())
	col.add_child(_postcard())
	col.add_child(_dogs_panel())
	col.add_child(_journal_panel())
	col.add_child(_tutorial_panel())
	col.add_child(_actions())
	col.add_child(_next_day_button())


func _top_bar() -> PanelContainer:
	var bar := UIKit.card_panel(6)
	var row := UIKit.hbox(16)
	bar.add_child(row)
	row.add_child(UIKit.icon_text(&"coin", UIKit.format_int(GameState.money), 32))
	row.add_child(UIKit.icon_text(&"reputation", str(GameState.reputation), 32))
	row.add_child(UIKit.flexible_spacer())
	row.add_child(UIKit.icon_text(Calendar.season_icon(GameState.day), TimeService.date_text(), 25))
	return bar


func _postcard() -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(0, 400)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#f7ecd7")
	sb.set_border_width_all(6)
	sb.border_color = Color("#b98d5e")
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0.28, 0.18, 0.09, 0.26)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 6)
	frame.add_theme_stylebox_override("panel", sb)

	var season := String(Calendar.season(GameState.day))
	var tex := UIKit.art("env/house_" + season + ".png")
	if tex == null:
		tex = UIKit.art("env/bg_farm.png")
	var picture := TextureRect.new()
	picture.texture = tex
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(picture)
	return frame


func _dogs_panel() -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(8)
	panel.add_child(col)

	var head := UIKit.hbox(12)
	head.add_child(UIKit.icon_text(&"pedigree", UIStrings.t("HUB_KENNEL", "Питомник"), 34))
	head.add_child(UIKit.flexible_spacer())
	var dogs := GameState.alive_dogs()
	head.add_child(UIKit.icon_text(&"puppy", _dogs_count_text(dogs.size()), 26))
	col.add_child(head)

	if dogs.is_empty():
		var empty := UIKit.label(UIStrings.t("HUB_NO_DOGS", "В питомнике пока никого нет."), 28, PometTheme.INK_SOFT, true)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(empty)
		return panel

	var list := UIKit.vbox(8)
	if dogs.size() > 3:
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(0, 3 * 132)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		col.add_child(scroll)
	else:
		col.add_child(list)

	for i in range(dogs.size()):
		list.add_child(_dog_row(dogs[i], i))
	# Свободные вольеры: намёк на рост питомника.
	var free_slots := clampi(3 - dogs.size(), 0, 2)
	for _i in range(free_slots):
		list.add_child(_empty_slot())
	return panel


func _empty_slot() -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(0, 108)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.95, 0.9, 0.81, 0.45)
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(2)
	sb.border_color = Color("#d3b98d")
	sb.content_margin_left = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	var row := UIKit.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(UIKit.icon_text(&"home", UIStrings.t("HUB_FREE_SLOT", "Свободный вольер"), 24, PometTheme.INK_SOFT))
	p.add_child(row)
	return p


func _dogs_count_text(count: int) -> String:
	var mod10 := count % 10
	var mod100 := count % 100
	if mod10 == 1 and mod100 != 11:
		return UIStrings.tf("HUB_DOGS_ONE", "%d собака", [count])
	if mod10 >= 2 and mod10 <= 4 and (mod100 < 12 or mod100 > 14):
		return UIStrings.tf("HUB_DOGS_FEW", "%d собаки", [count])
	return UIStrings.tf("HUB_DOGS_MANY", "%d собак", [count])


## Дневник дня: короткая живая заметка вместо пустого места.
func _journal_panel() -> PanelContainer:
	var panel := UIKit.card_panel(16)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := UIKit.vbox(10)
	panel.add_child(col)

	var head := UIKit.hbox(12)
	head.add_child(UIKit.icon_text(&"letter", UIStrings.t("HUB_JOURNAL", "Дневник"), 32))
	head.add_child(UIKit.flexible_spacer())
	head.add_child(UIKit.label(_weather_text(), 24, PometTheme.INK_SOFT))
	col.add_child(head)

	var note := UIKit.label(_journal_text(), 28, PometTheme.INK, true)
	note.size_flags_vertical = Control.SIZE_EXPAND_FILL
	note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	col.add_child(note)

	var footer := UIKit.hbox(20)
	footer.add_child(UIKit.icon_text(&"food", _food_text(), 24, PometTheme.INK_SOFT))
	footer.add_child(UIKit.icon_text(&"hourglass", _reputation_note(), 24, PometTheme.INK_SOFT))
	col.add_child(footer)

	var fresh := _today_litter()
	if not fresh.is_empty():
		var open := UIKit.button(UIStrings.t("HUB_OPEN_LITTER", "Посмотреть помёт"), &"puppy", 24)
		open.custom_minimum_size = Vector2(0, 92)
		var litter_id := String(fresh.get("id", ""))
		open.pressed.connect(func() -> void:
			SceneRouter.goto(&"litter", {"litter_id": litter_id}))
		col.add_child(open)
	return panel


## Помёт, родившийся сегодня (или {}).
func _today_litter() -> Dictionary:
	if GameState.litters.is_empty():
		return {}
	var last: Dictionary = GameState.litters.back()
	if int(last.get("born_day", -1)) != GameState.day:
		return {}
	return last


func _weather_text() -> String:
	var weather := [
		[&"clear", "Ясно"],
		[&"cloudy", "Облачно"],
		[&"rain", "Дождь"],
		[&"wind", "Ветер"],
	]
	var index := (GameState.day * 7 + Calendar.season_index(GameState.day)) % weather.size()
	var entry: Array = weather[index]
	return UIStrings.t("WEATHER_" + String(entry[0]).to_upper(), String(entry[1]))


func _food_text() -> String:
	var days := int(Database.balance_value("start.food_days", 14))
	return UIStrings.tf("HUB_FOOD", "Корм: %d дн.", [days])


func _reputation_note() -> String:
	return UIStrings.tf("HUB_NEXT_WEEK", "До новой недели: %d дн.", [7 - (Calendar.zero_based(GameState.day) % 7)])


func _journal_text() -> String:
	var dogs := GameState.alive_dogs()
	if dogs.is_empty():
		return UIStrings.t("HUB_JOURNAL_EMPTY", "В питомнике тихо. Двор пуст, и это ненадолго.")
	var first := dogs[0]
	var parts: Array[String] = []
	parts.append(UIStrings.tf("HUB_JOURNAL_INTRO", "День %d. %s, погода %s.",
		[Calendar.day_of_season(GameState.day), Calendar.season_name(GameState.day), _weather_text().to_lower()]))
	parts.append(UIStrings.tf("HUB_JOURNAL_FIRST", "%s %s.", [first.display_name, _dog_mood_phrase(first, 0)]))
	if dogs.size() > 1:
		parts.append(UIStrings.tf("HUB_JOURNAL_SECOND", "%s %s.", [dogs[1].display_name, _dog_mood_phrase(dogs[1], 1)]))
	for entry in GameState.active_pregnancies():
		var pregnancy: Dictionary = entry
		var mother := GameState.find_dog(StringName(String(pregnancy.get("mother_id", ""))))
		if mother == null:
			continue
		var left := maxi(0, int(pregnancy.get("due_day", GameState.day)) - GameState.day)
		parts.append(UIStrings.tf("HUB_JOURNAL_PREG", "%s ждёт щенков: роды через %d дн.",
			[mother.display_name, left]))
	var fresh := _today_litter()
	if not fresh.is_empty():
		parts.append(UIStrings.tf("HUB_JOURNAL_BORN", "Родились щенки: %d.",
			[int(fresh.get("born", 0))]))
	parts.append(UIStrings.t("HUB_JOURNAL_OUTRO", "Работа идёт своим чередом: корм, прогулки, короткая тренировка."))
	return "\n".join(parts)


func _dog_mood_phrase(dog: DogData, index: int) -> String:
	var happy := ["с утра носится по двору и заглядывает в глаза", "выкопал яму у забора и очень собой доволен"]
	match DogService.condition(dog):
		&"happy": return happy[index % happy.size()]
		&"sick": return UIStrings.t("JOURNAL_SICK", "лежит в тени и неохотно встаёт")
		&"tired": return UIStrings.t("JOURNAL_TIRED", "дремлет у крыльца, положив голову на лапы")
		&"anxious": return UIStrings.t("JOURNAL_ANXIOUS", "держится рядом и вздрагивает от шума")
		_: return UIStrings.t("JOURNAL_CALM", "спокойно отдыхает после прогулки")


func _dog_row(dog: DogData, _index: int) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 150)
	btn.add_theme_stylebox_override("normal", _row_style(Color(0.99, 0.95, 0.86, 0.9)))
	btn.add_theme_stylebox_override("hover", _row_style(Color(1.0, 0.99, 0.94, 1.0)))
	btn.add_theme_stylebox_override("pressed", _row_style(Color(0.94, 0.89, 0.79, 1.0)))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.pressed.connect(func() -> void:
		AudioService.play_ui()
		SceneRouter.goto(&"dog_card", {"dog_id": dog.id}))

	var row := UIKit.hbox(16)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -16
	row.offset_top = 6
	row.offset_bottom = -6
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(row)

	var sprite := UIKit.dog_sprite(dog.stage_id(GameState.day))
	if sprite != null:
		var picture := UIKit.texture_rect(sprite, Vector2(128, 104))
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(picture)

	var info := UIKit.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)

	info.add_child(UIKit.heading(dog.display_name, 36, PometTheme.INK))

	var meta := UIKit.hbox(14)
	meta.add_child(UIKit.icon_text(_sex_icon(dog), _sex_text(dog), 22, PometTheme.INK_SOFT))
	meta.add_child(UIKit.icon_text(dog.stage_id(GameState.day), _stage_text(dog), 22, PometTheme.INK_SOFT))
	info.add_child(meta)

	var right := UIKit.hbox(10)
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not GameState.pregnancy_of(dog.id).is_empty():
		right.add_child(UIKit.chip(&"hourglass", UIStrings.t("STATUS_PREGNANT", "ждёт щенков"), Color("#f0dcae")))
	right.add_child(UIKit.chip(_condition_icon(dog), _condition_text(dog), _condition_tint(dog)))
	row.add_child(right)
	return btn


func _row_style(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(2)
	sb.border_color = Color("#d3b98d")
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _sex_icon(dog: DogData) -> StringName:
	return &"female" if dog.is_female() else &"male"


func _sex_text(dog: DogData) -> String:
	return UIStrings.t("SEX_FEMALE", "Сука") if dog.is_female() else UIStrings.t("SEX_MALE", "Кобель")


func _stage_text(dog: DogData) -> String:
	var key := "STAGE_" + String(dog.stage_id(GameState.day)).to_upper()
	var defaults := {"puppy": "Щенок", "teen": "Подросток", "adult": "Взрослая", "senior": "Пожилой"}
	return UIStrings.t(key, defaults.get(String(dog.stage_id(GameState.day)), "")) + " · " + dog.age_text(GameState.day)


func _condition_text(dog: DogData) -> String:
	var defaults := {"happy": "в порядке", "calm": "спокоен", "tired": "устал", "anxious": "тревожно", "sick": "болеет"}
	var cond := String(DogService.condition(dog))
	return UIStrings.t("COND_" + cond.to_upper(), defaults.get(cond, ""))


func _condition_icon(dog: DogData) -> StringName:
	return DogService.condition_icon(dog)


func _condition_tint(dog: DogData) -> Color:
	match DogService.condition(dog):
		&"sick": return Color("#ecd0c6")
		&"anxious": return Color("#eee0c4")
		&"happy": return Color("#d7e6bd")
		_: return PometTheme.PAPER_DARK


func _tutorial_panel() -> PanelContainer:
	var panel := UIKit.card_panel(10)
	var row := UIKit.hbox(12)
	panel.add_child(row)
	row.add_child(UIKit.icon_text(&"info", UIStrings.t("HUB_TUTORIAL", "Советы"), 30))
	var tip := UIStrings.t("TUTORIAL_FEED", "Кормите собаку и следите за запасом")
	match GameState.tutorial_step:
		1: tip = UIStrings.t("TUTORIAL_TRAIN", "Тренируйте команды поощрением")
		2: tip = UIStrings.t("TUTORIAL_FAMILY", "Подбирайте щенков подходящим семьям")
	row.add_child(UIKit.label(tip, 24, PometTheme.INK_SOFT))
	return panel


func _actions() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)

	var entries := [
		[UIStrings.t("HUB_BREEDING", "Разведение"), &"bond", &"breeding"],
		[UIStrings.t("HUB_TRAINING", "Тренировка"), &"cup", &"training"],
		[UIStrings.t("HUB_VET", "Ветеринар"), &"stethoscope", &"vet"],
		[UIStrings.t("HUB_FAMILIES", "Семьи"), &"home", &"families"],
		[UIStrings.t("HUB_EVENTS", "События"), &"letter", &"events"],
		[UIStrings.t("HUB_SHOP", "Магазин"), &"coin", &"shop"],
	]
	for entry in entries:
		var target: StringName = entry[2]
		var btn := UIKit.button(String(entry[0]), entry[1], 24)
		btn.custom_minimum_size = Vector2(0, 122)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_section.bind(target))
		grid.add_child(btn)
	return grid


func _on_section(screen: StringName) -> void:
	if screen != &"":
		SceneRouter.goto(screen, {}, true)
		return
	toast(UIStrings.t("SOON", "Раздел появится на следующем этапе"))


func _next_day_button() -> Button:
	var btn := UIKit.button(
		UIStrings.tf("HUB_NEXT_DAY", "Дальше · День %d", [_next_day_number()]),
		&"fast_forward", 38)
	btn.custom_minimum_size = Vector2(0, 140)
	btn.pressed.connect(_on_next_day)
	return btn


func _next_day_number() -> int:
	return GameState.day + 1


func _on_next_day() -> void:
	TimeService.advance_day(1)
	GameState.advance_tutorial(2)
	SceneRouter.goto(&"hub", {}, false)
