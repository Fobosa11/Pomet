extends ScreenBase
## Помёт: родители, исход родов и щенки. Клик по щенку открывает карточку.

var _litter: Dictionary = {}
var _litter_id: String = ""


func setup(p: Dictionary) -> void:
	payload = p
	_litter_id = String(p.get("litter_id", ""))


func _build() -> void:
	add_paper_background()
	_litter = GameState.get_litter(_litter_id)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)

	var col := UIKit.vbox(12)
	margin.add_child(col)
	col.add_child(_header())

	if _litter.is_empty():
		var empty := UIKit.label(UIStrings.t("LITTER_EMPTY", "Помёт не найден"), 30,
			PometTheme.INK_SOFT, true)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(empty)
		return

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var body := UIKit.vbox(14)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)

	body.add_child(_parents_card())
	body.add_child(_outcome_card())
	body.add_child(_puppies_panel())


func _header() -> HBoxContainer:
	var bar := UIKit.hbox(14)
	var back := UIKit.icon_button(&"back", UIStrings.t("COMMON_BACK", "Назад"), 88)
	back.pressed.connect(func() -> void: SceneRouter.back())
	bar.add_child(back)

	var titles := UIKit.vbox(0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	titles.add_child(UIKit.heading(UIStrings.t("LITTER_TITLE", "Помёт"), 46))
	if not _litter.is_empty():
		titles.add_child(UIKit.label(UIStrings.tf("LITTER_SUBTITLE_SHORT", "День %d",
			[int(_litter.get("born_day", 0))]), 28, PometTheme.INK_SOFT))
	bar.add_child(titles)

	if not _litter.is_empty():
		bar.add_child(UIKit.chip(&"puppy", "%d" % int(_litter.get("born", 0))))
	return bar


func _parents_card() -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(8)
	panel.add_child(col)

	var mother := GameState.find_dog(StringName(String(_litter.get("mother_id", ""))))
	var father := GameState.find_dog(StringName(String(_litter.get("father_id", ""))))
	var names := "%s × %s" % [
		mother.display_name if mother != null else "?",
		father.display_name if father != null else "?"]
	col.add_child(UIKit.icon_text(&"pedigree", names, 30))

	var coi := int(round(float(_litter.get("coi", 0.0)) * 100.0))
	var meta := UIKit.hbox(12)
	meta.add_child(UIKit.icon_text(&"dna",
		UIStrings.tf("LITTER_COI", "COI помёта: %d%%", [coi]), 28,
		PometTheme.GREEN if coi < 10 else PometTheme.TERRACOTTA))
	meta.add_child(UIKit.flexible_spacer())
	if mother != null:
		meta.add_child(UIKit.icon_text(&"female", mother.age_text(GameState.day), 28, PometTheme.INK_SOFT))
	if father != null:
		meta.add_child(UIKit.icon_text(&"male", father.age_text(GameState.day), 28, PometTheme.INK_SOFT))
	col.add_child(meta)
	return panel


func _outcome_card() -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(8)
	panel.add_child(col)

	var outcome := String(_litter.get("outcome", "all"))
	var outcome_text := UIStrings.t("LITTER_ALL", "все щенки здоровы")
	var outcome_color := PometTheme.GREEN
	if outcome == "weak":
		outcome_text = UIStrings.t("LITTER_WEAK", "один щенок слабый")
		outcome_color = PometTheme.GOLD
	elif outcome == "lost":
		outcome_text = UIStrings.t("LITTER_LOST", "потерян один щенок")
		outcome_color = PometTheme.TERRACOTTA

	var head := UIKit.hbox(10)
	head.add_child(UIKit.icon_text(&"health", outcome_text, 28, outcome_color))
	head.add_child(UIKit.flexible_spacer())
	head.add_child(UIKit.label(UIStrings.tf("LITTER_BORN_COUNT", "Родилось: %d",
		[int(_litter.get("born", 0))]), 28, PometTheme.INK))
	col.add_child(head)
	col.add_child(UIKit.label(UIStrings.tf("LITTER_PLANNED", "Планировалось: %d",
		[int(_litter.get("planned", 0))]), 28, PometTheme.INK_SOFT))
	return panel


func _puppies_panel() -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(8)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"puppy", UIStrings.t("LITTER_PUPPIES", "Щенки"), 32))

	var puppies := GameState.puppies_of(_litter)
	if puppies.is_empty():
		col.add_child(UIKit.label(UIStrings.t("LITTER_EMPTY", "Помёт не найден"), 28,
			PometTheme.INK_SOFT, true))
		return panel
	for puppy in puppies:
		col.add_child(_puppy_row(puppy))
	return panel


