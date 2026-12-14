extends ScreenBase
## Разведение: выбор пары, прогноз помёта, вязка, ожидание и последние помёты.

var _dam_id: StringName = &""
var _sire_id: StringName = &""
var _body: Control
var _money_label: Label


func setup(p: Dictionary) -> void:
	payload = p
	_dam_id = StringName(p.get("dam", ""))
	_sire_id = StringName(p.get("sire", ""))


func _build() -> void:
	add_paper_background()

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
	_body = Control.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_body)
	_rebuild()


func _header() -> HBoxContainer:
	var bar := UIKit.hbox(14)
	var back := UIKit.icon_button(&"back", UIStrings.t("COMMON_BACK", "Назад"), 88)
	back.pressed.connect(func() -> void: SceneRouter.back())
	bar.add_child(back)
	var title := UIKit.heading(UIStrings.t("BREED_TITLE", "Разведение"), 46)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(title)
	var money_row := UIKit.icon_text(&"coin", UIKit.format_int(GameState.money), 28)
	_money_label = money_row.get_child(1) as Label
	if _money_label != null:
		_money_label.name = "MoneyValue"
	bar.add_child(money_row)
	return bar


func _rebuild() -> void:
	if _money_label != null:
		_money_label.text = UIKit.format_int(GameState.money)
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()

	var dams := _eligible_dams()
	var sires := _eligible_sires()
	if not _contains(dams, _dam_id):
		_dam_id = dams[0].id if not dams.is_empty() else &""
	if _sire_id == &"":
		var pregnancy := GameState.pregnancy_of(_dam_id)
		if not pregnancy.is_empty():
			_sire_id = StringName(String(pregnancy.get("father_id", "")))
	if not _contains(sires, _sire_id):
		_sire_id = _best_sire(sires)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body.add_child(scroll)

	var col := UIKit.vbox(14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)

	for pregnancy in GameState.active_pregnancies():
		col.add_child(_pregnancy_card(pregnancy))
	col.add_child(_pair_panel())
	col.add_child(_forecast_panel())
	col.add_child(_breed_button())
	col.add_child(_litters_panel())


func _contains(dogs: Array[DogData], id: StringName) -> bool:
	for dog in dogs:
		if dog.id == id:
			return true
	return false


## По умолчанию предлагаем наименее родственного кобеля (беременность не учитываем —
## иначе при уже наступившей беременности все пары «недоступны» и выбирается первый).
func _best_sire(sires: Array[DogData]) -> StringName:
	var dam := GameState.get_dog(_dam_id)
	if dam == null or sires.is_empty():
		return sires[0].id if not sires.is_empty() else &""
	var best := &""
	var best_coi := 2.0
	for sire in sires:
		if sire.id == dam.id:
			continue
		var coi := BreedingService.forecast_coi(dam, sire, GameState.dog_index(), GameState.day)
		if coi < best_coi:
			best_coi = coi
			best = sire.id
	if best == &"":
		return sires[0].id
	return best


func _eligible_dams() -> Array[DogData]:
	var out: Array[DogData] = []
	for dog in GameState.alive_dogs():
		if dog.is_female() and dog.stage(GameState.day) == DogData.Stage.ADULT:
			out.append(dog)
	return out


func _eligible_sires() -> Array[DogData]:
	var out: Array[DogData] = []
	for dog in GameState.alive_dogs():
		if not dog.is_female() and dog.stage(GameState.day) == DogData.Stage.ADULT:
			out.append(dog)
	for dog in GameState.external_dogs.values():
		var external: DogData = dog
		if external.is_alive() and not external.is_female() \
				and external.stage(GameState.day) == DogData.Stage.ADULT:
			out.append(external)
	return out


# ---------------------------------------------------------------- пара
func _pair_panel() -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(10)
	panel.add_child(col)

	col.add_child(_dam_section())
	col.add_child(_divider())
	col.add_child(_sire_section())
	return panel


func _dam_section() -> VBoxContainer:
	var box := UIKit.vbox(8)
	box.add_child(UIKit.icon_text(&"female", UIStrings.t("BREED_DAM", "Мать"), 30))
	var dams := _eligible_dams()
	if dams.is_empty():
		box.add_child(UIKit.label(UIStrings.t("BREED_NO_DAM", "Нет подходящей взрослой суки"),
			28, PometTheme.INK_SOFT, true))
		return box
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	for dog in dams:
		var picked := dog
		flow.add_child(_choice_button(dog, dog.id == _dam_id, func() -> void:
			_dam_id = picked.id
			_rebuild()))
	box.add_child(flow)
	return box


