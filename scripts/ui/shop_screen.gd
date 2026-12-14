extends ScreenBase
## Магазин: корм, снаряжение, расходники и расширение вольеров.
## Экран перерисовывается на месте, история навигации сохраняется.

var _body: Control
var _tab: StringName = &"care"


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
	add_top_bar(UIStrings.t("HUB_SHOP", "Магазин"), true, "room_pantry")
	_tab = &"care"

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_top = 170
	margin.offset_bottom = -32
	margin.offset_left = 32
	margin.offset_right = -32
	_body.add_child(margin)
	var col := UIKit.vbox(12)
	margin.add_child(col)

	col.add_child(_money_bar())
	col.add_child(_food_card())
	# Запасы показываем только когда есть что продать — иначе это пустая панель.
	var has_stock := false
	for item_id in Database.items.keys():
		if GameState.item_count(item_id) > 0:
			has_stock = true
	if has_stock:
		col.add_child(_stock_panel())

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var list := UIKit.vbox(10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	list.add_child(_section(UIStrings.t("SHOP_CARE", "Уход и здоровье"), [
		&"item_treats", &"item_shampoo", &"item_vitamins", &"item_grooming_kit",
		&"item_xray", &"item_puppy_kit"]))
	list.add_child(_section(UIStrings.t("SHOP_GEAR", "Снаряжение"), [
		&"item_collar_leather", &"item_harness", &"item_long_leash",
		&"item_crate", &"item_show_leash"]))
	list.add_child(_kennel_card())

	_body.add_child(UIKit.label("", 1))


func _money_bar() -> PanelContainer:
	var bar := UIKit.card_panel(6)
	var row := UIKit.hbox(12)
	bar.add_child(row)
	row.add_child(UIKit.icon_text(&"coin", UIKit.format_int(GameState.money), 30))
	# Долг виден сразу: из него выходят продажей запасов, а не ожиданием.
	if GameState.in_debt():
		row.add_child(UIKit.chip(&"info",
			UIStrings.tf("HUB_DEBT", "Долг %s", [UIKit.format_int(abs(GameState.money))]),
			PometTheme.RED))
	row.add_child(UIKit.flexible_spacer())
	row.add_child(UIKit.icon_text(&"food",
		UIStrings.tf("SHOP_FOOD", "Корм: %d дн.", [GameState.food_days]), 26, PometTheme.INK_SOFT))
	return bar


## Запасы: что лежит в инвентаре и за сколько это можно продать.
func _stock_panel() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(8)
	panel.add_child(col)
	var head := UIKit.hbox(12)
	head.add_child(UIKit.icon_text(&"basket", UIStrings.t("SHOP_STOCK", "Запасы"), 30))
	head.add_child(UIKit.flexible_spacer())
	if GameState.in_debt():
		head.add_child(UIKit.icon_text(&"info",
			UIStrings.t("HUB_DEBT_HINT", "Продайте снаряжение в магазине"), 22, PometTheme.RED))
	col.add_child(head)

	var locale := SettingsService.get_locale()
	var any := false
	for item_id in Database.items.keys():
		var owned := GameState.item_count(item_id)
		if owned <= 0:
			continue
		any = true
		var item: ItemDef = Database.items[item_id]
		var row := UIKit.hbox(10)
		var tex := UIKit.item_art(item)
		if tex != null:
			var pic := UIKit.texture_rect(tex, Vector2(56, 56))
			pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(pic)
		row.add_child(UIKit.label("%s ×%d" % [item.name_for(locale), owned], 26))
		row.add_child(UIKit.flexible_spacer())
		var half := int(round(float(item.price) * 0.5))
		var sell := UIKit.button(UIStrings.tf("SHOP_SELL", "Продать") + " · " +
			UIKit.format_int(half), &"coin", 22)
		sell.custom_minimum_size = Vector2(220, 84)
		sell.pressed.connect(_on_sell_item.bind(item_id))
		row.add_child(sell)
		col.add_child(row)
	if not any:
		col.add_child(UIKit.label(UIStrings.t("SHOP_STOCK_EMPTY", "Запасов нет"),
			24, PometTheme.INK_SOFT))
	return panel


func _on_sell_item(item_id: StringName) -> void:
	var result := GameState.sell_item(item_id)
	if bool(result["ok"]):
		AudioService.play_sfx("buy")
		toast(UIStrings.tf("SHOP_SELL_OK", "Продано за %s",
			[UIKit.format_int(int(result["price"]))]))
		if GameState.inventory.get(String(item_id), 0) <= 0:
			GameState.inventory.erase(String(item_id))
		_render()
	else:
		AudioService.play_sfx("deny")


func _food_card() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(8)
	panel.add_child(col)
	var head := UIKit.hbox(12)
	head.add_child(UIKit.icon_text(&"bowl", UIStrings.t("SHOP_FOOD_BUY", "Запас корма"), 30))
	head.add_child(UIKit.flexible_spacer())
	col.add_child(head)

	var note := UIStrings.tf("SHOP_FOOD_NOTE",
		"Неделя на %d собак. Без корма собаки голодают и болеют.", [GameState.alive_dogs().size()])
	col.add_child(UIKit.label(note, 22, PometTheme.INK_SOFT, true))

	var row := UIKit.hbox(8)
	for days in [7, 14]:
		var cost := GameState.food_price(days)
		var btn := UIKit.button(UIStrings.tf("SHOP_FOOD_BTN", "+%d дн. · %s",
			[days, UIKit.format_int(cost)]), &"coin", 24)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size.y = 100
		UIKit.set_enabled_state(btn, GameState.can_afford(cost))
		btn.pressed.connect(_on_buy_food.bind(days))
		row.add_child(btn)
	col.add_child(row)
	return panel


func _section(title: String, ids: Array) -> VBoxContainer:
	var box := UIKit.vbox(8)
	box.add_child(UIKit.icon_text(&"gear", title, 32))
	for id in ids:
		var item: ItemDef = Database.items.get(id)
		if item == null:
			continue
		box.add_child(_item_card(item))
	return box


func _item_card(item: ItemDef) -> PanelContainer:
	var locale := SettingsService.get_locale()
	var panel := UIKit.card_panel(12)
	var row := UIKit.hbox(12)
	panel.add_child(row)

	var icon_name := _icon_for(item)
	var tex := UIKit.item_art(item)
	if tex == null:
		tex = UIKit.icon(icon_name)
	if tex != null:
		var pic := UIKit.texture_rect(tex, Vector2(64, 64))
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pic)

	var info := UIKit.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UIKit.label(item.name_for(locale), 30))
	var note := _item_note(item, locale)
	if not note.is_empty():
		info.add_child(UIKit.label(note, 22, PometTheme.INK_SOFT, true))
	var owned := GameState.item_count(item.id)
	if owned > 0:
		info.add_child(UIKit.label(UIStrings.tf("SHOP_OWNED", "в запасе: %d", [owned]),
			22, PometTheme.INK_SOFT))

	var btn := UIKit.button(UIKit.format_int(item.price), &"coin", 24)
	btn.custom_minimum_size = Vector2(220, 96)
	UIKit.set_enabled_state(btn, GameState.can_afford(item.price))
	btn.pressed.connect(_on_buy_item.bind(item.id))
	row.add_child(btn)
	return panel


