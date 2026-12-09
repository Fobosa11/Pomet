extends ScreenBase


func _build() -> void:
	add_paper_background()
	add_top_bar(UIStrings.t("HUB_SHOP", "Магазин"))
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 170
	scroll.offset_bottom = -32
	scroll.offset_left = 32
	scroll.offset_right = -32
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var col := UIKit.vbox(12)
	scroll.add_child(col)
	col.add_child(_food_card())
	for id in Database.items.keys():
		var item: ItemDef = Database.items[id]
		col.add_child(_item_card(item))


func _food_card() -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var row := UIKit.hbox(16)
	panel.add_child(row)
	row.add_child(UIKit.icon_text(&"food", UIStrings.tf("SHOP_FOOD", "Корм: %d дн.", [GameState.food_days]), 34))
	row.add_child(UIKit.flexible_spacer())
	var btn := UIKit.button(UIStrings.t("SHOP_BUY_FOOD", "Купить +7 дн."), &"coin", 24)
	btn.custom_minimum_size = Vector2(320, 110)
	btn.pressed.connect(func() -> void:
		var r := GameState.buy_food(7)
		toast(UIStrings.t("SHOP_BOUGHT", "Покупка оформлена") if bool(r["ok"]) else UIStrings.t("BREED_NO_MONEY", "Не хватает кредитов"))
		SceneRouter.replace(&"shop"))
	row.add_child(btn)
	return panel


func _item_card(item: ItemDef) -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var row := UIKit.hbox(16)
	panel.add_child(row)
	var name := item.display_name if SettingsService.get_locale().begins_with("ru") else item.display_name_en
	row.add_child(UIKit.icon_text(&"toy", name, 30))
	row.add_child(UIKit.flexible_spacer())
	row.add_child(UIKit.label("%d" % GameState.item_count(item.id), 26, PometTheme.INK_SOFT))
	var btn := UIKit.button(UIKit.format_int(item.price), &"coin", 24)
	btn.custom_minimum_size = Vector2(260, 100)
	btn.pressed.connect(func() -> void:
		var r := GameState.buy_item(item.id)
		toast(UIStrings.t("SHOP_BOUGHT", "Покупка оформлена") if bool(r["ok"]) else UIStrings.t("BREED_NO_MONEY", "Не хватает кредитов"))
		SceneRouter.replace(&"shop"))
	row.add_child(btn)
	return panel
