class_name BreedingService
extends RefCounted
## Разведение (ТЗ §4.3): проверка пары, прогноз помёта, вязка, роды.
## Все броски — через переданный RNGService.rng; числа — из data/balance/economy.json.

const PREGNANCY_DAYS_FALLBACK := 63
const MIN_HEALTH_FALLBACK := 60
const LITTER_MIN_FALLBACK := 4
const LITTER_MAX_FALLBACK := 9
const BIRTH_RISK_FALLBACK := 0.08
const BIRTH_RISK_MULT_FALLBACK := 2.0

## После родов мать устаёт и теряет немного здоровья (значения подобраны для M2).
const BIRTH_ENERGY_COST := 20.0
const BIRTH_HEALTH_COST := 3.0
const BIRTH_MOOD_BONUS := 8.0
## Здоровье «слабого» щенка при осложнённых родах.
const WEAK_PUPPY_HEALTH := 55.0


static func _num(path: String, fallback: float) -> float:
	return float(Database.balance_value(path, fallback))


static func pregnancy_days() -> int:
	return int(_num("genetics.pregnancy_days", PREGNANCY_DAYS_FALLBACK))


static func min_health() -> float:
	return _num("genetics.min_health", MIN_HEALTH_FALLBACK)


static func litter_min() -> int:
	return int(_num("genetics.litter_min", LITTER_MIN_FALLBACK))


static func litter_max() -> int:
	return int(_num("genetics.litter_max", LITTER_MAX_FALLBACK))


## Стоимость вязки: свой кобель — минимум, внешний производитель — премиум.
static func mating_cost(sire: DogData) -> int:
	var base := int(_num("costs.breeding_min", 3000))
	var premium := int(_num("costs.breeding_max", 8000))
	if sire != null and sire.has_flag(&"external"):
		return premium
	return base


## COI будущего щенка: считаем по родословной, как для настоящей собаки.
static func forecast_coi(dam: DogData, sire: DogData, index: Dictionary, day: int) -> float:
	if dam == null or sire == null:
		return 0.0
	var child := DogData.new()
	child.id = &"__forecast__"
	child.mother_id = dam.id
	child.father_id = sire.id
	child.born_day = day
	var by_id := index.duplicate()
	by_id[child.id] = child
	return GeneticsService.coi(child, by_id)


## Размер помёта: база 4–9, инбредная депрессия уменьшает верхнюю границу (§6.5).
static func litter_forecast(coi: float) -> Dictionary:
	var lo := litter_min()
	var hi := litter_max()
	if coi >= _num("genetics.coi_severe", 0.25):
		hi = maxi(lo, hi - 1)
	elif coi >= _num("genetics.coi_warn", 0.1):
		hi = maxi(lo, maxi(lo, int(floor(float(hi) * 0.95))))
	return {"min": lo, "max": hi}


static func is_pregnant(dam_id: StringName, pregnancies: Array, day: int) -> bool:
	for entry in pregnancies:
		var p: Dictionary = entry
		if StringName(String(p.get("mother_id", ""))) == dam_id and int(p.get("due_day", 0)) > day:
			return true
	return false


static func pregnancy_for(dam_id: StringName, pregnancies: Array, day: int) -> Dictionary:
	for entry in pregnancies:
		var p: Dictionary = entry
		if StringName(String(p.get("mother_id", ""))) == dam_id and int(p.get("due_day", 0)) > day:
			return p
	return {}


