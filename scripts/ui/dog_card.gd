extends ScreenBase
## Карточка собаки: портрет, состояние, генетика, родословная-превью, действия.

var dog: DogData



func setup(p: Dictionary) -> void:
	payload = p
	dog = GameState.get_dog(StringName(p.get("dog_id", "")))


func _build() -> void:
	add_paper_background()
	if dog == null:
		toast(UIStrings.t("ERROR_NO_DOG", "Собака не найдена"))
		return

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 32)
	add_child(margin)

	var col := UIKit.vbox(14)
	margin.add_child(col)
	col.add_child(_header())
	col.add_child(_hero())
	col.add_child(_stats_panel())
	col.add_child(_genetics_panel())
	col.add_child(_pedigree_panel())
	col.add_child(_notes_panel())
	col.add_child(_actions())


## Заметки: короткие подсказки из текущего состояния собаки.
func _notes_panel() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := UIKit.vbox(10)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"info", UIStrings.t("DOG_NOTES", "Заметки"), 32))
	for tip in _notes():
		col.add_child(UIKit.icon_text(tip[0], tip[1], 27, PometTheme.INK))
	col.add_child(UIKit.flexible_spacer())
	return panel


func _notes() -> Array:
	var out: Array = []
	if dog.is_sick():
		out.append([HealthService.icon_of(dog.illness_id()), HealthService.sickness_text(dog)])
	if dog.bond < 50.0:
		out.append([&"bond", UIStrings.t("NOTE_BOND", "Связь пока неглубокая — больше времени вместе.")])
	if dog.energy < 40.0:
		out.append([&"sleep", UIStrings.t("NOTE_ENERGY", "Энергия на исходе: собаке нужен отдых.")])
	if dog.stress > 40.0:
		out.append([&"mood", UIStrings.t("NOTE_STRESS", "Тревожность повышена: помогут спокойные прогулки.")])
	if dog.health < 70.0 and not dog.is_sick():
		out.append([&"stethoscope", UIStrings.t("NOTE_HEALTH", "Здоровье проседает — стоит позвать ветеринара.")])
	if out.is_empty():
		out.append([&"cup", UIStrings.t("NOTE_FINE", "Всё ровно: хороший день для тренировки.")])
	return out


func _header() -> HBoxContainer:
	var bar := UIKit.hbox(14)
	var back := UIKit.icon_button(&"back", UIStrings.t("COMMON_BACK", "Назад"), 92)
	back.pressed.connect(func() -> void: SceneRouter.back())
	bar.add_child(back)
	var title := UIKit.heading(dog.display_name, 50)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(title)
	bar.add_child(_chip(_sex_icon(), _sex_text()))
	return bar


func _hero() -> HBoxContainer:
	var hero := UIKit.hbox(20)

	var portrait_tex := UIKit.dog_face(dog)
	if portrait_tex == null:
		portrait_tex = UIKit.dog_portrait(dog)
	if portrait_tex != null:
		var frame := UIKit.vbox(6)
		frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var portrait := UIKit.texture_rect(portrait_tex, Vector2(360, 360))
		portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		frame.add_child(portrait)
		frame.add_child(UIKit.icon_text(dog.emotion_icon(), dog.emotion_text(), 28,
			PometTheme.INK_SOFT))
		hero.add_child(frame)

	var info := UIKit.vbox(8)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.add_child(info)

	info.add_child(UIKit.heading(dog.display_name, 56))

	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	chips.add_child(UIKit.chip(_sex_icon(), _sex_text()))
	chips.add_child(UIKit.chip(dog.stage_id(GameState.day), _stage_text()))
	chips.add_child(UIKit.chip(&"pedigree", _breed_text()))
	info.add_child(chips)

	info.add_child(UIKit.icon_text(&"day",
		UIStrings.tf("DOG_AGE", "Возраст: %s", [dog.age_text(GameState.day)]), 28, PometTheme.INK_SOFT))

	var cond_row := UIKit.hbox(10)
	cond_row.add_child(UIKit.chip(DogService.condition_icon(dog), _condition_text(), _condition_tint()))
	if dog.is_sick():
		cond_row.add_child(UIKit.chip(HealthService.icon_of(dog.illness_id()),
			HealthService.title_of(dog.illness_id()), Color("#ecd0c6")))
	info.add_child(cond_row)

	# Титулы — короткой лентой под состоянием.
	if not dog.titles.is_empty():
		var titles := HFlowContainer.new()
		titles.add_theme_constant_override("h_separation", 8)
		titles.add_theme_constant_override("v_separation", 8)
		for title in dog.titles:
			titles.add_child(UIKit.chip(&"medal",
				ShowService.title_text(StringName(String(title))), Color("#f0dcae")))
		info.add_child(titles)

	info.add_child(UIKit.spacer(4))
	info.add_child(UIKit.label(UIStrings.t("DOG_TRAITS", "Характер"), 26, PometTheme.INK_SOFT))

	var traits := HFlowContainer.new()
	traits.add_theme_constant_override("h_separation", 8)
	traits.add_theme_constant_override("v_separation", 8)
	for scale in DogService.SCALES:
		var value := float(dog.traits.get(scale, 0.5))
		if scale == "anxiety":
			if value < 0.6:
				continue
		elif value < 0.38:
			continue
		traits.add_child(UIKit.chip(_trait_icon(scale), _trait_text(scale), _trait_tint(value)))
	info.add_child(traits)
	return hero


