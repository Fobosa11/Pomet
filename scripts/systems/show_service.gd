class_name ShowService
extends RefCounted
## Выставки: оценка экстерьера, подготовки и исполнения.
## Мини-игра без провала: три «круга», в каждом игрок жмёт в нужный момент.
## Плохое исполнение снижает оценку, но не отменяет выступление (ТЗ §4.8).


static func _num(path: String, fallback: float) -> float:
	return float(Database.balance_value(path, fallback))


static func entry_cost() -> int:
	return int(_num("costs.show_entry", 1000.0))


static func rounds() -> int:
	return int(_num("show.rounds", 3))


static func min_skill() -> int:
	return int(_num("show.min_skill", 15.0))


## Экстерьер 0..100: здоровье суставов, редкость окраса, COI, титулы.
static func exterior_score(dog: DogData) -> float:
	var score := 55.0
	match GeneticsService.hd_grade(dog.genome):
		&"hd_a": score += 22.0
		&"hd_b": score += 12.0
		&"hd_c": score -= 10.0
		&"hd_d": score -= 24.0
	var coat := String(dog.coat_id())
	if coat.contains("_long") or coat.contains("_white"):
		score += 4.0
	if coat.begins_with("sable"):
		score += 3.0
	# Инбредность — минус к экстерьеру.
	score -= clampf(dog.coi, 0.0, 0.5) * 40.0
	# Здоровье и упитанность видны в ринге.
	if dog.health < 60.0:
		score -= (60.0 - dog.health) * 0.35
	if dog.mood < 40.0:
		score -= (40.0 - dog.mood) * 0.25
	score += 6.0 if dog.has_flag(&"champion") else 0.0
	return clampf(score, 5.0, 100.0)


## Подготовка 0..100: средний навык по трём лучшим командам, минус стресс.
static func prep_score(dog: DogData) -> float:
	var values: Array[float] = []
	for key in dog.skills.keys():
		values.append(float(dog.skills[key]))
	values.sort()
	values.reverse()
	var top: Array[float] = []
	for i in range(mini(3, values.size())):
		top.append(values[i])
	var base := 0.0
	for v in top:
		base += v
	base = base / 3.0 if not top.is_empty() else 0.0
	base -= dog.stress * 0.25
	return clampf(base, 0.0, 100.0)


## Готовность к выставке: причины отказа для UI.
static func readiness(dog: DogData) -> Dictionary:
	var reasons: Array[StringName] = []
	if dog == null or not dog.is_alive():
		return {"ok": false, "reasons": [&"dog"] as Array[StringName]}
	if dog.stage(GameState.day) == DogData.Stage.PUPPY:
		reasons.append(&"puppy")
	if dog.is_sick():
		reasons.append(&"sick")
	var best := 0
	for key in dog.skills.keys():
		best = maxi(best, int(float(dog.skills[key])))
	if best < min_skill():
		reasons.append(&"untrained")
	if GameState.alive_dogs().size() > 1 and dog.energy < 25.0:
		reasons.append(&"tired")
	return {
		"ok": reasons.is_empty(),
		"reasons": reasons,
		"exterior": exterior_score(dog),
		"prep": prep_score(dog),
		"cost": entry_cost(),
	}


## Исполнение 0..100 по точности нажатий: 0 — мимо, 1 — в центр окна.
static func execution_score(timings: Array, rng: RandomNumberGenerator) -> float:
	var window := _num("show.window", 0.20)
	var total := 0.0
	var count := 0
	for raw in timings:
		var accuracy := 1.0 - clampf(absf(float(raw)), 0.0, 1.0) / window
		total += clampf(accuracy, 0.0, 1.0)
		count += 1
	# Недобор кругов закрываем средним — экран не должен наказывать за пропуск.
	while count < rounds():
		total += rng.randf_range(0.25, 0.55)
		count += 1
	return clampf((total / float(maxi(1, count))) * 100.0, 0.0, 100.0)


static func total_score(dog: DogData, execution: float) -> float:
	var w_ext := _num("show.exterior_weight", 0.5)
	var w_prep := _num("show.prep_weight", 0.3)
	var w_exec := _num("show.execution_weight", 0.2)
	return clampf(exterior_score(dog) * w_ext + prep_score(dog) * w_prep + execution * w_exec,
		0.0, 100.0)


## Титул по итоговой оценке.
static func title_for(total: float) -> StringName:
	if total >= _num("show.title_champion", 0.85) * 100.0:
		return &"champion"
	if total >= _num("show.title_excellent", 0.74) * 100.0:
		return &"excellent"
	if total >= _num("show.title_good", 0.56) * 100.0:
		return &"good"
	return &"participant"


static func prize_for(total: float) -> int:
	var lo := int(_num("income.show_prize_min", 2000.0))
	var hi := int(_num("income.show_prize_max", 15000.0))
	# Приз платится только за призовое место; ниже «хорошо» — только опыт.
	if total < _num("show.title_good", 0.56) * 100.0:
		return 0
	var t := clampf((total - 56.0) / 40.0, 0.0, 1.0)
	return lo + int(round(float(hi - lo) * t))


static func reputation_for(title: StringName) -> int:
	match title:
		&"champion": return 8
		&"excellent": return 5
		&"good": return 2
		_: return 0


## Провести показ: списать взнос, посчитать оценку, выдать приз, репутацию и титул.
static func run(dog: DogData, timings: Array, day: int) -> Dictionary:
	var ready := readiness(dog)
	if not bool(ready["ok"]):
		return {"ok": false, "reasons": ready["reasons"]}
	var cost := entry_cost()
	if not GameState.can_afford(cost):
		return {"ok": false, "error": &"money", "cost": cost}
	GameState.add_money(-cost)
	var execution := execution_score(timings, RNGService.rng)
	var total := total_score(dog, execution)
	var title := title_for(total)
	var prize := prize_for(total)
	var rep := reputation_for(title)
	if prize > 0:
		GameState.add_money(prize)
	if rep > 0:
		GameState.set_reputation(GameState.reputation + rep)
	dog.add_title(title)
	if title == &"champion":
		dog.set_flag(&"champion", true)
	dog.energy = clampf(dog.energy - 20.0, 0.0, 100.0)
	dog.stress = clampf(dog.stress + 8.0, 0.0, 100.0)
	dog.mood = clampf(dog.mood + (8.0 if prize > 0 else -3.0), 0.0, 100.0)
	dog.flags["show_day"] = day
	EventBus.dog_changed.emit(dog.id)
	return {
		"ok": true,
		"cost": cost,
		"execution": execution,
		"exterior": exterior_score(dog),
		"prep": prep_score(dog),
		"total": total,
		"title": title,
		"prize": prize,
		"reputation": rep,
	}


static func title_text(title: StringName) -> String:
	var defaults := {
		"champion": "Чемпион",
		"excellent": "Отлично",
		"good": "Хорошо",
		"participant": "Участник",
	}
	return UIStrings.t("SHOW_TITLE_" + String(title).to_upper(),
		defaults.get(String(title), String(title)))
