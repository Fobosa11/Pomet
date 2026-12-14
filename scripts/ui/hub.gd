extends ScreenBase
## Хаб: двор, календарь, собаки, очки действий, уход, разделы, кнопка «Дальше».

const TUTORIAL_STEPS := 6

var _body: Control


func _build() -> void:
	_body = Control.new()
	_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_body)
	# Музыка сезона (файла ещё нет — AudioService молча пропустит).
	AudioService.play_music("season_" + String(Calendar.season(GameState.day)))
	_render()


## Перерисовка на месте: покупки и уход меняют состояние, но история навигации цела.
func _render() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()

	add_paper_background()

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 32)
	_body.add_child(margin)

	var col := UIKit.vbox(14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Хаб вырос: очки действий + уход за каждой собакой. Без прокрутки нижние
	# кнопки («Дальше») уезжали бы за край экрана 1080×1920.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(scroll)
	scroll.add_child(col)
	col.add_child(_top_bar())
	col.add_child(_actions_panel())
	col.add_child(_postcard())
	col.add_child(_dogs_panel())
	col.add_child(_contracts_panel())
	col.add_child(_journal_panel())
	col.add_child(_tutorial_panel())
	col.add_child(_actions())
	col.add_child(_next_day_button())


func _top_bar() -> PanelContainer:
	var bar := UIKit.card_panel(6)
	var row := UIKit.hbox(16)
	bar.add_child(row)
	row.add_child(UIKit.icon_text(&"coin", UIKit.format_int(GameState.money), 32))
	# Долг — красная плашка с подсказкой, как из него выйти.
	if GameState.in_debt():
		row.add_child(UIKit.chip(&"info",
			UIStrings.tf("HUB_DEBT", "Долг %s", [UIKit.format_int(abs(GameState.money))]),
			PometTheme.RED))
	row.add_child(UIKit.icon_text(&"reputation", str(GameState.reputation), 32))
	row.add_child(UIKit.icon_text(&"medal", str(_titles_count()), 32, PometTheme.INK_SOFT))
	# Непрочитанные письма: сразу видно, что есть весточка от семьи.
	var unread := LetterService.ready().size()
	if unread > 0:
		row.add_child(_letters_button(unread))
	row.add_child(UIKit.flexible_spacer())
	row.add_child(UIKit.icon_text(Calendar.season_icon(GameState.day), TimeService.date_text(), 28))
	return bar


## Кнопка-счётчик непрочитанных писем: ведёт в события, где список писем.
func _letters_button(unread: int) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 64)
	button.add_child(UIKit.icon_text(&"envelope", str(unread), 32, PometTheme.TERRACOTTA))
	button.pressed.connect(func() -> void:
		AudioService.play_ui()
		SceneRouter.goto(&"events"))
	return button


func _titles_count() -> int:
	var total := 0
	for dog in GameState.alive_dogs():
		total += dog.titles.size()
	return total


## Очки действий: сколько ходов ухода осталось сегодня.
func _actions_panel() -> PanelContainer:
	var panel := UIKit.card_panel(10)
	var col := UIKit.vbox(8)
	panel.add_child(col)
	var row := UIKit.hbox(12)
	row.add_child(UIKit.icon_text(&"energy",
		UIStrings.tf("HUB_ACTIONS", "Действия: %d из %d",
			[GameState.action_points, CareService.action_points_max()]), 30))
	row.add_child(UIKit.flexible_spacer())
	col.add_child(row)

	var dots := UIKit.hbox(6)
	for i in range(CareService.action_points_max()):
		var pip := PanelContainer.new()
		pip.custom_minimum_size = Vector2(28, 28)
		var sb := StyleBoxFlat.new()
		sb.bg_color = PometTheme.GOLD if i < GameState.action_points else Color("#dcc49b")
		sb.set_corner_radius_all(14)
		pip.add_theme_stylebox_override("panel", sb)
		dots.add_child(pip)
	col.add_child(dots)
	return panel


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
	# Берём «открыточный» кроп: он уже обрезан под пропорции панели, поэтому
	# в кадр попадают дом и вольеры, а не случайная полоса неба или травы.
	var tex := UIKit.yard_card(season, _is_evening())
	if tex == null:
		tex = UIKit.art("env/bg_farm.png")

	# Два слоя в одной рамке: двор и передняя полоса травы поверх него.
	# Полоса перекрывает низ фона, поэтому читается как передний план.
	var stack := Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.clip_contents = true
	frame.add_child(stack)

	var picture := TextureRect.new()
	picture.texture = tex
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(picture)

	var front_tex := UIKit.art("env/front_" + season + ".png")
	if front_tex != null:
		var front := TextureRect.new()
		front.texture = front_tex
		front.name = "FrontLayer"
		front.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		front.offset_top = -96
		front.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		front.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(front)
		# Лёгкое покачивание: передний план живёт. При «уменьшить движение» — статика.
		if not SettingsService.reduce_motion():
			var sway := create_tween().set_loops()
			sway.tween_property(front, "offset_top", -106.0, 3.4) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			sway.tween_property(front, "offset_top", -96.0, 3.4) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return frame