func _puppy_row(dog: DogData) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 176)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.99, 0.95, 0.86, 0.9)
	normal.set_corner_radius_all(14)
	normal.set_border_width_all(2)
	normal.border_color = Color("#d3b98d")
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", normal)
	btn.add_theme_stylebox_override("pressed", normal)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.pressed.connect(func() -> void:
		AudioService.play_ui()
		SceneRouter.goto(&"dog_card", {"dog_id": dog.id}))

	var row := UIKit.hbox(14)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -16
	row.offset_top = 6
	row.offset_bottom = -6
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(row)

	var portrait := UIKit.art("ui/portrait_round_%d.png" % _portrait_index(dog.coat_id()))
	if portrait != null:
		var picture := UIKit.texture_rect(portrait, Vector2(104, 104))
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(picture)

	var info := UIKit.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	info.add_child(UIKit.heading(dog.display_name, 32))
	var meta := UIKit.hbox(12)
	var sex_icon: StringName = &"female" if dog.is_female() else &"male"
	var sex_text := UIStrings.t("SEX_FEMALE", "Сука") if dog.is_female() else UIStrings.t("SEX_MALE", "Кобель")
	meta.add_child(UIKit.icon_text(sex_icon, sex_text, 28, PometTheme.INK_SOFT))
	meta.add_child(UIKit.icon_text(&"pedigree", dog.coat_text(), 28, PometTheme.INK_SOFT))
	info.add_child(meta)

	var traits := _trait_chips(dog)
	if traits.get_child_count() > 0:
		info.add_child(traits)

	var chips := UIKit.vbox(4)
	chips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chips.add_child(UIKit.chip(&"medal", "HD " + String(GeneticsService.hd_grade(dog.genome)).replace("hd_", "").to_upper()))
	if dog.has_flag(&"weak"):
		chips.add_child(UIKit.chip(&"health", UIStrings.t("WEAK_CHIP", "слабый"), Color("#ecd0c6")))
	row.add_child(chips)
	return btn


func _portrait_index(coat: StringName) -> int:
	var value := String(coat)
	if value.begins_with("black_tan"):
		return 2
	if value.begins_with("black"):
		return 3
	return 1


## Три самые выраженные черты характера — по убыванию отклонения от середины.
func _trait_chips(dog: DogData) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 4)
	var scales := DogService.SCALES.duplicate()
	scales.sort_custom(func(a: String, b: String) -> bool:
		return absf(float(dog.traits.get(a, 0.5)) - 0.5) > absf(float(dog.traits.get(b, 0.5)) - 0.5))
	for i in range(mini(3, scales.size())):
		var scale: String = scales[i]
		var value := float(dog.traits.get(scale, 0.5))
		var tint := Color("#d7e6bd") if absf(value - 0.5) >= 0.15 else PometTheme.PAPER_DARK
		if scale == "anxiety":
			tint = Color("#ecd0c6")
		flow.add_child(UIKit.chip(_trait_icon(scale), _trait_title(scale), tint))
	return flow


func _trait_icon(scale: String) -> StringName:
	var map := {"energy": &"energy", "confidence": &"shield", "trainability": &"cup",
		"affection": &"bond", "anxiety": &"mood"}
	return map.get(scale, &"mood")


func _trait_title(scale: String) -> String:
	var map := {
		"energy": UIStrings.t("TRAIT_ENERGY", "Энергия"),
		"confidence": UIStrings.t("TRAIT_CONFIDENCE", "Уверенность"),
		"trainability": UIStrings.t("TRAIT_TRAINABILITY", "Обучаемость"),
		"affection": UIStrings.t("TRAIT_AFFECTION", "Привязанность"),
		"anxiety": UIStrings.t("TRAIT_ANXIETY", "Тревожность"),
	}
	return String(map.get(scale, scale))