## Полная проверка пары: причины отказа + предупреждения + прогноз.
static func check_pair(dam: DogData, sire: DogData, index: Dictionary, day: int,
		pregnancies: Array = []) -> Dictionary:
	var result := {
		"ok": true,
		"reasons": [] as Array[StringName],
		"warnings": [] as Array[StringName],
		"coi": 0.0,
		"risk": &"ok",
		"cost": 0,
		"litter_min": litter_min(),
		"litter_max": litter_max(),
	}
	if dam == null or sire == null:
		result["ok"] = false
		(result["reasons"] as Array).append(&"missing")
		return result
	if dam.id == sire.id:
		result["ok"] = false
		(result["reasons"] as Array).append(&"same_dog")
	if not dam.is_female():
		result["ok"] = false
		(result["reasons"] as Array).append(&"dam_not_female")
	if sire.is_female():
		result["ok"] = false
		(result["reasons"] as Array).append(&"sire_not_male")
	if dam.stage(day) != DogData.Stage.ADULT:
		result["ok"] = false
		(result["reasons"] as Array).append(&"dam_not_adult")
	if sire.stage(day) != DogData.Stage.ADULT:
		result["ok"] = false
		(result["reasons"] as Array).append(&"sire_not_adult")
	if dam.health < min_health():
		result["ok"] = false
		(result["reasons"] as Array).append(&"dam_health")
	if sire.health < min_health():
		result["ok"] = false
		(result["reasons"] as Array).append(&"sire_health")
	if is_pregnant(dam.id, pregnancies, day):
		result["ok"] = false
		(result["reasons"] as Array).append(&"dam_pregnant")

	var coi := forecast_coi(dam, sire, index, day)
	var risk := GeneticsService.pair_risk(coi)
	result["coi"] = coi
	result["risk"] = risk
	if risk == &"blocked":
		result["ok"] = false
		(result["reasons"] as Array).append(&"coi_block")
	elif risk != &"ok":
		(result["warnings"] as Array).append(risk)

	var forecast := litter_forecast(coi)
	result["litter_min"] = forecast["min"]
	result["litter_max"] = forecast["max"]
	result["cost"] = mating_cost(sire)
	return result


## Запись о беременности. Размер помёта фиксируется при вязке.
static func make_pregnancy(dam: DogData, sire: DogData, day: int,
		rng: RandomNumberGenerator, coi: float, risk: StringName) -> Dictionary:
	var forecast := litter_forecast(coi)
	var size := rng.randi_range(int(forecast["min"]), int(forecast["max"]))
	return {
		"mother_id": String(dam.id),
		"father_id": String(sire.id),
		"conceived_day": day,
		"due_day": day + pregnancy_days(),
		"litter_size": size,
		"coi": coi,
		"risk": String(risk),
	}


## Вероятность осложнений: база × инбридинг (×2 при COI ≥ 0.25) × слабое здоровье матери.
static func birth_risk(coi: float, mother: DogData) -> float:
	var risk := _num("genetics.birth_risk", BIRTH_RISK_FALLBACK)
	if coi >= _num("genetics.coi_severe", 0.25):
		risk *= _num("genetics.birth_risk_multiplier", BIRTH_RISK_MULT_FALLBACK)
	if mother != null and mother.health < 70.0:
		risk *= 1.5
	return clampf(risk, 0.0, 0.6)


## Роды: исход (все живы / слабый щенок / потеря) и щенки.
## id_allocator возвращает новый StringName — нумерация остаётся в GameState.
static func deliver(pregnancy: Dictionary, index: Dictionary, day: int,
		rng: RandomNumberGenerator, litter_id: String,
		id_allocator: Callable) -> Dictionary:
	var mother: DogData = index.get(StringName(String(pregnancy.get("mother_id", ""))))
	var father: DogData = index.get(StringName(String(pregnancy.get("father_id", ""))))
	if mother == null or father == null:
		return {}

	var planned := int(pregnancy.get("litter_size", litter_min()))
	var coi := float(pregnancy.get("coi", 0.0))
	var risk := birth_risk(coi, mother)
	var roll := rng.randf()
	var outcome := "all"
	var born := planned
	var lost := 0
	var weak := false
	if roll < risk * 0.4:
		outcome = "lost"
		lost = 1
		born = maxi(0, planned - 1)
	elif roll < risk:
		outcome = "weak"
		weak = true

	var puppies: Array[DogData] = []
	var puppy_ids: Array = []
	for i in range(born):
		var genome := GeneticsService.inherit(mother.genome, father.genome, rng)
		var sex: DogData.Sex = DogData.Sex.FEMALE if rng.randi_range(0, 1) == 0 else DogData.Sex.MALE
		var puppy_id: StringName = id_allocator.call()
		var puppy := DogService.make_dog(
			puppy_id,
			UIStrings.tf("PUPPY_NAME", "Щенок %d", [i + 1]),
			sex, mother.breed_id, day, genome, mother.id, father.id)
		puppy.traits = DogService.make_traits(genome, mother, father)
		if weak and i == 0:
			puppy.health = WEAK_PUPPY_HEALTH
			puppy.set_flag(&"weak")
		puppies.append(puppy)
		puppy_ids.append(String(puppy.id))

	return {
		"litter": {
			"id": litter_id,
			"mother_id": String(mother.id),
			"father_id": String(father.id),
			"born_day": day,
			"planned": planned,
			"born": born,
			"lost": lost,
			"outcome": outcome,
			"coi": coi,
			"puppy_ids": puppy_ids,
		},
		"puppies": puppies,
	}
