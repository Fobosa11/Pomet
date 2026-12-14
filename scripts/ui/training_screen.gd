extends ScreenBase
## Тренировка: метод + список команд. Экран перерисовывается на месте,
## чтобы не терять историю навигации (иначе «назад» перестаёт работать).

var dog: DogData
var method: StringName = &"reward"
var _body: Control


func setup(p: Dictionary) -> void:
	payload = p
	method = StringName(p.get("method", "reward"))
	dog = GameState.get_dog(StringName(p.get("dog_id", "")))
	if dog == null:
		var alive := GameState.alive_dogs()
		if not alive.is_empty():
			dog = alive[0]


func _build() -> void:
	add_paper_background()
	add_top_bar(UIStrings.t("HUB_TRAINING", "Тренировка"), true, "field_training")
	_body = Control.new()
	_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body.offset_top = 170
	_body.offset_bottom = -32
	_body.offset_left = 32
	_body.offset_right = -32
	add_child(_body)
	_render()


func _render() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var col := UIKit.vbox(14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)

	if dog == null:
		col.add_child(UIKit.label(UIStrings.t("ERROR_NO_DOG", "Собака не найдена"), 32))
		return
	col.add_child(UIKit.heading(dog.display_name, 42))
	col.add_child(UIKit.prop_strip(["hurdle", "cones", "ramp", "tire", "ball"], 76))
	col.add_child(_methods())
	col.add_child(_commands())


func _methods() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(10)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"cup", UIStrings.t("TRAIN_METHOD", "Метод дрессировки"), 34))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	for entry in [
		[&"reward", "TRAIN_REWARD", "Поощрение"],
		[&"clicker", "TRAIN_CLICKER", "Кликер"],
		[&"pressure", "TRAIN_PRESSURE", "Коррекция"],
		[&"social", "TRAIN_SOCIAL", "Социальный"],
	]:
		var id: StringName = entry[0]
		var btn := UIKit.button(UIStrings.t(entry[1], entry[2]), &"cup", 24)
		btn.custom_minimum_size.y = 100
		# Выбранный метод помечаем рамкой, чтобы состояние читалось.
		if id == method:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("#f0dcae")
			sb.set_border_width_all(4)
			sb.border_color = PometTheme.TERRACOTTA
			sb.set_corner_radius_all(14)
			sb.content_margin_left = 16
			sb.content_margin_right = 16
			btn.add_theme_stylebox_override("normal", sb)
		btn.pressed.connect(func() -> void:
			method = id
			payload["method"] = String(id)
			_render())
		row.add_child(btn)
	col.add_child(row)
	col.add_child(UIKit.label(
		UIStrings.t("TRAIN_METHOD_" + String(method).to_upper(), "Выбранный метод"),
		28, PometTheme.INK_SOFT))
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
		var command_name := command.display_name
		if not SettingsService.get_locale().begins_with("ru"):
			command_name = command.display_name_en
		row.add_child(UIKit.label(command_name, 28))
		row.add_child(UIKit.flexible_spacer())
		row.add_child(UIKit.label("%d%%" % skill, 28, PometTheme.INK_SOFT))
		var btn := UIKit.button(UIStrings.t("TRAIN_GO", "Учить"), command.icon, 24)
		btn.custom_minimum_size = Vector2(220, 92)
		btn.pressed.connect(func() -> void:
			var result := GameState.train_command(dog.id, command.id, method)
			if bool(result["ok"]):
				AudioService.play_sfx("train")
				toast(UIStrings.tf("TRAIN_DONE", "%s: навык %d%%", [command_name, int(result["skill"])]))
				_render()
			elif StringName(result["error"]) == &"stage":
				toast(UIStrings.t("TRAIN_STAGE", "Команда доступна начиная с подросткового возраста"))
			elif StringName(result["error"]) == &"energy":
				toast(UIStrings.t("TRAIN_LOW_ENERGY", "Недостаточно энергии")))
		row.add_child(btn)
		col.add_child(row)
	return panel
