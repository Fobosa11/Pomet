extends ScreenBase
## Семьи и продажа: щенки, класс, цена, подходящие семьи.
## Без семьи цена ниже — торг на месте; с семьёй — репутация и письма.

var _body: Control
var _open_dog: StringName = &""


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
	add_top_bar(UIStrings.t("HUB_FAMILIES", "Семьи и продажа"), true, "room_kitchen")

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

	var sellable: Array[DogData] = []
	for dog in GameState.alive_dogs():
		if dog.stage(GameState.day) != DogData.Stage.PUPPY:
			continue
		if dog.age_days(GameState.day) < 42:
			continue
		sellable.append(dog)

	col.add_child(UIKit.heading(UIStrings.t("SALE_TITLE", "Щенки к передаче"), 40))
	if sellable.is_empty():
		col.add_child(UIKit.label(UIStrings.t("SALE_EMPTY",
			"Щенков на продажу нет. Подрастают — или нужен новый помёт."),
			28, PometTheme.INK_SOFT, true))
		col.add_child(_youngest_note())
		return

	col.add_child(UIKit.label(UIStrings.t("SALE_HINT",
		"Класс щенка определяет цену. Семья — это репутация и письма, но отбор строже."),
		24, PometTheme.INK_SOFT, true))
	for dog in sellable:
		col.add_child(_puppy_card(dog))


func _youngest_note() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(6)
	panel.add_child(col)
	var youngest: DogData = null
	var youngest_age := 99999
	for dog in GameState.alive_dogs():
		if dog.stage(GameState.day) != DogData.Stage.PUPPY:
			continue
		var age := dog.age_days(GameState.day)
		if age < youngest_age:
			youngest_age = age
			youngest = dog
	if youngest == null:
		col.add_child(UIKit.icon_text(&"info",
			UIStrings.t("SALE_NO_PUPPIES", "Подходящих по возрасту щенков нет"), 24,
			PometTheme.INK_SOFT))
		return panel
	col.add_child(UIKit.icon_text(&"hourglass",
		UIStrings.tf("SALE_WAIT", "%s: передача с 6 недель, осталось %d дн.",
			[youngest.display_name, maxi(0, 42 - youngest_age)]), 26))
	return panel


func _puppy_card(dog: DogData) -> PanelContainer:
	var offer := SalesService.price_for(dog)
	var class_id := StringName(String(offer["class"]))
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(10)
	panel.add_child(col)

	var head := UIKit.hbox(10)
	head.add_child(UIKit.heading(dog.display_name, 34))
	head.add_child(UIKit.flexible_spacer())
	head.add_child(UIKit.chip(&"medal", SalesService.class_title(class_id), _class_tint(class_id)))
	col.add_child(head)

	var meta := UIKit.hbox(14)
	meta.add_child(UIKit.icon_text(&"scales",
		UIStrings.tf("SALE_QUALITY", "Качество: %d", [int(round(float(offer["quality"])))]),
		24, PometTheme.INK_SOFT))
	meta.add_child(UIKit.icon_text(dog.stage_id(GameState.day), dog.age_text(GameState.day),
		24, PometTheme.INK_SOFT))
	col.add_child(meta)

	var price_row := UIKit.hbox(10)
	price_row.add_child(UIKit.icon_text(&"coin",
		UIStrings.tf("SALE_PRICE", "Цена: %s", [UIKit.format_int(int(offer["price"]))]), 32,
		PometTheme.GREEN))
	col.add_child(price_row)

	var btn := UIKit.button(UIStrings.t("SALE_TO_FAMILY", "Подобрать семью"), &"home", 26)
	btn.custom_minimum_size.y = 100
	btn.pressed.connect(_toggle_families.bind(dog.id))
	col.add_child(btn)

	if _open_dog == dog.id:
		col.add_child(_families_for(dog, offer))

	var direct := UIKit.button(UIStrings.tf("SALE_DIRECT", "Продать без семьи · %s",
		[UIKit.format_int(int(round(float(offer["price"]) * 0.85)))]), &"coin", 24)
	direct.custom_minimum_size.y = 92
	direct.pressed.connect(_on_sell_direct.bind(dog.id))
	col.add_child(direct)
	return panel


func _families_for(dog: DogData, offer: Dictionary) -> VBoxContainer:
	var box := UIKit.vbox(8)
	box.add_child(UIKit.label(UIStrings.t("SALE_PICK_FAMILY", "Кому передаём:"),
		24, PometTheme.INK_SOFT))
	for entry in SalesService.eligible_families(dog):
		var family: FamilyTemplate = entry["family"]
		var ok := bool(entry["ok"])
		var text := "%s · %d%%" % [family.display_name, int(entry["percent"])]
		var btn := UIKit.button(text, family.icon, 24)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size.y = 92
		UIKit.set_enabled_state(btn, ok)
		if ok:
			btn.pressed.connect(_on_sell_family.bind(dog.id, family.id))
		box.add_child(btn)
	if box.get_child_count() == 1:
		box.add_child(UIKit.label(UIStrings.t("SALE_NO_FAMILY", "Подходящих семей нет"),
			24, PometTheme.RED))
	return box


func _toggle_families(dog_id: StringName) -> void:
	_open_dog = &"" if _open_dog == dog_id else dog_id
	_render()


func _on_sell_family(dog_id: StringName, family_id: StringName) -> void:
	var result := GameState.sell_puppy(dog_id, family_id)
	if bool(result["ok"]):
		toast(UIStrings.tf("SALE_DONE", "Продан за %s · репутация +%d",
			[UIKit.format_int(int(result["price"])), int(result["reputation"])]))
		_open_dog = &""
		_render()
		return
	toast(UIStrings.t("SALE_FAIL", "Сделка не состоялась"))


func _on_sell_direct(dog_id: StringName) -> void:
	var result := GameState.sell_puppy(dog_id, &"")
	if bool(result["ok"]):
		toast(UIStrings.tf("SALE_DONE_DIRECT", "Продан за %s",
			[UIKit.format_int(int(result["price"]))]))
		_open_dog = &""
		_render()
		return
	toast(UIStrings.t("SALE_FAIL", "Сделка не состоялась"))


func _class_tint(class_id: StringName) -> Color:
	match class_id:
		&"show": return Color("#f0dcae")
		&"breed": return Color("#d7e6bd")
		_: return PometTheme.PAPER_DARK
