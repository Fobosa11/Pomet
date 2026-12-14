extends ScreenBase
## Ветеринар: список собак, болезни, лечение по цене болезни, вакцинация.
## Экран перерисовывается на месте, чтобы не терять историю навигации.

var _body: Control


func _build() -> void:
	_body = Control.new()
	_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_body)
	_render()


func _render() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	add_paper_background()
	add_top_bar(UIStrings.t("HUB_VET", "Ветеринар"), true, "room_office")

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 170
	scroll.offset_bottom = -32
	scroll.offset_left = 32
	scroll.offset_right = -32
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var col := UIKit.vbox(12)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	col.add_child(UIKit.prop_strip(["first_aid", "scales"], 76))

	var dogs := GameState.alive_dogs()
	if dogs.is_empty():
		col.add_child(UIKit.label(UIStrings.t("SHOWS_NO_DOGS", "В питомнике нет собак"),
			30, PometTheme.INK_SOFT, true))
		return
	for dog in dogs:
		col.add_child(_dog_card(dog))


func _dog_card(dog: DogData) -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(10)
	panel.add_child(col)

	var head := UIKit.hbox(10)
	head.add_child(UIKit.heading(dog.display_name, 34))
	head.add_child(UIKit.flexible_spacer())
	head.add_child(UIKit.chip(DogService.condition_icon(dog), _condition_text(dog),
		_condition_tint(dog)))
	col.add_child(head)

	var bar := UIKit.stat_row(&"health", UIStrings.t("STAT_HEALTH", "Здоровье"), dog.health,
		PometTheme.stat_color(dog.health), 22)
	col.add_child(bar)

	if dog.is_sick():
		var def := dog.illness_def()
		var sick_row := UIKit.hbox(10)
		sick_row.add_child(UIKit.icon_text(HealthService.icon_of(dog.illness_id()),
			HealthService.sickness_text(dog), 28, PometTheme.RED))
		col.add_child(sick_row)
		if not bool(def.get("chronic", false)):
			col.add_child(UIKit.label(
				UIStrings.t("VET_CAN_CURE", "Курс лечения снимает болезнь полностью."),
				22, PometTheme.INK_SOFT))
	else:
		col.add_child(UIKit.icon_text(&"shield",
			UIStrings.t("VET_HEALTHY", "Собака здорова"), 26, PometTheme.GREEN))

	var buttons := UIKit.hbox(8)
	var treat_cost := HealthService.treat_cost(dog.illness_id()) if dog.is_sick() \
		else int(Database.balance_value("costs.vet_visit", 600))
	var treat := UIKit.button(
		"%s · %s" % [UIStrings.t("VET_TREAT", "Лечение"), UIKit.format_int(treat_cost)],
		&"stethoscope", 24)
	treat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	treat.custom_minimum_size.y = 100
	UIKit.set_enabled_state(treat, GameState.can_afford(treat_cost))
	treat.pressed.connect(_on_treat.bind(dog.id))
	buttons.add_child(treat)

	var vaccine_cost := int(Database.balance_value("costs.vaccination", 900))
	var vaccinated := dog.has_flag(&"vaccinated")
	var vaccine := UIKit.button(
		UIStrings.t("VET_VACCINATED", "Привита") if vaccinated
		else "%s · %s" % [UIStrings.t("VET_VACCINE", "Вакцинация"),
			UIKit.format_int(vaccine_cost)],
		&"shield", 24)
	vaccine.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vaccine.custom_minimum_size.y = 100
	UIKit.set_enabled_state(vaccine, not vaccinated and GameState.can_afford(vaccine_cost))
	vaccine.pressed.connect(_on_vaccinate.bind(dog.id))
	buttons.add_child(vaccine)
	col.add_child(buttons)
	return panel


func _on_treat(dog_id: StringName) -> void:
	var result := GameState.vet_visit(dog_id)
	if bool(result["ok"]):
		AudioService.play_sfx("heal")
		toast(UIStrings.t("VET_DONE", "Осмотр и лечение завершены"))
		_render()
		return
	AudioService.play_sfx("deny")
	toast(UIStrings.t("BREED_NO_MONEY", "Не хватает кредитов"))


func _on_vaccinate(dog_id: StringName) -> void:
	var result := GameState.vaccinate(dog_id)
	if bool(result["ok"]):
		AudioService.play_sfx("heal")
		toast(UIStrings.t("VET_VACCINE_DONE", "Вакцинация сделана"))
		_render()
		return
	AudioService.play_sfx("deny")
	toast(UIStrings.t("BREED_NO_MONEY", "Не хватает кредитов"))


func _condition_text(dog: DogData) -> String:
	var defaults := {"happy": "в порядке", "calm": "спокоен", "tired": "устал",
		"anxious": "тревожно", "sick": "болеет"}
	var cond := String(DogService.condition(dog))
	return UIStrings.t("COND_" + cond.to_upper(), defaults.get(cond, ""))


func _condition_tint(dog: DogData) -> Color:
	match DogService.condition(dog):
		&"sick": return Color("#ecd0c6")
		&"anxious": return Color("#eee0c4")
		&"happy": return Color("#d7e6bd")
		_: return PometTheme.PAPER_DARK
