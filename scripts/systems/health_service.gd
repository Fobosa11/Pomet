class_name HealthService
extends RefCounted
## Болезни и лечение. Заражение — по стрессу, слабому здоровью, скученности
## и отсутствию прививки. Все числа — в data/balance/economy.json → illness.

const ICON_FALLBACK := &"health"


static func _num(path: String, fallback: float) -> float:
	return float(Database.balance_value(path, fallback))


static func illness_defs() -> Dictionary:
	return Database.balance_value("illness.types", {})


static func title_of(id: StringName) -> String:
	var def: Dictionary = illness_defs().get(String(id), {})
	if def.is_empty():
		return UIStrings.t("ILLNESS_UNKNOWN", "Недомогание")
	return UIStrings.t("ILLNESS_" + String(id).to_upper(), String(def.get("title", String(id))))


static func icon_of(id: StringName) -> StringName:
	var def: Dictionary = illness_defs().get(String(id), {})
	return StringName(String(def.get("icon", String(ICON_FALLBACK))))


static func treat_cost(id: StringName) -> int:
	var def: Dictionary = illness_defs().get(String(id), {})
	return int(def.get("treat_cost", _num("costs.vet_visit", 600.0)))


## Шанс заболеть за день. Возвращает 0..1.
static func catch_chance(dog: DogData, dogs_at_home: int) -> float:
	var chance := _num("illness.base_chance", 0.025)
	if dog.stress >= _num("illness.stress_threshold", 65.0):
		chance += _num("illness.stress_chance", 0.09)
	if dog.health < _num("illness.low_health_threshold", 40.0):
		chance += _num("illness.low_health_chance", 0.10)
	if age_bonus(dog) > 0.0:
		chance += age_bonus(dog)
	if not dog.has_flag(&"vaccinated"):
		chance *= _num("illness.unvaccinated_mult", 1.8)
	# Скученность: каждый сверх двух вольеров добавляет риск.
	if dogs_at_home > 2:
		chance += float(dogs_at_home - 2) * _num("illness.crowding_per_dog", 0.004)
	return clampf(chance, 0.0, 0.6)


## Пожилые собаки болеют чаще.
static func age_bonus(dog: DogData) -> float:
	if dog.stage(GameState.day) == DogData.Stage.SENIOR:
		return 0.03
	return 0.0


## Случайная болезнь с учётом прививки. chronic-болезни не выпадают случайно.
static func roll_illness(dog: DogData, rng: RandomNumberGenerator) -> StringName:
	var pool: Array[StringName] = []
	for id in illness_defs().keys():
		var def: Dictionary = illness_defs()[id]
		if bool(def.get("chronic", false)):
			continue
		if bool(def.get("vaccine_protects", false)) and dog.has_flag(&"vaccinated"):
			continue
		pool.append(StringName(String(id)))
	if pool.is_empty():
		return &""
	var pick := pool[rng.randi_range(0, pool.size() - 1)]
	# Тяжёлые болезни — реже: чумка выпадает с вероятностью 1/4 от обычной.
	if pick == &"distemper" and rng.randf() > 0.25:
		return &"cold"
	return pick


static func start(dog: DogData, id: StringName, day: int) -> Dictionary:
	if id == &"" or dog.is_sick():
		return {}
	var def: Dictionary = illness_defs().get(String(id), {})
	dog.illness = {
		"id": String(id),
		"since": day,
		"days_left": int(def.get("days", 5)),
		"chronic": bool(def.get("chronic", false)),
	}
	return dog.illness


## Ежедневное течение болезни: ухудшение статов, выздоровление, риск смерти.
## Возвращает {recovered: bool, died: bool}.
static func tick(dog: DogData, day: int, rng: RandomNumberGenerator) -> Dictionary:
	if not dog.is_sick():
		return {}
	var def := dog.illness_def()
	if def.is_empty():
		dog.illness = {}
		return {"recovered": true}
	dog.health = clampf(dog.health + float(def.get("health", -1.0)), 0.0, 100.0)
	dog.mood = clampf(dog.mood + float(def.get("mood", -1.0)), 0.0, 100.0)
	dog.energy = clampf(dog.energy + float(def.get("energy", -2.0)), 0.0, 100.0)
	dog.stress = clampf(dog.stress + 1.0, 0.0, 100.0)

	var death_chance := float(def.get("death_chance", 0.0))
	# Ослабленная болезнью собака умирает чаще.
	if death_chance > 0.0 and dog.health < 30.0:
		death_chance *= 2.0
	if death_chance > 0.0 and rng.randf() < death_chance:
		dog.dead_day = day
		EventBus.dog_died.emit(dog.id)
		return {"died": true}

	if bool(def.get("chronic", false)):
		# Хроническая болезнь не проходит, но может уйти в ремиссию при хорошем уходе.
		if dog.health > 80.0 and rng.randf() < 0.06:
			dog.illness = {}
			return {"recovered": true}
		return {}

	dog.illness["days_left"] = int(dog.illness.get("days_left", 5)) - 1
	if int(dog.illness["days_left"]) <= 0:
		dog.illness = {}
		return {"recovered": true}
	return {}


## Лечение у ветеринара: снимает болезнь, возвращает здоровье.
static func treat(dog: DogData, day: int) -> Dictionary:
	var cost := treat_cost(dog.illness_id()) if dog.is_sick() else int(_num("costs.vet_visit", 600.0))
	if not GameState.can_afford(cost):
		return {"ok": false, "error": &"money", "cost": cost}
	var was_sick := dog.is_sick()
	GameState.add_money(-cost)
	dog.illness = {}
	dog.health = clampf(dog.health + (35.0 if was_sick else 25.0), 0.0, 100.0)
	dog.stress = clampf(dog.stress + _num("illness.treat_stress", 6.0), 0.0, 100.0)
	dog.flags["vet_day"] = day
	EventBus.dog_changed.emit(dog.id)
	return {"ok": true, "cost": cost, "was_sick": was_sick}


## Текст состояния болезни для карточки и хаба.
static func sickness_text(dog: DogData) -> String:
	if not dog.is_sick():
		return ""
	var def := dog.illness_def()
	if bool(def.get("chronic", false)):
		return title_of(dog.illness_id()) + " · " + UIStrings.t("ILLNESS_CHRONIC", "хроническая")
	return UIStrings.tf("ILLNESS_DAYS_LEFT", "%s · ещё %d дн.",
		[title_of(dog.illness_id()), maxi(1, int(dog.illness.get("days_left", 1)))])