func _icon_for(item: ItemDef) -> StringName:
	match item.category:
		&"care": return &"bowl"
		&"gear": return &"gear"
		&"show": return &"medal"
		_: return &"gift"


func _item_note(item: ItemDef, locale: String) -> String:
	var text := item.description_for(locale)
	if not text.is_empty():
		return text
	match item.effect:
		&"treat": return UIStrings.t("SHOP_EFFECT_TREAT", "Настроение и связь")
		&"care": return UIStrings.t("SHOP_EFFECT_CARE", "Стресс вниз, здоровье вверх")
		&"vitamins": return UIStrings.t("SHOP_EFFECT_VITAMINS", "Курс на неделю")
		&"kennel_slot": return UIStrings.t("SHOP_EFFECT_KENNEL", "Ещё одно место")
		_: return ""


func _kennel_card() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(8)
	panel.add_child(col)
	var head := UIKit.hbox(12)
	head.add_child(UIKit.icon_text(&"home", UIStrings.t("SHOP_KENNEL", "Питомник"), 30))
	head.add_child(UIKit.flexible_spacer())
	head.add_child(UIKit.label(UIStrings.tf("SHOP_SLOTS", "%d из %d мест",
		[GameState.alive_dogs().size(), GameState.kennel_slots()]), 24, PometTheme.INK_SOFT))
	col.add_child(head)

	var cost := GameState.kennel_upgrade_cost()
	if cost < 0:
		col.add_child(UIKit.label(UIStrings.t("SHOP_KENNEL_MAX", "Все вольеры уже построены"),
			24, PometTheme.INK_SOFT))
		return panel
	col.add_child(UIKit.label(
		UIStrings.t("SHOP_KENNEL_NOTE", "Больше мест — больше собак и помётов."),
		22, PometTheme.INK_SOFT, true))
	var btn := UIKit.button(UIStrings.tf("SHOP_KENNEL_BUY", "Построить вольер · %s",
		[UIKit.format_int(cost)]), &"home", 26)
	btn.custom_minimum_size.y = 100
	UIKit.set_enabled_state(btn, GameState.can_afford(cost))
	btn.pressed.connect(_on_buy_kennel)
	col.add_child(btn)
	return panel


func _on_buy_food(days: int) -> void:
	var result := GameState.buy_food(days)
	if bool(result["ok"]):
		AudioService.play_sfx("buy")
		toast(UIStrings.tf("SHOP_FOOD_OK", "Корм: %d дн.", [int(result["days"])]))
		_render()
	else:
		AudioService.play_sfx("deny")
		toast(UIStrings.t("BREED_NO_MONEY", "Не хватает кредитов"))


func _on_buy_item(item_id: StringName) -> void:
	var result := GameState.buy_item(item_id)
	if bool(result["ok"]):
		AudioService.play_sfx("buy")
		var item: ItemDef = Database.items.get(item_id)
		toast(UIStrings.tf("SHOP_BOUGHT_ITEM", "Куплено: %s",
			[item.name_for(SettingsService.get_locale()) if item != null else ""]))
		_render()
		VfxBurst.spawn(self, &"confetti", get_viewport_rect().size * Vector2(0.5, 0.5))
	else:
		AudioService.play_sfx("deny")
		toast(UIStrings.t("BREED_NO_MONEY", "Не хватает кредитов"))


func _on_buy_kennel() -> void:
	var result := GameState.upgrade_kennel()
	if bool(result["ok"]):
		toast(UIStrings.tf("SHOP_KENNEL_OK", "Мест в питомнике: %d", [int(result["slots"])]))
		_render()
	else:
		toast(UIStrings.t("BREED_NO_MONEY", "Не хватает кредитов"))