func _sire_section() -> VBoxContainer:
	var box := UIKit.vbox(8)
	box.add_child(UIKit.icon_text(&"male", UIStrings.t("BREED_SIRE", "Отец"), 30))
	var sires := _eligible_sires()
	if sires.is_empty():
		box.add_child(UIKit.label(UIStrings.t("BREED_NO_SIRE", "Нет подходящего взрослого кобеля"),
			28, PometTheme.INK_SOFT, true))
		return box
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	for dog in sires:
		var picked := dog
		flow.add_child(_choice_button(dog, dog.id == _sire_id, func() -> void:
			_sire_id = picked.id
			_rebuild()))
	box.add_child(flow)
	return box


func _choice_button(dog: DogData, selected: bool, on_press: Callable) -> Button:
	var label := "%s · %s" % [dog.display_name, dog.age_text(GameState.day)]
	if dog.has_flag(&"external"):
		label += " · " + UIStrings.t("BREED_EXT_STUD", "внешний производитель")
	# Текстовая кнопка (не составная): минимальная ширина учитывает текст,
	# иначе длинные подписи наезжают на соседнюю кнопку в HFlowContainer.
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(0, 92)
	btn.add_theme_font_size_override("font_size", 28)
	btn.pressed.connect(func() -> void: AudioService.play_ui())
	if selected:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#f0dcae")
		sb.set_border_width_all(4)
		sb.border_color = PometTheme.TERRACOTTA
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		btn.add_theme_stylebox_override("normal", sb)
	btn.pressed.connect(on_press)
	return btn


func _divider() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(PometTheme.INK_SOFT, 0.25)
	line.custom_minimum_size = Vector2(0, 2)
	return line


# ---------------------------------------------------------------- прогноз
func _forecast_panel() -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(10)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"pedigree", UIStrings.t("BREED_FORECAST", "Прогноз помёта"), 32))

	var dam := GameState.get_dog(_dam_id)
	var sire := GameState.find_dog(_sire_id)
	if dam == null or sire == null:
		col.add_child(UIKit.label(UIStrings.t("BREED_UNAVAILABLE", "Эта пара недоступна"),
			28, PometTheme.INK_SOFT, true))
		return panel

	var check := _check()
	var risk := StringName(String(check["risk"]))
	var coi_percent := int(round(float(check["coi"]) * 100.0))

	var coi_row := UIKit.hbox(10)
	coi_row.add_child(UIKit.icon_text(&"dna", UIStrings.t("BREED_COI", "COI щенков"), 28))
	coi_row.add_child(UIKit.flexible_spacer())
	coi_row.add_child(UIKit.heading("%d%%" % coi_percent, 32, _risk_color(risk)))
	col.add_child(coi_row)
	col.add_child(UIKit.label(_risk_text(risk), 28, _risk_color(risk), true))

	col.add_child(UIKit.icon_text(&"puppy",
		UIStrings.tf("BREED_LITTER_RANGE", "%d–%d щенков",
			[int(check["litter_min"]), int(check["litter_max"])]), 28))
	col.add_child(UIKit.icon_text(&"coin",
		UIStrings.tf("BREED_COST", "Стоимость вязки: %s",
			[UIKit.format_int(int(check["cost"]))]), 28))
	if bool(check["ok"]) and not GameState.can_afford(int(check["cost"])):
		col.add_child(UIKit.label(UIStrings.t("BREED_NO_MONEY", "Не хватает кредитов"),
			28, PometTheme.RED, true))

	var reasons: Array = check["reasons"]
	if not reasons.is_empty():
		var texts: Array[String] = []
		for code in reasons:
			texts.append(_reason_text(StringName(String(code))))
		col.add_child(UIKit.label(", ".join(texts), 24, PometTheme.RED, true))
	return panel


func _check() -> Dictionary:
	return BreedingService.check_pair(GameState.get_dog(_dam_id), GameState.find_dog(_sire_id),
		GameState.dog_index(), GameState.day, GameState.pregnancies)


func _risk_color(risk: StringName) -> Color:
	match risk:
		&"blocked": return PometTheme.RED
		&"severe": return Color("#b5622f")
		&"warn": return PometTheme.GOLD
		_: return PometTheme.GREEN


func _risk_text(risk: StringName) -> String:
	match risk:
		&"blocked": return UIStrings.t("BREED_RISK_BLOCKED", "вязка заблокирована: слишком близкое родство")
		&"severe": return UIStrings.t("BREED_RISK_SEVERE", "сильное предупреждение: риск осложнений")
		&"warn": return UIStrings.t("BREED_RISK_WARN", "предупреждение: помёт мельче")
		_: return UIStrings.t("BREED_RISK_OK", "родство в норме")