func _dogs_panel() -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(8)
	panel.add_child(col)

	var head := UIKit.hbox(12)
	head.add_child(UIKit.icon_text(&"pedigree", UIStrings.t("HUB_KENNEL", "Питомник"), 34))
	head.add_child(UIKit.flexible_spacer())
	var dogs := GameState.alive_dogs()
	head.add_child(UIKit.icon_text(&"puppy", _dogs_count_text(dogs.size()), 28))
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
		list.add_child(_dog_card(dogs[i], i))
	# Свободные вольеры: намёк на рост питомника.
	var free_slots := clampi(GameState.kennel_slots() - dogs.size(), 0, 3)
	for _i in range(free_slots):
		list.add_child(_empty_slot())
	return panel


## Кнопки ухода за собакой: прогулка, игра, уход, отдых.
func _care_row(dog: DogData) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	for action in CareService.ACTIONS:
		var btn := UIKit.button(CareService.action_title(action),
			CareService.action_icon(action), 24)
		btn.custom_minimum_size.y = 92
		UIKit.set_enabled_state(btn, GameState.care_available(dog.id, action))
		btn.pressed.connect(_on_care.bind(dog.id, action))
		flow.add_child(btn)
	return flow


func _on_care(dog_id: StringName, action: StringName) -> void:
	var result := GameState.care_action(dog_id, action)
	if bool(result["ok"]):
		var dog := GameState.get_dog(dog_id)
		var text := UIStrings.tf("HUB_CARE_DONE", "%s: %s", [
			dog.display_name if dog != null else "", CareService.action_title(action).to_lower()])
		toast(text)
		_render()
		# Эффект вешаем после перерисовки, иначе _render() его снесёт.
		VfxBurst.spawn(_body, &"hearts", get_viewport_rect().size * Vector2(0.5, 0.42))
		return
	match StringName(result["error"]):
		&"points":
			toast(UIStrings.t("HUB_NO_POINTS", "Действия на сегодня закончились — жмите «Дальше»"))
		&"tired":
			toast(UIStrings.t("HUB_CARE_TIRED", "Собака вымотана — сначала отдых"))
		&"sick":
			toast(UIStrings.t("HUB_CARE_SICK", "Собаке не до игр: сначала лечение"))
		&"not_needed":
			toast(UIStrings.t("HUB_CARE_RESTED", "Собака и так отдохнула"))
		_:
			toast(UIStrings.t("HUB_CARE_FAIL", "Не получилось"))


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
	row.add_child(UIKit.icon_text(&"home", UIStrings.t("HUB_FREE_SLOT", "Свободный вольер"), 28, PometTheme.INK_SOFT))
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
	head.add_child(UIKit.label(_weather_text(), 28, PometTheme.INK_SOFT))
	col.add_child(head)

	var note := UIKit.label(_journal_text(), 28, PometTheme.INK, true)
	note.size_flags_vertical = Control.SIZE_EXPAND_FILL
	note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	col.add_child(note)

	# Сводка прошедшего дня: болезни, голод, выставки, продажи.
	for line in _report_lines():
		var row := UIKit.hbox(8)
		row.add_child(UIKit.label(line, 28, PometTheme.INK_SOFT, true))
		col.add_child(row)

	var footer := UIKit.hbox(20)
	footer.add_child(UIKit.icon_text(&"food", _food_text(), 28, PometTheme.INK_SOFT))
	footer.add_child(UIKit.icon_text(&"hourglass", _reputation_note(), 28, PometTheme.INK_SOFT))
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


