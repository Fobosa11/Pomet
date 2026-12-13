class_name CareService
extends RefCounted
## Уход за собакой: прогулка, игра, груминг, отдых.
## Каждое действие тратит очко дня и меняет потребности по таблице balance/care.

## Порядок и тексты действий — для UI и тестов.
const ACTIONS := [&"walk", &"play", &"groom", &"rest"]

## Убывающий эффект: к вечеру те же действия дают меньше.
const FATIGUE_STEP := 0.85


static func action_points_max() -> int:
	return int(Database.balance_value("day.action_points", 6))


static func action_def(action: StringName) -> Dictionary:
	var care: Dictionary = Database.balance_value("care", {})
	return care.get(String(action), {})


static func action_title(action: StringName) -> String:
	var defaults := {
		"walk": "Прогулка",
		"play": "Игра",
		"groom": "Уход",
		"rest": "Отдых",
	}
	return UIStrings.t("CARE_" + String(action).to_upper(), defaults.get(String(action), String(action)))


static func action_icon(action: StringName) -> StringName:
	var icons := {
		"walk": &"leash",
		"play": &"toy",
		"groom": &"clean",
		"rest": &"bed",
	}
	return icons.get(String(action), &"toy")


static func action_hint(action: StringName) -> String:
	var defaults := {
		"walk": "меньше стресса, больше связи",
		"play": "радость и разрядка",
		"groom": "чистота и здоровье",
		"rest": "возвращает энергию",
	}
	return UIStrings.t("CARE_HINT_" + String(action).to_upper(), defaults.get(String(action), ""))


## Можно ли выполнить действие (без списания очков и денег).
static func can_do(dog: DogData, action: StringName, points_left: int) -> Dictionary:
	if dog == null or not dog.is_alive():
		return {"ok": false, "error": &"dog"}
	if action_points_max() <= 0:
		return {"ok": false, "error": &"disabled"}
	if action_def(action).is_empty():
		return {"ok": false, "error": &"unknown_action"}
	if points_left <= 0:
		return {"ok": false, "error": &"points"}
	# Измождённой собаке нужен отдых, а не активность.
	if action != &"rest" and dog.energy < 8.0:
		return {"ok": false, "error": &"tired"}
	if action == &"rest" and dog.energy >= 95.0 and dog.stress < 30.0:
		return {"ok": false, "error": &"not_needed"}
	if dog.is_sick() and action == &"play":
		return {"ok": false, "error": &"sick"}
	return {"ok": true}


## Применить действие. used_today — сколько действий уже сделано сегодня.
## Возвращает {ok, deltas} для честных подсказок в UI.
static func perform(dog: DogData, action: StringName, points_left: int,
		used_today: int = 0) -> Dictionary:
	var check := can_do(dog, action, points_left)
	if not bool(check["ok"]):
		return check
	var def := action_def(action)
	var scale := pow(FATIGUE_STEP, float(maxi(0, used_today)))
	var deltas := {}
	for stat in ["energy", "mood", "bond", "stress", "health"]:
		if not def.has(stat):
			continue
		var raw := float(def[stat])
		# Отрицательные изменения (трата энергии) утомление не смягчает.
		var delta := raw * scale if raw > 0.0 else raw
		if stat == "stress":
			# Стресс снижаем в тех же пропорциях, что и положительные эффекты.
			delta = raw * scale
		deltas[stat] = delta
		match stat:
			"energy": dog.energy = clampf(dog.energy + delta, 0.0, 100.0)
			"mood": dog.mood = clampf(dog.mood + delta, 0.0, 100.0)
			"bond": dog.bond = clampf(dog.bond + delta, 0.0, 100.0)
			"stress": dog.stress = clampf(dog.stress + delta, 0.0, 100.0)
			"health": dog.health = clampf(dog.health + delta, 0.0, 100.0)
	# Болезнь не лечится прогулкой, но настроение поднимает.
	if action == &"rest" and dog.is_sick():
		dog.health = clampf(dog.health + 1.5, 0.0, 100.0)
		deltas["health"] = float(deltas.get("health", 0.0)) + 1.5
	dog.flags["care_" + String(action)] = 0
	return {"ok": true, "deltas": deltas, "action": action}


## Строка эффекта для кнопки: «−12 энергии · +6 настроения».
static func effect_text(action: StringName) -> String:
	var def := action_def(action)
	var parts: Array[String] = []
	for entry in [[&"energy", "STAT_ENERGY"], [&"mood", "STAT_MOOD"],
			[&"bond", "STAT_BOND"], [&"stress", "STAT_STRESS"]]:
		var stat: StringName = entry[0]
		if not def.has(String(stat)):
			continue
		var value := float(def[String(stat)])
		if absf(value) < 0.5:
			continue
		var label := UIStrings.t(String(entry[1]), String(stat))
		parts.append("%s%s %s" % ["+" if value > 0.0 else "−", str(int(round(absf(value)))), label.to_lower()])
	return " · ".join(parts)
