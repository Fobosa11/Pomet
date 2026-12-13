extends Node
## SaveService — JSON-сейвы: 3 ручных слота + автосейв (слот 0).
## Запись атомарная, перед перезаписью делается .bak.

const SAVE_DIR := "user://saves"
const SLOT_FMT := "user://saves/slot_%d.json"
const AUTOSAVE_SLOT := 0
const MANUAL_SLOTS := [1, 2, 3]
const CURRENT_VERSION := 3

var last_error: String = ""


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func slot_path(slot: int) -> String:
	return SLOT_FMT % slot


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func autosave() -> Error:
	if not GameState.started:
		return ERR_UNCONFIGURED
	return save(AUTOSAVE_SLOT, GameState.to_dict())


func save(slot: int, state: Dictionary) -> Error:
	last_error = ""
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var path := slot_path(slot)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		last_error = "open %s: %s" % [tmp, error_string(FileAccess.get_open_error())]
		push_error("[SaveService] " + last_error)
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(state, "\t"))
	f.flush()
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		last_error = "rename %s: %s" % [tmp, error_string(err)]
		push_error("[SaveService] " + last_error)
		return err
	EventBus.save_completed.emit(slot)
	return OK


## Возвращает {} при отсутствии или повреждении файла (битый сейв не должен ронять игру).
func load_slot(slot: int) -> Dictionary:
	last_error = ""
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var data := _read_json(path)
	if data.is_empty() and FileAccess.file_exists(path + ".bak"):
		push_warning("[SaveService] slot %d damaged, falling back to .bak" % slot)
		data = _read_json(path + ".bak")
	if data.is_empty():
		return {}
	return migrate(data)


func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	var parser := JSON.new()
	if parser.parse(text) != OK:
		last_error = "bad json in " + path
		return {}
	var parsed = parser.data
	if parsed is Dictionary:
		return parsed
	last_error = "json root is not a dictionary: " + path
	return {}


func migrate(data: Dictionary) -> Dictionary:
	var version := int(data.get("version", 0))
	while version < CURRENT_VERSION:
		var migrated := _migrate_step(version, data)
		if migrated.is_empty():
			return {}
		data = migrated
		version = int(data.get("version", version + 1))
	return data


## Цепочка миграций vN → vN+1. На каждый шаг — тест.
func _migrate_step(from_version: int, data: Dictionary) -> Dictionary:
	match from_version:
		0:
			data["version"] = 1
			if not data.has("calendar"):
				data["calendar"] = {"day": int(data.get("day", 1))}
			return data
		1:
			data["version"] = 2
			data["inventory"] = data.get("inventory", {})
			data["food_days"] = int(data.get("food_days", 14))
			data["family_matches"] = data.get("family_matches", {})
			data["letters"] = data.get("letters", [])
			data["scheduled_events"] = data.get("scheduled_events", [])
			data["tutorial_step"] = int(data.get("tutorial_step", 0))
			data["training_history"] = data.get("training_history", {})
			return data
		2:
			data["version"] = 3
			data["action_points"] = int(data.get("action_points", 6))
			data["actions_used"] = int(data.get("actions_used", 0))
			data["day_report"] = data.get("day_report", [])
			data["kennel_upgrades"] = int(data.get("kennel_upgrades", 0))
			# У старых сейвов у собак нет полей illness/titles — добавляем пустые.
			var dog_list: Array = data.get("dogs", [])
			for entry in dog_list:
				if entry is Dictionary:
					entry["illness"] = entry.get("illness", {})
					entry["titles"] = entry.get("titles", [])
			data["dogs"] = dog_list
			return data
		_:
			push_error("[SaveService] no migration from version %d" % from_version)
			return {}


## Краткая сводка для меню сохранений.
func slot_summary(slot: int) -> Dictionary:
	var data := load_slot(slot)
	if data.is_empty():
		return {}
	var cal: Dictionary = data.get("calendar", {})
	var dog_count := (data.get("dogs", []) as Array).size()
	return {
		"slot": slot,
		"day": int(cal.get("day", 1)),
		"money": int(data.get("money", 0)),
		"dogs": dog_count,
		"created_at": String(data.get("created_at", "")),
	}


func load_game(slot: int) -> bool:
	var data := load_slot(slot)
	if data.is_empty():
		return false
	GameState.from_dict(data)
	return true


func save_game(slot: int) -> bool:
	return save(slot, GameState.to_dict()) == OK


func delete_slot(slot: int) -> void:
	var path := slot_path(slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	if FileAccess.file_exists(path + ".bak"):
		DirAccess.remove_absolute(path + ".bak")