## Платные курсы: доход без разведения. Требуют своего обученного наставника.
func _contracts_panel() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(8)
	panel.add_child(col)

	var head := UIKit.hbox(10)
	head.add_child(UIKit.icon_text(&"leash", UIStrings.t("HUB_CONTRACTS", "Платные курсы"), 32))
	head.add_child(UIKit.flexible_spacer())
	head.add_child(UIKit.label(UIStrings.tf("HUB_CONTRACT_INSTRUCTOR",
		"наставник: %d", [ContractService.instructor_skill()]), 28, PometTheme.INK_SOFT))
	col.add_child(head)

	if not ContractService.can_teach():
		col.add_child(UIKit.label(UIStrings.tf("HUB_CONTRACT_NEED_SKILL",
			"Нужен навык %d у любой своей собаки — курсы откроются после тренировок.",
			[ContractService.min_skill()]), 28, PometTheme.INK_SOFT, true))
		return panel

	if GameState.contracts.is_empty():
		col.add_child(UIKit.label(UIStrings.tf("HUB_CONTRACT_EMPTY",
			"Заявок пока нет. Они приходят раз в %d дн.", [ContractService.offer_every()]),
			28, PometTheme.INK_SOFT, true))
		return panel

	for i in range(GameState.contracts.size()):
		col.add_child(_contract_row(i))

	var note := UIKit.label(UIStrings.t("HUB_CONTRACT_NOTE",
		"Занятие тратит одно действие дня и даёт прогресс."),
		28, PometTheme.INK_SOFT, true)
	col.add_child(note)
	return panel


func _contract_row(index: int) -> HBoxContainer:
	var contract: Dictionary = GameState.contracts[index]
	var row := UIKit.hbox(10)
	var info := UIKit.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UIKit.label(
		UIStrings.tf("HUB_CONTRACT_DOG", "Курс: %s", [String(contract.get("dog_name", ""))]), 28))
	info.add_child(UIKit.label(UIStrings.tf("HUB_CONTRACT_PAY",
		"оплата %s", [UIKit.format_int(int(contract.get("reward", 0)))]), 28, PometTheme.INK_SOFT))

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = float(contract.get("progress", 0.0))
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 16)
	var fill := StyleBoxFlat.new()
	fill.bg_color = PometTheme.GREEN
	fill.set_corner_radius_all(8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#dcc49b")
	bg.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	info.add_child(bar)

	var btn := UIKit.button(UIStrings.t("HUB_CONTRACT_GO", "Занятие"), &"cup", 22)
	btn.custom_minimum_size = Vector2(200, 92)
	UIKit.set_enabled_state(btn, GameState.action_points > 0)
	btn.pressed.connect(_on_contract.bind(index))
	row.add_child(btn)
	return row


func _on_contract(index: int) -> void:
	var result := GameState.contract_step(index)
	if bool(result["ok"]):
		if bool(result.get("finished", false)):
			toast(UIStrings.tf("HUB_CONTRACT_DONE", "Курс завершён: +%s",
				[UIKit.format_int(int(result["income"]))]))
		else:
			toast(UIStrings.tf("HUB_CONTRACT_PROGRESS", "%s: %d%%",
				[String(result.get("dog_name", "")), int(round(float(result["progress"])))]))
		_render()
		return
	match StringName(result["error"]):
		&"points": toast(UIStrings.t("HUB_NO_POINTS", "Действия на сегодня закончились — жмите «Дальше»"))
		&"skill": toast(UIStrings.t("HUB_CONTRACT_NO_SKILL", "Недостаточно навыка"))
		_: toast(UIStrings.t("HUB_CARE_FAIL", "Не получилось"))


## Строки сводки прошедшего дня — только то, что игрок должен заметить.
func _report_lines() -> Array[String]:
	var out: Array[String] = []
	for entry in GameState.day_report:
		var record: Dictionary = entry
		var dog := GameState.get_dog(StringName(String(record.get("dog_id", ""))))
		var dog_name := dog.display_name if dog != null else ""
		match String(record.get("kind", "")):
			"illness":
				out.append("⚠ " + UIStrings.tf("REPORT_ILLNESS", "%s заболел(а): %s",
					[dog_name, String(record.get("text", ""))]))
			"recovery":
				out.append("✓ " + UIStrings.tf("REPORT_RECOVERY", "%s идёт на поправку", [dog_name]))
			"death":
				out.append("• " + UIStrings.tf("REPORT_DEATH", "%s больше нет с нами", [dog_name]))
			"hunger":
				out.append("⚠ " + UIStrings.t("REPORT_HUNGER", "Корма не хватило — собаки голодали"))
			"show":
				out.append("★ " + UIStrings.tf("REPORT_SHOW", "Выступление: %s",
					[String(record.get("text", ""))]))
			"sale":
				out.append("★ " + UIStrings.tf("REPORT_SALE", "Щенок продан за %s",
					[UIKit.format_int(int(String(record.get("text", "0")).to_int()))]))
			"contract":
				var parts := String(record.get("text", "")).split("|")
				out.append("★ " + UIStrings.tf("REPORT_CONTRACT", "Курс для %s оплачен: %s",
					[parts[0], UIKit.format_int(int(parts[1].to_int()) if parts.size() > 1 else 0)]))
			"contract_offer":
				out.append("• " + UIStrings.tf("REPORT_CONTRACT_OFFER",
					"Новая заявка на дрессировку: %s", [String(record.get("text", ""))]))
			"letter":
				out.append("✉ " + UIStrings.tf("REPORT_LETTER", "Прочитано письмо от %s",
					[String(record.get("text", ""))]))
	if out.is_empty():
		return out
	return out


func _is_evening() -> bool:
	## Вечер — когда день в основном потрачен. Смена дня сбрасывает счётчик,
	## поэтому двор утром снова дневной.
	var max_points: int = CareService.action_points_max()
	if max_points <= 0:
		return false
	return float(GameState.actions_used) >= float(max_points) * 0.6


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
	return UIStrings.tf("HUB_FOOD", "Корм: %d дн.", [GameState.food_days])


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

	var sprite := UIKit.dog_face(dog)
	if sprite == null:
		sprite = UIKit.dog_portrait(dog)
	if sprite != null:
		var picture := UIKit.texture_rect(sprite, Vector2(104, 104))
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(picture)

	var info := UIKit.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)

	info.add_child(UIKit.heading(dog.display_name, 36, PometTheme.INK))

	var meta := UIKit.hbox(14)
	meta.add_child(UIKit.icon_text(_sex_icon(dog), _sex_text(dog), 28, PometTheme.INK_SOFT))
	meta.add_child(UIKit.icon_text(dog.stage_id(GameState.day), _stage_text(dog), 28, PometTheme.INK_SOFT))
	info.add_child(meta)

	var right := UIKit.hbox(10)
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not GameState.pregnancy_of(dog.id).is_empty():
		right.add_child(UIKit.chip(&"hourglass", UIStrings.t("STATUS_PREGNANT", "ждёт щенков"), Color("#f0dcae")))
	right.add_child(UIKit.chip(_condition_icon(dog), _condition_text(dog), _condition_tint(dog)))
	row.add_child(right)
	return btn


