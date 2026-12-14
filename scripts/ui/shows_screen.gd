extends ScreenBase
## Выставки: выбор собаки → три «круга» на тайминг → оценка и приз.
## Провала нет: плохое исполнение только снижает оценку (ТЗ §4.8).

const MARKER_PERIOD := 1.6

var _body: Control
var _mode: StringName = &"list"
var _dog: DogData
var _timings: Array = []
var _marker_t := 0.0
var _direction := 1.0
var _track: Control
var _marker: ColorRect
var _round_label: Label
var _result: Dictionary = {}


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
	add_top_bar(UIStrings.t("SHOWS_TITLE", "Выставки"), true, "room_trophy")

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 170
	scroll.offset_bottom = -32
	scroll.offset_left = 32
	scroll.offset_right = -32
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var col := UIKit.vbox(14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	col.add_child(UIKit.prop_strip(["cup_gold", "cup_silver", "rosette", "medal_rosette"], 76))

	match _mode:
		&"game": _build_game(col)
		&"result": _build_result(col)
		_: _build_list(col)


# ---------------------------------------------------------------- список
func _build_list(col: VBoxContainer) -> void:
	col.add_child(UIKit.heading(UIStrings.t("SHOWS_PICK", "Кого выставляем?"), 40))
	col.add_child(UIKit.icon_text(&"coin",
		UIStrings.tf("SHOWS_ENTRY", "Взнос за ринг: %s",
			[UIKit.format_int(ShowService.entry_cost())]), 26, PometTheme.INK_SOFT))

	var dogs := GameState.alive_dogs()
	if dogs.is_empty():
		col.add_child(UIKit.label(UIStrings.t("SHOWS_NO_DOGS", "В питомнике нет собак"),
			30, PometTheme.INK_SOFT, true))
		return

	for dog in dogs:
		col.add_child(_dog_card(dog))


func _dog_card(dog: DogData) -> PanelContainer:
	var ready := ShowService.readiness(dog)
	var panel := UIKit.card_panel(12)
	var col := UIKit.vbox(8)
	panel.add_child(col)

	var head := UIKit.hbox(10)
	head.add_child(UIKit.heading(dog.display_name, 34))
	head.add_child(UIKit.flexible_spacer())
	for title in dog.titles:
		head.add_child(UIKit.chip(&"medal", ShowService.title_text(StringName(String(title))),
			Color("#f0dcae")))
	col.add_child(head)

	var scores := UIKit.hbox(14)
	scores.add_child(UIKit.icon_text(&"scales", UIStrings.tf("SHOWS_EXT", "Экстерьер: %d",
		[int(round(float(ready["exterior"])))]), 24, PometTheme.INK_SOFT))
	scores.add_child(UIKit.icon_text(&"cup", UIStrings.tf("SHOWS_PREP", "Подготовка: %d",
		[int(round(float(ready["prep"])))]), 24, PometTheme.INK_SOFT))
	col.add_child(scores)

	if bool(ready["ok"]):
		var btn := UIKit.button(UIStrings.t("SHOWS_GO", "В ринг"), &"medal", 28)
		btn.custom_minimum_size.y = 100
		btn.pressed.connect(_start_game.bind(dog))
		col.add_child(btn)
	else:
		var reason := _reason_text(ready["reasons"] as Array)
		col.add_child(UIKit.icon_text(&"info", reason, 24, PometTheme.RED))
	return panel


func _reason_text(reasons: Array) -> String:
	var parts: Array[String] = []
	for reason in reasons:
		match StringName(String(reason)):
			&"puppy": parts.append(UIStrings.t("SHOWS_R_PUPPY", "щенку рано"))
			&"sick": parts.append(UIStrings.t("SHOWS_R_SICK", "собака болеет"))
			&"untrained": parts.append(UIStrings.tf("SHOWS_R_UNTRAINED",
				"нужен навык хотя бы %d", [ShowService.min_skill()]))
			&"tired": parts.append(UIStrings.t("SHOWS_R_TIRED", "слишком устала"))
			_: parts.append(String(reason))
	return " · ".join(parts)


# ---------------------------------------------------------------- мини-игра
func _start_game(dog: DogData) -> void:
	_dog = dog
	_timings.clear()
	_marker_t = 0.0
	_direction = 1.0
	_mode = &"game"
	_render()


func _build_game(col: VBoxContainer) -> void:
	col.add_child(UIKit.heading(_dog.display_name if _dog != null else "", 40))
	col.add_child(UIKit.label(UIStrings.tf("SHOWS_ROUND", "Круг %d из %d",
		[_timings.size() + 1, ShowService.rounds()]), 30, PometTheme.INK_SOFT))

	var card := UIKit.card_panel(14)
	var inner := UIKit.vbox(14)
	card.add_child(inner)
	inner.add_child(UIKit.label(UIStrings.t("SHOWS_HOWTO",
		"Остановите бегунок в золотой зоне — судья смотрит на стойку и движение."),
		26, PometTheme.INK_SOFT, true))

	_track = Control.new()
	_track.custom_minimum_size = Vector2(0, 90)
	_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_track.clip_contents = true
	inner.add_child(_track)

	var bg := ColorRect.new()
	bg.color = Color("#dcc49b")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_child(bg)

	var window := _num("show.window", 0.20)
	var zone := ColorRect.new()
	zone.color = Color("#c98b33")
	zone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	zone.anchor_left = 0.5 - window
	zone.anchor_right = 0.5 + window
	zone.offset_bottom = 0.0
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_child(zone)

	var centre := ColorRect.new()
	centre.color = PometTheme.GREEN
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.anchor_left = 0.49
	centre.anchor_right = 0.51
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_child(centre)

	_marker = ColorRect.new()
	_marker.color = PometTheme.TERRACOTTA
	_marker.custom_minimum_size = Vector2(14, 0)
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_child(_marker)

	_round_label = UIKit.label("", 26, PometTheme.INK_SOFT, true)
	inner.add_child(_round_label)

	var stop := UIKit.button(UIStrings.t("SHOWS_STOP", "Стоп"), &"cup", 38)
	stop.custom_minimum_size = Vector2(0, 130)
	stop.pressed.connect(_on_stop)
	inner.add_child(stop)
	col.add_child(card)
	_update_marker()


func _num(path: String, fallback: float) -> float:
	return float(Database.balance_value(path, fallback))


func _process(delta: float) -> void:
	if _mode != &"game" or _track == null or not is_instance_valid(_track):
		return
	_marker_t += _direction * delta / MARKER_PERIOD * 2.0
	if _marker_t >= 1.0:
		_marker_t = 1.0
		_direction = -1.0
	elif _marker_t <= 0.0:
		_marker_t = 0.0
		_direction = 1.0
	_update_marker()


func _update_marker() -> void:
	if _marker == null or not is_instance_valid(_marker) or _track == null:
		return
	var width := _track.size.x
	_marker.size = Vector2(14, _track.size.y)
	_marker.position = Vector2((width - 14.0) * _marker_t, 0.0)


func _on_stop() -> void:
	if _mode != &"game":
		return
	var offset := absf(_marker_t - 0.5)
	_timings.append(offset)
	var window := _num("show.window", 0.20)
	if offset <= window * 0.25:
		_round_label.text = UIStrings.t("SHOWS_PERFECT", "Точно в центр — судья доволен")
		AudioService.play_sfx("show_perfect")
	elif offset <= window:
		_round_label.text = UIStrings.t("SHOWS_GOOD", "В зоне — зачёт")
		AudioService.play_sfx("show_good")
	else:
		_round_label.text = UIStrings.t("SHOWS_MISS", "Мимо зоны — зачёт слабее")
		AudioService.play_sfx("show_miss")
	AudioService.play_ui()

	if _timings.size() >= ShowService.rounds():
		_finish_game()
	else:
		_render()


func _finish_game() -> void:
	_result = ShowService.run(_dog, _timings, GameState.day)
	_mode = &"result"
	_render()


# ---------------------------------------------------------------- результат
func _build_result(col: VBoxContainer) -> void:
	if not bool(_result.get("ok", false)):
		col.add_child(UIKit.heading(UIStrings.t("SHOWS_FAIL", "Выступление не состоялось"), 40))
		if StringName(String(_result.get("error", ""))) == &"money":
			col.add_child(UIKit.icon_text(&"coin",
				UIStrings.t("SHOWS_NO_MONEY", "Не хватает на взнос"), 28, PometTheme.RED))
		var back := UIKit.button(UIStrings.t("COMMON_BACK", "Назад"), &"back", 30)
		back.pressed.connect(_to_list)
		col.add_child(back)
		return

	var title := StringName(String(_result["title"]))
	var panel := UIKit.card_panel(18)
	var inner := UIKit.vbox(10)
	panel.add_child(inner)
	inner.add_child(UIKit.heading(ShowService.title_text(title), 52))
	inner.add_child(UIKit.icon_text(&"medal",
		UIStrings.tf("SHOWS_TOTAL", "Итоговая оценка: %d", [int(round(float(_result["total"])))]), 30))
	inner.add_child(UIKit.icon_text(&"scales",
		UIStrings.tf("SHOWS_BREAKDOWN", "Экстерьер %d · подготовка %d · исполнение %d", [
			int(round(float(_result["exterior"]))),
			int(round(float(_result["prep"]))),
			int(round(float(_result["execution"])))]), 24, PometTheme.INK_SOFT))
	if int(_result["prize"]) > 0:
		inner.add_child(UIKit.icon_text(&"coin",
			UIStrings.tf("SHOWS_PRIZE", "Приз: %s", [UIKit.format_int(int(_result["prize"]))]), 30,
			PometTheme.GREEN))
	else:
		inner.add_child(UIKit.icon_text(&"info",
			UIStrings.t("SHOWS_NO_PRIZE", "Без приза, но опыт остался"), 24, PometTheme.INK_SOFT))
	if int(_result["reputation"]) > 0:
		inner.add_child(UIKit.icon_text(&"reputation",
			UIStrings.tf("SHOWS_REP", "Репутация: +%d", [int(_result["reputation"])]), 26))
	col.add_child(panel)

	var again := UIKit.button(UIStrings.t("SHOWS_AGAIN", "Ещё один выход"), &"medal", 30)
	again.custom_minimum_size.y = 110
	again.pressed.connect(_to_list)
	col.add_child(again)


func _to_list() -> void:
	_mode = &"list"
	_timings.clear()
	_render()
