extends ScreenBase

var dog: DogData


func setup(p: Dictionary) -> void:
	payload = p
	dog = GameState.get_dog(StringName(p.get("dog_id", "")))
	if dog == null:
		var alive := GameState.alive_dogs()
		if not alive.is_empty():
			dog = alive[0]


func _build() -> void:
	add_paper_background()
	add_top_bar(UIStrings.t("HUB_VET", "Ветеринар"))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_top = 170
	margin.offset_bottom = -32
	margin.offset_left = 32
	margin.offset_right = -32
	add_child(margin)
	var col := UIKit.vbox(14)
	margin.add_child(col)
	if dog == null:
		col.add_child(UIKit.label(UIStrings.t("ERROR_NO_DOG", "Собака не найдена"), 32))
		return
	col.add_child(UIKit.heading(dog.display_name, 42))
	col.add_child(_action(UIStrings.t("VET_CHECKUP", "Осмотр"), &"stethoscope", int(Database.balance_value("costs.vet_visit", 600)), func() -> void:
		var r := GameState.vet_visit(dog.id)
		toast(UIStrings.t("VET_DONE", "Осмотр завершён") if bool(r["ok"]) else UIStrings.t("BREED_NO_MONEY", "Не хватает кредитов")))
	col.add_child(_action(UIStrings.t("VET_VACCINE", "Вакцинация"), &"shield", int(Database.balance_value("costs.vaccination", 900)), func() -> void:
		var r := GameState.vaccinate(dog.id)
		toast(UIStrings.t("VET_VACCINE_DONE", "Вакцинация сделана") if bool(r["ok"]) else UIStrings.t("BREED_NO_MONEY", "Не хватает кредитов")))


func _action(title: String, icon_name: StringName, cost: int, on_press: Callable) -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var row := UIKit.hbox(16)
	panel.add_child(row)
	row.add_child(UIKit.icon_text(icon_name, title, 34))
	row.add_child(UIKit.flexible_spacer())
	var btn := UIKit.button(UikitMoney(cost), &"coin", 26)
	btn.custom_minimum_size = Vector2(320, 110)
	btn.pressed.connect(on_press)
	row.add_child(btn)
	return panel


func UikitMoney(cost: int) -> String:
	return UIKit.format_int(cost)
