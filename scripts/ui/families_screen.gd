extends ScreenBase


func _build() -> void:
	add_paper_background()
	add_top_bar(UIStrings.t("HUB_FAMILIES", "Семьи"))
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
	col.add_child(UIKit.heading(UIStrings.t("FAMILIES_CANDIDATES", "Кандидаты на щенков"), 38))
	for dog in GameState.alive_dogs():
		if dog.stage(GameState.day) == DogData.Stage.PUPPY:
			col.add_child(_puppy_card(dog))
	if col.get_child_count() == 1:
		col.add_child(UIKit.label(UIStrings.t("FAMILIES_NO_PUPPIES", "Сейчас нет щенков для семьи"), 30, PometTheme.INK_SOFT, true))


func _puppy_card(dog: DogData) -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(10)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"puppy", dog.display_name, 34))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	for id in Database.families.keys():
		var family: FamilyTemplate = Database.families[id]
		var name := family.display_name if SettingsService.get_locale().begins_with("ru") else family.display_name
		var match_result := MatchingService.score(dog, family)
		var btn := UIKit.button("%s · %d%%" % [name, int(match_result["percent"])], family.icon, 24)
		btn.custom_minimum_size = Vector2(310, 100)
		btn.pressed.connect(func() -> void:
			var r := GameState.place_dog(dog.id, family.id)
			if bool(r["ok"]):
				toast(UIStrings.tf("FAMILIES_PLACED", "%s уехал к семье", [dog.display_name]))
			else:
				toast(UIStrings.t("FAMILIES_POOR_MATCH", "Совместимость недостаточно высокая"))
			SceneRouter.replace(&"families"))
		flow.add_child(btn)
	col.add_child(flow)
	return panel
