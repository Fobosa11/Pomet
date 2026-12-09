extends Control
## Точка входа: тема, стартовый экран, системная кнопка «назад», автосейв на выходе.
## Дев-режим: godot --path . -- --screen=hub --newgame --shot=C:/tmp/shot.png

var _quit_requested := false


func _ready() -> void:
	theme = PometTheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var backdrop := ColorRect.new()
	backdrop.color = PometTheme.PAPER
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	_apply_dev_args()


func _parse_args() -> Dictionary:
	var out := {}
	for arg in OS.get_cmdline_user_args():
		var clean := String(arg).trim_prefix("--")
		var parts := clean.split("=", true, 1)
		out[parts[0]] = parts[1] if parts.size() > 1 else "1"
	return out


func _apply_dev_args() -> void:
	var args := _parse_args()
	if args.has("size"):
		var parts := String(args["size"]).split("x")
		if parts.size() == 2:
			DisplayServer.window_set_size(Vector2i(int(parts[0]), int(parts[1])))
	if args.has("newgame"):
		GameState.new_game(12345)
	elif args.has("load") and SaveService.has_save(int(args["load"])):
		SaveService.load_game(int(args["load"]))

	var screen: StringName = StringName(args.get("screen", "main_menu"))
	var payload := {}
	if args.has("dog") and GameState.started:
		payload = {"dog_id": StringName(args["dog"])}
	if GameState.started and screen == &"hub" and payload.is_empty():
		payload = {}
	if GameState.started and screen == &"dog_card" and payload.is_empty():
		var dogs := GameState.alive_dogs()
		if not dogs.is_empty():
			payload = {"dog_id": dogs[0].id}
	if GameState.started and screen == &"pedigree":
		if payload.is_empty():
			var alive := GameState.alive_dogs()
			if not alive.is_empty():
				payload = {"dog_id": alive[0].id}
		payload["tab"] = int(args.get("tab", 0))
	SceneRouter.goto(screen, payload, false)

	if args.has("shot"):
		_capture_and_quit(String(args["shot"]))


func _capture_and_quit(path: String) -> void:
	await get_tree().process_frame
	for _i in range(12):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(path)
	print("[shot] %s err=%d size=%s" % [path, err, image.get_size()])
	get_tree().quit(0 if err == OK else 1)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_handle_back()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_handle_close()


func _handle_back() -> void:
	if SceneRouter.can_go_back():
		SceneRouter.back()
		return
	if SceneRouter.current_screen() != &"main_menu":
		SceneRouter.replace(&"main_menu")


func _handle_close() -> void:
	if GameState.started and not _quit_requested:
		_quit_requested = true
		SaveService.autosave()
