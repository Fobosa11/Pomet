extends Node
## SettingsService — язык, громкость, доступность. user://settings.cfg

const PATH := "user://settings.cfg"

const DEFAULTS := {
	"locale": "ru",
	"master_volume": 0.9,
	"music_volume": 0.6,
	"sfx_volume": 0.8,
	"reduce_motion": false,
	"text_scale": 1.0,
	"colorblind": false,
	"tutorial_done": false,
}

var values: Dictionary = {}


func _ready() -> void:
	values = DEFAULTS.duplicate(true)
	load_settings()
	apply()


func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


func set_value(key: String, value: Variant) -> void:
	if values.get(key) == value:
		return
	values[key] = value
	save_settings()
	apply()
	EventBus.settings_changed.emit()


func get_locale() -> String:
	return String(get_value("locale"))


func set_locale(locale: String) -> void:
	set_value("locale", locale)


func reduce_motion() -> bool:
	return bool(get_value("reduce_motion"))


func text_scale() -> float:
	return float(get_value("text_scale"))


func load_settings() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	f.close()
	if data is Dictionary:
		for key in data.keys():
			values[String(key)] = data[key]


func save_settings() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(values, "\t"))
	f.close()


func apply() -> void:
	TranslationServer.set_locale(get_locale())
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, float(get_value("master_volume")))))
