extends Node
## AudioService — шины Master/Music/SFX/UI/Ambience, музыка и звуки.
## Файлов на M0 ещё нет: сервис молча пропускает отсутствующие ресурсы.

const BUSES := ["Music", "SFX", "UI", "Ambience"]
const MUSIC_DIR := "res://assets/audio/music"
const SFX_DIR := "res://assets/audio/sfx"

var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var sfx_ui_player: AudioStreamPlayer
var _current_music: String = ""

# Звук для UI-кликов: включён, если файл существует.
const CLICK_SFX := "ui_click"

var _cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	music_player = _make_player("Music")
	sfx_player = _make_player("SFX")
	sfx_ui_player = _make_player("UI")
	EventBus.settings_changed.connect(_apply_volumes)
	_apply_volumes()


func _ensure_buses() -> void:
	for bus_name in BUSES:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


func _make_player(bus_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	add_child(p)
	return p


func _apply_volumes() -> void:
	_set_bus_volume("Master", float(SettingsService.get_value("master_volume")))
	_set_bus_volume("Music", float(SettingsService.get_value("music_volume")))
	_set_bus_volume("SFX", float(SettingsService.get_value("sfx_volume")))
	_set_bus_volume("UI", float(SettingsService.get_value("sfx_volume")))


func _set_bus_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.0001, linear)))
	AudioServer.set_bus_mute(idx, linear <= 0.001)


func play_music(track: String, fade: float = 0.6) -> void:
	if track == _current_music and music_player.playing:
		return
	var stream := _load_stream(MUSIC_DIR, track)
	if stream == null:
		return
	_current_music = track
	music_player.stream = stream
	music_player.volume_db = -60.0
	music_player.play()
	var tween := create_tween()
	tween.tween_property(music_player, "volume_db", 0.0, fade)


func stop_music(fade: float = 0.4) -> void:
	var tween := create_tween()
	tween.tween_property(music_player, "volume_db", -60.0, fade)
	tween.tween_callback(music_player.stop)
	_current_music = ""


func play_sfx(sfx_name: String) -> void:
	var stream := _load_stream(SFX_DIR, sfx_name)
	if stream == null:
		return
	sfx_player.stream = stream
	sfx_player.play()


func play_ui(sfx_name: String = CLICK_SFX) -> void:
	var stream := _load_stream(SFX_DIR, sfx_name)
	if stream == null:
		return
	sfx_ui_player.stream = stream
	sfx_ui_player.play()


func _load_stream(dir: String, name: String) -> AudioStream:
	var key := dir + "/" + name
	if _cache.has(key):
		return _cache[key]
	# OGG — основной формат (ТЗ §10.2). MP3 и WAV принимаем, пока файлов
	# в нужном формате нет: MP3 годен для музыки, WAV — для коротких SFX.
	for ext in [".ogg", ".mp3", ".wav"]:
		var path := dir.path_join(name + ext)
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			_cache[key] = stream
			return stream
	_cache[key] = null
	return null


## При потере фокуса музыка ставится на паузу (ТЗ §10.2).
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			if music_player != null:
				music_player.stream_paused = true
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			if music_player != null:
				music_player.stream_paused = false