func _stats_panel() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(10)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"scales", UIStrings.t("DOG_STATE", "Состояние"), 34))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)

	grid.add_child(_stat(&"health", UIStrings.t("STAT_HEALTH", "Здоровье"), dog.health))
	grid.add_child(_stat(&"mood", UIStrings.t("STAT_MOOD", "Настроение"), dog.mood))
	grid.add_child(_stat(&"energy", UIStrings.t("STAT_ENERGY", "Энергия"), dog.energy))
	grid.add_child(_stat(&"bond", UIStrings.t("STAT_BOND", "Связь"), dog.bond))
	grid.add_child(_stat(&"mood", UIStrings.t("STAT_STRESS", "Стресс"), dog.stress, true))
	return panel


func _stat(icon_name: StringName, title: String, value: float, inverted: bool = false) -> VBoxContainer:
	var box := UIKit.vbox(4)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := UIKit.hbox(8)
	head.add_child(UIKit.icon_text(icon_name, title, 24))
	head.add_child(UIKit.flexible_spacer())
	var color := PometTheme.stat_color(100.0 - value if inverted else value)
	head.add_child(UIKit.label(_qualitative(value, inverted), 22, color))
	box.add_child(head)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = clampf(value, 0.0, 100.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 18)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#dcc49b")
	bg.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	box.add_child(bar)
	return box


func _genetics_panel() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(10)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"dna", UIStrings.t("DOG_GENETICS", "Генетика"), 34))

	var rows := GridContainer.new()
	rows.columns = 2
	rows.add_theme_constant_override("h_separation", 24)
	rows.add_theme_constant_override("v_separation", 6)
	col.add_child(rows)

	rows.add_child(UIKit.icon_text(&"shield", dog.coat_text(), 26))
	rows.add_child(UIKit.icon_text(&"medal", _hd_text(GeneticsService.hd_grade(dog.genome)), 26))
	rows.add_child(UIKit.icon_text(&"pedigree", UIStrings.tf("DOG_COI", "COI: %s", [_percent(dog.coi)]), 26))
	rows.add_child(UIKit.icon_text(&"stethoscope", _sod1_text(), 26))
	return panel


func _pedigree_panel() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(8)
	panel.add_child(col)

	var head := UIKit.hbox(12)
	head.add_child(UIKit.icon_text(&"pedigree", UIStrings.t("DOG_PEDIGREE", "Родословная"), 32))
	head.add_child(UIKit.flexible_spacer())
	head.add_child(UIKit.label(UIStrings.tf("DOG_GENERATION", "поколение %d", [_generation()]), 24, PometTheme.INK_SOFT))
	col.add_child(head)

	col.add_child(_parent_row(&"female", UIStrings.t("DOG_MOTHER", "Мать"), dog.mother_id, true))
	col.add_child(_parent_row(&"male", UIStrings.t("DOG_FATHER", "Отец"), dog.father_id, false))

	var open_btn := UIKit.button(UIStrings.t("DOG_OPEN_PEDIGREE", "Открыть родословную"), &"pedigree", 26)
	open_btn.custom_minimum_size = Vector2(0, 100)
	open_btn.pressed.connect(func() -> void:
		SceneRouter.goto(&"pedigree", {"dog_id": dog.id}))
	col.add_child(open_btn)
	return panel


func _parent_row(icon_name: StringName, title: String, parent_id: StringName, female: bool) -> HBoxContainer:
	var row := UIKit.hbox(12)
	row.add_child(UIKit.icon_text(icon_name, title, 26, PometTheme.INK_SOFT))
	var parent := GameState.find_dog(parent_id)
	var text := UIStrings.t("DOG_UNKNOWN_F", "неизвестна") if female else UIStrings.t("DOG_UNKNOWN_M", "неизвестен")
	if parent != null:
		text = parent.display_name + " · " + parent.age_text(GameState.day)
	row.add_child(UIKit.label(text, 28))
	row.add_child(UIKit.flexible_spacer())
	return row


