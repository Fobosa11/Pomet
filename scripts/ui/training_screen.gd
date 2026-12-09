extends ScreenBase

var dog: DogData
var method: StringName = &"reward"


func setup(p: Dictionary) -> void:
	payload = p
	dog = GameState.get_dog(StringName(p.get("dog_id", "")))
	if dog == null:
		var alive := GameState.alive_dogs()
		if not alive.is_empty():
			dog = alive[0]


func _build() -> void:
	add_paper_background()
	add_top_bar(UIStrings.t("HUB_TRAINING", "Тренировка"))
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 170
	scroll.offset_bottom = -32
	scroll.offset_left = 32
	scroll.offset_right = -32
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var col := UIKit.vbox(14)
	scroll.add_child(col)
	if dog == null:
		col.add_child(UIKit.label(UIStrings.t("ERROR_NO_DOG", "Собака не найдена"), 32))
		return
	col.add_child(UIKit.heading(dog.display_name, 42))
	col.add_child(_methods())
	col.add_child(_commands())


func _methods() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(10)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"cup", UIStrings.t("TRAIN_METHOD", "Метод дрессировки"), 34))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	for entry in [
		[&"reward", "TRAIN_REWARD", "Поощрение"],
		[&"clicker", "TRAIN_CLICKER", "Кликер"],
		[&"pressure", "TRAIN_PRESSURE", "Коррекция"],
		[&"social", "TRAIN_SOCIAL", "Социальный"],
	]:
		var id: StringName = entry[0]
		var btn := UIKit.button(UIStrings.t(entry[1], entry[2]), &"cup", 24)
		btn.pressed.connect(func() -> void:
			method = id
			SceneRouter.replace(&"training", {"dog_id": dog.id}))
		row.add_child(btn)
	col.add_child(row)
	col.add_child(UIKit.label(UIStrings.t("TRAIN_METHOD_" + String(method).to_upper(), "Выбранный метод"), 24, PometTheme.INK_SOFT))
	return panel


func _commands() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(10)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"medal", UIStrings.t("TRAIN_COMMANDS", "Команды"), 34))
	for id in Database.commands.keys():
		var command: CommandDef = Database.commands[id]
		var skill := int(dog.skills.get(String(command.id), 0))
		var row := UIKit.hbox(12)
		var name := command.display_name if SettingsService.get_locale().begins_with("ru") else command.display_name_en
		row.add_child(UIKit.label(name, 28))
		row.add_child(UIKit.flexible_spacer())
		row.add_child(UIKit.label("%d%%" % skill, 26, PometTheme.INK_SOFT))
		var btn := UIKit.button(UIStrings.t("TRAIN_GO", "Учить"), command.icon, 24)
		btn.custom_minimum_size = Vector2(220, 92)
		btn.pressed.connect(func() -> void:
			var result := GameState.train_command(dog.id, command.id, method)
			if bool(result["ok"]):
				toast(UIStrings.tf("TRAIN_DONE", "%s: навык %d%%", [name, int(result["skill"])]))
				SceneRouter.replace(&"training", {"dog_id": dog.id})
			elif StringName(result["error"]) == &"stage":
				toast(UIStrings.t("TRAIN_STAGE", "Команда доступна начиная с подросткового возраста"))
			elif StringName(result["error"]) == &"energy":
				toast(UIStrings.t("TRAIN_LOW_ENERGY", "Недостаточно энергии")))
		row.add_child(btn)
		col.add_child(row)
	return panel