## Строка собаки + уход под ней. Кнопки ухода живут вне кнопки-строки:
## вложенные Button съедали бы нажатия друг у друга.
func _dog_card(dog: DogData, index: int) -> VBoxContainer:
	var box := UIKit.vbox(6)
	box.add_child(_dog_row(dog, index))
	if dog.is_sick():
		box.add_child(UIKit.icon_text(&"stethoscope",
			HealthService.sickness_text(dog), 28, PometTheme.RED))
	box.add_child(_care_row(dog))
	return box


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
	# Шесть шагов туториала (ТЗ §3): после последнего плашка скрывается.
	if GameState.tutorial_step >= TUTORIAL_STEPS:
		panel.visible = false
		return panel
	var tip := UIStrings.t("TUTORIAL_FEED", "Кормите собаку и следите за запасом")
	match GameState.tutorial_step:
		1: tip = UIStrings.t("TUTORIAL_CARE", "Гуляйте и играйте: действия дня тратятся по одному")
		2: tip = UIStrings.t("TUTORIAL_TRAIN", "Тренируйте команды поощрением")
		3: tip = UIStrings.t("TUTORIAL_BREED", "Подберите пару в разделе «Разведение» и следите за COI")
		4: tip = UIStrings.t("TUTORIAL_FAMILY", "Подбирайте щенков подходящим семьям")
		5: tip = UIStrings.t("TUTORIAL_SHOW", "Выставки дают титулы, деньги и репутацию")
	row.add_child(UIKit.label(tip, 28, PometTheme.INK_SOFT))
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
		[UIStrings.t("HUB_SHOWS", "Выставки"), &"medal", &"shows"],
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
	AudioService.play_sfx("day")
	TimeService.advance_day(1)
	GameState.advance_tutorial(2)
	_refresh_after_day()


## День прокручен — перерисовываем хаб, а не переходим на него заново:
## goto(hub, push=false) сбрасывал бы текущую позицию, refresh() сохраняет стек.
func _refresh_after_day() -> void:
	_render()