func _actions() -> VBoxContainer:
	var box := UIKit.vbox(8)
	var row := UIKit.hbox(12)
	var train := UIKit.button(UIStrings.t("DOG_TRAIN", "Тренировать"), &"cup", 30)
	train.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	train.pressed.connect(func() -> void: SceneRouter.goto(&"training", {"dog_id": dog.id}))
	row.add_child(train)

	var vet := UIKit.button(UIStrings.t("DOG_VET", "Ветеринар"), &"stethoscope", 30)
	vet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vet.pressed.connect(func() -> void: SceneRouter.goto(&"vet", {"dog_id": dog.id}))
	row.add_child(vet)

	var breed := UIKit.button(UIStrings.t("DOG_BREED", "Разведение"), &"bond", 30)
	breed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var can_breed := dog.stage(GameState.day) == DogData.Stage.ADULT
	UIKit.set_enabled_state(breed, can_breed)
	breed.pressed.connect(func() -> void: SceneRouter.goto(&"breeding", {"dam": dog.id}))
	row.add_child(breed)
	box.add_child(row)

	var row2 := UIKit.hbox(12)
	var show := UIKit.button(UIStrings.t("DOG_SHOW", "Выставка"), &"medal", 30)
	show.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	show.pressed.connect(func() -> void: SceneRouter.goto(&"shows", {}))
	row2.add_child(show)

	var sell := UIKit.button(UIStrings.t("DOG_SELL", "Продать"), &"coin", 30)
	sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sellable := dog.stage(GameState.day) == DogData.Stage.PUPPY
	UIKit.set_enabled_state(sell, sellable)
	sell.pressed.connect(func() -> void: SceneRouter.goto(&"families", {}))
	row2.add_child(sell)
	box.add_child(row2)
	return box


func _chip(icon_name: StringName, text: String) -> PanelContainer:
	return UIKit.chip(icon_name, text)


func _generation() -> int:
	var depth := 1
	var current_id := dog.id
	var guard := 0
	while guard < 8:
		var current := GameState.get_dog(current_id)
		if current == null or (current.mother_id == &"" and current.father_id == &""):
			break
		current_id = current.mother_id if current.mother_id != &"" else current.father_id
		depth += 1
		guard += 1
	return depth


func _qualitative(value: float, inverted: bool = false) -> String:
	var v := 100.0 - value if inverted else value
	if v >= 66.0:
		return UIStrings.t("QUAL_GOOD", "хорошо")
	if v >= 33.0:
		return UIStrings.t("QUAL_MID", "средне")
	return UIStrings.t("QUAL_LOW", "слабо")


func _percent(value: float) -> String:
	return "%d%%" % int(round(value * 100.0))


func _sex_icon() -> StringName:
	return &"female" if dog.is_female() else &"male"


func _sex_text() -> String:
	return UIStrings.t("SEX_FEMALE", "Сука") if dog.is_female() else UIStrings.t("SEX_MALE", "Кобель")


func _stage_text() -> String:
	var key := "STAGE_" + String(dog.stage_id(GameState.day)).to_upper()
	var defaults := {"puppy": "Щенок", "teen": "Подросток", "adult": "Взрослая", "senior": "Пожилой"}
	return UIStrings.t(key, defaults.get(String(dog.stage_id(GameState.day)), ""))


func _breed_text() -> String:
	var breed := Database.breed(dog.breed_id)
	return breed.display_name if breed != null else String(dog.breed_id)


func _condition_text() -> String:
	var defaults := {"happy": "в порядке", "calm": "спокоен", "tired": "устал", "anxious": "тревожно", "sick": "болеет"}
	var cond := String(DogService.condition(dog))
	return UIStrings.t("COND_" + cond.to_upper(), defaults.get(cond, ""))


func _condition_tint() -> Color:
	var cond := DogService.condition(dog)
	if cond == &"sick":
		return Color("#ecd0c6")
	if cond == &"happy":
		return Color("#d7e6bd")
	return PometTheme.PAPER_DARK


func _trait_icon(scale: String) -> StringName:
	var map := {"energy": &"energy", "confidence": &"shield", "trainability": &"cup",
		"affection": &"bond", "anxiety": &"mood"}
	return map.get(scale, &"mood")


func _trait_text(scale: String) -> String:
	var names := {
		"energy": ["Энергичный", "Energetic"],
		"confidence": ["Уверенный", "Confident"],
		"trainability": ["Обучаемый", "Trainable"],
		"affection": ["Ласковый", "Affectionate"],
		"anxiety": ["Тревожный", "Anxious"],
	}
	var pair: Array = names.get(scale, [scale, scale])
	return String(pair[0])


func _trait_tint(value: float) -> Color:
	if value >= 0.65:
		return Color("#d7e6bd")
	if value >= 0.45:
		return PometTheme.PAPER_DARK
	return Color("#eee0c4")


func _hd_text(grade: StringName) -> String:
	var map := {"hd_a": "A", "hd_b": "B", "hd_c": "C", "hd_d": "D"}
	return "HD: " + String(map.get(String(grade), "?")) + " · " + UIStrings.t("DOG_HD", "дисплазия")


func _sod1_text() -> String:
	var sod1 := GeneticsService.express(dog.genome, "SOD1")
	if sod1 == "DM":
		return UIStrings.t("DOG_DM_RISK", "DM: риск")
	return UIStrings.t("DOG_DM_CLEAR", "DM: чисто")