func _reason_text(code: StringName) -> String:
	match code:
		&"dam_not_adult", &"sire_not_adult": return UIStrings.t("BREED_REASON_AGE", "нужен взрослый возраст")
		&"dam_health", &"sire_health": return UIStrings.t("BREED_REASON_HEALTH", "слабое здоровье")
		&"dam_pregnant": return UIStrings.t("BREED_REASON_PREGNANT", "сука уже ждёт щенков")
		&"dam_not_female", &"sire_not_male": return UIStrings.t("BREED_REASON_SEX", "неподходящий пол")
		&"same_dog": return UIStrings.t("BREED_REASON_SAME", "это одна и та же собака")
		&"coi_block": return UIStrings.t("BREED_RISK_BLOCKED", "вязка заблокирована: слишком близкое родство")
		_: return UIStrings.t("BREED_UNAVAILABLE", "Эта пара недоступна")


func _breed_button() -> Button:
	var check := _check()
	var can := bool(check["ok"]) and GameState.can_afford(int(check["cost"]))
	var btn := UIKit.button(UIStrings.t("BREED_START", "Вязать"), &"bond", 34)
	btn.custom_minimum_size = Vector2(0, 118)
	UIKit.set_enabled_state(btn, can)
	btn.pressed.connect(_on_breed)
	return btn


func _on_breed() -> void:
	var result := GameState.start_pregnancy(_dam_id, _sire_id)
	if bool(result.get("ok", false)):
		toast(UIStrings.t("BREED_DONE", "Вязка состоялась"))
		_rebuild()
		return
	if StringName(String(result.get("error", ""))) == &"money":
		toast(UIStrings.t("BREED_NO_MONEY", "Не хватает кредитов"))
		return
	var check: Dictionary = result.get("check", {})
	var reasons: Array = check.get("reasons", [])
	if reasons.is_empty():
		toast(UIStrings.t("BREED_UNAVAILABLE", "Эта пара недоступна"))
	else:
		toast(_reason_text(StringName(String(reasons[0]))))


# ---------------------------------------------------------------- ожидание
func _pregnancy_card(pregnancy: Dictionary) -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(8)
	panel.add_child(col)

	var mother := GameState.find_dog(StringName(String(pregnancy.get("mother_id", ""))))
	var father := GameState.find_dog(StringName(String(pregnancy.get("father_id", ""))))
	col.add_child(UIKit.icon_text(&"hourglass", UIStrings.t("PREG_TITLE", "Ожидание"), 32))
	col.add_child(UIKit.label(UIStrings.tf("PREG_LINE", "%s ждёт щенков от %s", [
		mother.display_name if mother != null else "?",
		father.display_name if father != null else "?"]), 28, PometTheme.INK, true))

	var due := int(pregnancy.get("due_day", GameState.day))
	var left := maxi(0, due - GameState.day)
	col.add_child(UIKit.label(UIStrings.tf("PREG_DUE", "Роды через %d дн.", [left]), 28,
		PometTheme.TERRACOTTA if left <= 7 else PometTheme.INK_SOFT))

	var elapsed := maxi(0, GameState.day - int(pregnancy.get("conceived_day", GameState.day)))
	var total := maxi(1, due - int(pregnancy.get("conceived_day", GameState.day)))
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = float(total)
	bar.value = float(elapsed)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 18)
	var fill := StyleBoxFlat.new()
	fill.bg_color = PometTheme.GREEN
	fill.set_corner_radius_all(8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#dcc49b")
	bg.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	col.add_child(bar)
	return panel


# ---------------------------------------------------------------- помёты
func _litters_panel() -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(8)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"puppy", UIStrings.t("BREED_LITTERS", "Помёты"), 30))

	if GameState.litters.is_empty():
		col.add_child(UIKit.label(UIStrings.t("BREED_NO_LITTERS", "Помётов пока не было"),
			28, PometTheme.INK_SOFT, true))
		return panel

	var from := maxi(0, GameState.litters.size() - 4)
	for i in range(GameState.litters.size() - 1, from - 1, -1):
		var litter: Dictionary = GameState.litters[i]
		var mother := GameState.find_dog(StringName(String(litter.get("mother_id", ""))))
		var born := int(litter.get("born", 0))
		var text := "%s · %s · %d" % [
			UIStrings.tf("LITTER_SUBTITLE_SHORT", "День %d", [int(litter.get("born_day", 0))]),
			mother.display_name if mother != null else "?",
			born]
		var btn := UIKit.button(text, &"puppy", 24)
		btn.custom_minimum_size = Vector2(0, 92)
		var litter_id := String(litter.get("id", ""))
		btn.pressed.connect(func() -> void:
			SceneRouter.goto(&"litter", {"litter_id": litter_id}))
		col.add_child(btn)
	return panel


func _sex_icon(dog: DogData) -> StringName:
	return &"female" if dog.is_female() else &"male"
