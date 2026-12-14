extends Node
## SceneRouter — один активный экран + стек возврата, переходы fade 0.2 с.

const SCREENS := {
	&"main_menu": "res://scenes/screens/main_menu.tscn",
	&"hub": "res://scenes/screens/hub.tscn",
	&"dog_card": "res://scenes/screens/dog_card.tscn",
	&"pedigree": "res://scenes/screens/pedigree.tscn",
	&"breeding": "res://scenes/screens/breeding.tscn",
	&"litter": "res://scenes/screens/litter.tscn",
	&"settings": "res://scenes/screens/settings.tscn",
	&"training": "res://scenes/screens/training.tscn",
	&"vet": "res://scenes/screens/vet.tscn",
	&"shows": "res://scenes/screens/shows.tscn",
	&"shop": "res://scenes/screens/shop.tscn",
	&"families": "res://scenes/screens/families.tscn",
	&"events": "res://scenes/screens/events.tscn",
	&"letter": "res://scenes/screens/letter.tscn",
}

signal screen_changed(screen: StringName)

var _layer: CanvasLayer
var _screen_root: Control
var _fade: ColorRect
var _current: Control
var _current_name: StringName = &""
var _current_payload: Dictionary = {}
var _stack: Array[Dictionary] = []
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.name = "ScreenLayer"
	_layer.layer = 5
	add_child(_layer)

	_screen_root = Control.new()
	_screen_root.name = "ScreenRoot"
	_screen_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_screen_root)

	_fade = ColorRect.new()
	_fade.name = "Fade"
	_fade.color = Color(0.11, 0.07, 0.04, 1.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade)
	_fade.modulate.a = 0.0

	EventBus.screen_requested.connect(_on_screen_requested)


func _on_screen_requested(screen: StringName, payload: Dictionary) -> void:
	goto(screen, payload)


func current_screen() -> StringName:
	return _current_name


func goto(screen: StringName, payload: Dictionary = {}, push: bool = true) -> void:
	if _busy:
		return
	if not SCREENS.has(screen):
		push_error("[SceneRouter] unknown screen: %s" % screen)
		return
	var path: String = SCREENS[screen]
	if not ResourceLoader.exists(path):
		push_error("[SceneRouter] missing scene: %s" % path)
		return
	_busy = true
	if push and _current_name != &"":
		_stack.append({"screen": _current_name, "payload": _current_payload})
	await _fade_to(1.0, 0.12)
	if _current != null and is_instance_valid(_current):
		_screen_root.remove_child(_current)
		_current.queue_free()
	_current = null

	var packed: PackedScene = load(path)
	var next: Control = packed.instantiate()
	next.theme = PometTheme.get_theme()
	next.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if next.has_method("setup"):
		next.setup(payload)
	_current_name = screen
	_current_payload = payload
	_current = next
	_screen_root.add_child(next)
	await _fade_to(0.0, 0.18)
	_busy = false
	screen_changed.emit(screen)


func replace(screen: StringName, payload: Dictionary = {}) -> void:
	_stack.clear()
	goto(screen, payload, false)


## Перерисовать текущий экран, сохранив стек навигации.
## Нужно экранам, которые меняют состояние на месте (язык, покупка, настройки):
## replace() здесь обнулил бы историю, и кнопка «назад» перестала бы работать.
func refresh() -> void:
	if _current_name == &"":
		return
	goto(_current_name, _current_payload, false)


func back() -> void:
	if _busy:
		return
	if _stack.is_empty():
		return
	var entry: Dictionary = _stack.pop_back()
	goto(entry["screen"], entry["payload"], false)


func can_go_back() -> bool:
	return not _stack.is_empty()


func _fade_to(alpha: float, duration: float) -> void:
	if SettingsService.reduce_motion():
		_fade.modulate.a = alpha
		return
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(_fade, "modulate:a", alpha, duration)
	await tween.finished
