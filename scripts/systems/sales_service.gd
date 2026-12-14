class_name SalesService
extends RefCounted
## Продажа щенков по классам (пет / брид / шоу) и оценка их потенциала.
## Цену определяет не игрок, а качество щенка: цена честная и читаемая.

## Вес параметров в оценке класса.
const W_EXTERIOR := 0.30
const W_HEALTH := 0.22
const W_TRAITS := 0.18
const W_SKILLS := 0.14
const W_SOCIAL := 0.16

## Через сколько игровых лет после передачи щенка приходит письмо (ТЗ §4.5).
const LETTER_STAGES: Array[int] = [1, 3, 6]


## Оценка «качества» щенка 0..100 — из генетики, здоровья, характера и навыков.
static func quality(dog: DogData) -> float:
	var score := 0.0

	# Экстерьер: суставы, окрас, COI.
	var exterior := 55.0
	match GeneticsService.hd_grade(dog.genome):
		&"hd_a": exterior += 20.0
		&"hd_b": exterior += 10.0
		&"hd_c": exterior -= 12.0
		&"hd_d": exterior -= 26.0
	exterior -= clampf(dog.coi, 0.0, 0.5) * 45.0
	if String(dog.coat_id()).contains("_long") or String(dog.coat_id()).contains("_white"):
		exterior += 3.0
	score += clampf(exterior, 0.0, 100.0) * W_EXTERIOR

	# Здоровье: текущее и породные риски (DM).
	var health := clampf(dog.health, 0.0, 100.0)
	if GeneticsService.express(dog.genome, "SOD1") == "DM":
		health -= 18.0
	if dog.is_sick():
		health -= 20.0
	score += clampf(health, 0.0, 100.0) * W_HEALTH

	# Характер: уверенность и обучаемость важнее «милоты».
	var confidence := float(dog.traits.get("confidence", 0.5)) * 100.0
	var trainability := float(dog.traits.get("trainability", 0.5)) * 100.0
	var anxiety := float(dog.traits.get("anxiety", 0.2)) * 100.0
	var traits := confidence * 0.5 + trainability * 0.5 - anxiety * 0.35
	score += clampf(traits, 0.0, 100.0) * W_TRAITS

	# Навыки: среднее по выученным командам (не «сколько команд», а качество).
	var skill_sum := 0.0
	for key in dog.skills.keys():
		skill_sum += float(dog.skills[key])
	var skills := skill_sum / float(maxi(1, dog.skills.size())) if not dog.skills.is_empty() else 0.0
	score += clampf(skills, 0.0, 100.0) * W_SKILLS

	# Социализация: связь и стресс — щенок, который боится, уходит дешевле.
	var social := dog.bond - dog.stress * 0.6 + dog.mood * 0.2
	score += clampf(social, 0.0, 100.0) * W_SOCIAL

	return clampf(score, 0.0, 100.0)


## Класс: pet / breed / show. Пороги — в балансе.
static func class_of(dog: DogData) -> StringName:
	var q := quality(dog)
	var classes: Dictionary = Database.balance_value("classes", {})
	var best := &"pet"
	var best_threshold := -1
	for id in classes.keys():
		var threshold := int(classes[id].get("threshold", 0))
		if q >= float(threshold) and threshold > best_threshold:
			best = StringName(String(id))
			best_threshold = threshold
	return best


static func class_title(class_id: StringName) -> String:
	var defaults := {"pet": "Пет-класс", "breed": "Брид-класс", "show": "Шоу-класс"}
	return UIStrings.t("CLASS_" + String(class_id).to_upper(),
		defaults.get(String(class_id), String(class_id)))


## Цена щенка: цена класса + поправка за качество внутри класса (−8%…+18%).
static func price_for(dog: DogData) -> Dictionary:
	var class_id := class_of(dog)
	var classes: Dictionary = Database.balance_value("classes", {})
	var def: Dictionary = classes.get(String(class_id), {})
	var base := int(Database.balance_value(String(def.get("price_key", "income.puppy_pet")), 8000))
	var threshold := int(def.get("threshold", 0))
	var q := quality(dog)
	var span := maxf(1.0, 100.0 - float(threshold))
	var t := clampf((q - float(threshold)) / span, 0.0, 1.0)
	var price := int(round(float(base) * (0.92 + 0.26 * t)))
	# Болезнь и высокий COI режут цену — покупатель тоже смотрит документы.
	if dog.is_sick():
		price = int(round(float(price) * 0.72))
	if dog.coi >= 0.25:
		price = int(round(float(price) * 0.8))
	return {
		"class": class_id,
		"price": maxi(price, 1200),
		"quality": q,
		"reputation": int(def.get("reputation", 1)),
	}


## Одобренные семьи: только те, кто совместим с щенком достаточно хорошо.
static func eligible_families(dog: DogData) -> Array:
	var out: Array = []
	for id in Database.families.keys():
		var family: FamilyTemplate = Database.families[id]
		var score := MatchingService.score(dog, family)
		out.append({
			"family": family,
			"percent": int(score["percent"]),
			"ok": bool(MatchingService.match(dog, family)["ok"]),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["percent"]) > int(b["percent"]))
	return out


## Продать щенка. family_id необязателен: без него — покупатель «с улицы».
## Возвращает {ok, price, class, reputation, error}.
static func sell(dog: DogData, family_id: StringName = &"") -> Dictionary:
	if dog == null or not dog.is_alive():
		return {"ok": false, "error": &"dog"}
	if dog.stage(GameState.day) == DogData.Stage.PUPPY and dog.age_days(GameState.day) < 42:
		return {"ok": false, "error": &"too_young"}
	var offer := price_for(dog)
	var family: FamilyTemplate = null
	if family_id != &"":
		family = Database.families.get(family_id)
		if family == null:
			return {"ok": false, "error": &"unknown_family"}
		var match_result := MatchingService.match(dog, family)
		if not bool(match_result["ok"]):
			return {"ok": false, "error": &"poor_match", "percent": int(match_result["percent"])}
	else:
		# Без семьи цена ниже: нет отбора, покупатель торгуется.
		offer["price"] = int(round(float(offer["price"]) * 0.85))
		offer["reputation"] = 0

	var price := int(offer["price"])
	GameState.add_money(price)
	var rep := int(offer["reputation"])
	if rep > 0:
		GameState.set_reputation(GameState.reputation + rep)
	dog.dead_day = GameState.day
	dog.flags["sold"] = true
	dog.flags["sold_day"] = GameState.day
	if family_id != &"":
		dog.flags["family_id"] = String(family_id)
		GameState.family_matches[String(dog.id)] = family_id
	# ТЗ §4.5: письма приходят через 1, 3 и 6 игровых лет — это главный
	# источник эмоций в поздней игре, поэтому три весточки, а не одна.
	for stage in LETTER_STAGES:
		GameState.letters.append({
			"id": "letter_%04d" % (GameState.letters.size() + 1),
			"dog_id": String(dog.id),
			"family_id": String(family_id),
			"title": "letter_family",
			"stage": stage,
			"due_day": GameState.day + stage * Calendar.DAYS_PER_YEAR,
			"read": false,
		})
	EventBus.dog_changed.emit(dog.id)
	return {
		"ok": true,
		"price": price,
		"class": offer["class"],
		"quality": offer["quality"],
		"reputation": rep,
		"family": family_id,
	}
