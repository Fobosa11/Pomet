extends Node
## GameState — состояние мира: собаки, деньги, календарь, флаги.

const START_MONEY := 12_000
const START_REPUTATION := 0
const SAVE_VERSION := 1

var dogs: Dictionary = {}          # StringName -> DogData (собаки питомника)
var external_dogs: Dictionary = {} # StringName -> DogData (предки и внешние производители)
var dog_order: Array[StringName] = []
var money: int = START_MONEY
var reputation: int = START_REPUTATION
var day: int = 1
var flags: Dictionary = {}
var litters: Array = []
var pregnancies: Array = []
var next_litter_number: int = 1
var families: Dictionary = {}
var pending_events: Array = []
var next_dog_number: int = 1
var started: bool = false
var created_at: String = ""


func new_game(p_seed: int = 0) -> void:
	dogs.clear()
	external_dogs.clear()
	dog_order.clear()
	litters.clear()
	pregnancies.clear()
	next_litter_number = 1
	families.clear()
	pending_events.clear()
	flags = {}
	money = START_MONEY
	reputation = START_REPUTATION
	day = 1
	next_dog_number = 1
	created_at = Time.get_datetime_string_from_system(true)
	var use_seed := p_seed
	if use_seed == 0:
		use_seed = int(Time.get_unix_time_from_system())
	RNGService.set_seed(use_seed)

	var breed_id: StringName = &"gsd"
	var adult_genome := GeneticsService.make_genome(RNGService.rng, _breed_base())
	# Первая собака игрока — здоровая по бёдрам: стартовый опыт не должен наказывать.
	adult_genome[GeneticsService.HD_LOCUS] = [RNGService.randf_range(0.05, 0.3), RNGService.randf_range(0.05, 0.3)]
	var stud_genome := GeneticsService.make_genome(RNGService.rng, _breed_base())
	var puppy_genome := GeneticsService.inherit(adult_genome, stud_genome, RNGService.rng)

	# Внешние предки: создают историю родословной и дают живые COI-расчёты.
	var grand_sire := _make_external(&"ext_0001", "Рейн", DogData.Sex.MALE, day - 1100)
	var grand_dam := _make_external(&"ext_0002", "Грета", DogData.Sex.FEMALE, day - 1180)
	var stud := _make_external(&"ext_0003", "Кайзер", DogData.Sex.MALE, day - 900)
	var stud_sire := _make_external(&"ext_0004", "Ондо", DogData.Sex.MALE, day - 1600)
	var stud_dam := _make_external(&"ext_0005", "Дина", DogData.Sex.FEMALE, day - 1500)
	stud_sire.dead_day = 0
	stud_dam.dead_day = 0
	stud.mother_id = stud_dam.id
	stud.father_id = stud_sire.id
	external_dogs[grand_sire.id] = grand_sire
	external_dogs[grand_dam.id] = grand_dam
	external_dogs[stud.id] = stud
	external_dogs[stud_sire.id] = stud_sire
	external_dogs[stud_dam.id] = stud_dam

	var mother := DogService.make_dog(&"dog_0001", UIStrings.t("DOG_NAME_EVA", "Ева"), DogData.Sex.FEMALE,
		breed_id, day - 420, adult_genome, grand_dam.id, grand_sire.id)
	var puppy := DogService.make_dog(&"dog_0002", UIStrings.t("DOG_NAME_BART", "Барт"), DogData.Sex.MALE,
		breed_id, day - 45, puppy_genome, mother.id, stud.id)
	puppy.bond = 40.0
	_add_dog(mother)
	_add_dog(puppy)
	mother.coi = GeneticsService.coi(mother, dog_index())
	puppy.coi = GeneticsService.coi(puppy, dog_index())
	next_dog_number = 3
	started = true
	EventBus.game_started.emit(true)


func _make_external(id: StringName, dog_name: String, sex: DogData.Sex, born: int) -> DogData:
	var genome := GeneticsService.make_genome(RNGService.rng, _breed_base())
	var dog := DogService.make_dog(id, dog_name, sex, &"gsd", born, genome)
	dog.flags["external"] = true
	return dog


func _breed_base() -> Dictionary:
	var breed := Database.breed(&"gsd")
	return breed.base_genome if breed != null else {}


## Новая игра с фиксированным сидом — для тестов.
func new_game_with_dogs(p_seed: int, dog_specs: Array) -> void:
	new_game(p_seed)
	dogs.clear()
	dog_order.clear()
	next_dog_number = 1
	for spec in dog_specs:
		var d: DogData = spec
		_add_dog(d)


func _add_dog(dog: DogData) -> void:
	dogs[dog.id] = dog
	if not dog_order.has(dog.id):
		dog_order.append(dog.id)
	EventBus.dog_born.emit(dog.id)


func get_dog(id: StringName) -> DogData:
	return dogs.get(id)


## Поиск и среди своих собак, и среди внешних предков.
func find_dog(id: StringName) -> DogData:
	if dogs.has(id):
		return dogs[id]
	return external_dogs.get(id)


## Все собаки для расчёта родословной: питомник + внешний архив.
func dog_index() -> Dictionary:
	var out := {}
	for id in external_dogs.keys():
		out[id] = external_dogs[id]
	for id in dogs.keys():
		out[id] = dogs[id]
	return out


func alive_dogs() -> Array[DogData]:
	var out: Array[DogData] = []
	for id in dog_order:
		var d: DogData = dogs.get(id)
		if d != null and d.is_alive():
			out.append(d)
	return out


func all_dogs() -> Array[DogData]:
	var out: Array[DogData] = []
	for id in dog_order:
		var d: DogData = dogs.get(id)
		if d != null:
			out.append(d)
	return out


func add_money(delta: int) -> void:
	money += delta
	EventBus.money_changed.emit(money)


func can_afford(amount: int) -> bool:
	return money >= amount


func set_reputation(value: int) -> void:
	reputation = value
	EventBus.reputation_changed.emit(reputation)


func has_flag(flag: StringName) -> bool:
	return bool(flags.get(String(flag), false))


func set_flag(flag: StringName, value: Variant = true) -> void:
	flags[String(flag)] = value


func next_dog_id() -> StringName:
	var id := StringName("dog_%04d" % next_dog_number)
	next_dog_number += 1
	return id


# ---------------------------------------------------------------- разведение
## Вязка: проверка пары, оплата, запись о беременности. Возвращает результат для UI.
func start_pregnancy(dam_id: StringName, sire_id: StringName) -> Dictionary:
	var dam := get_dog(dam_id)
	var sire := find_dog(sire_id)
	var check := BreedingService.check_pair(dam, sire, dog_index(), day, pregnancies)
	if not bool(check["ok"]):
		return {"ok": false, "check": check}
	var cost := int(check["cost"])
	if not can_afford(cost):
		return {"ok": false, "check": check, "error": &"money"}
	add_money(-cost)
	var pregnancy := BreedingService.make_pregnancy(dam, sire, day, RNGService.rng,
		float(check["coi"]), StringName(String(check["risk"])))
	pregnancies.append(pregnancy)
	EventBus.pregnancy_started.emit(dam.id)
	return {"ok": true, "check": check, "pregnancy": pregnancy, "cost": cost}


## Беременность конкретной собаки (или {}).
func pregnancy_of(dam_id: StringName) -> Dictionary:
	return BreedingService.pregnancy_for(dam_id, pregnancies, day)


func active_pregnancies() -> Array:
	var out: Array = []
	for entry in pregnancies:
		var p: Dictionary = entry
		if int(p.get("due_day", 0)) > day:
			out.append(p)
	return out


## Роды для всех, кому пора. Вызывается из TimeService после тика собак.
func process_births() -> Array:
	var events: Array = []
	var remaining: Array = []
	for entry in pregnancies:
		var pregnancy: Dictionary = entry
		if int(pregnancy.get("due_day", 0)) > day:
			remaining.append(pregnancy)
			continue
		var litter_id := "litter_%04d" % next_litter_number
		next_litter_number += 1
		var result := BreedingService.deliver(pregnancy, dog_index(), day, RNGService.rng,
			litter_id, func() -> StringName: return next_dog_id())
		if result.is_empty():
			# Родители исчезли (умерли) — беременность просто снимается.
			continue
		var litter: Dictionary = result["litter"]
		litters.append(litter)
		var puppies: Array = result["puppies"]
		for puppy in puppies:
			_add_dog(puppy)
		var index := dog_index()
		for puppy in puppies:
			puppy.coi = GeneticsService.coi(puppy, index)
		var mother := get_dog(StringName(String(litter["mother_id"])))
		if mother != null:
			mother.energy = clampf(mother.energy - BreedingService.BIRTH_ENERGY_COST, 0.0, 100.0)
			mother.health = clampf(mother.health - BreedingService.BIRTH_HEALTH_COST, 0.0, 100.0)
			mother.mood = clampf(mother.mood + BreedingService.BIRTH_MOOD_BONUS, 0.0, 100.0)
			EventBus.dog_changed.emit(mother.id)
		events.append(result)
		EventBus.litter_born.emit(StringName(litter_id))
	pregnancies = remaining
	return events


func get_litter(litter_id: String) -> Dictionary:
	for entry in litters:
		var litter: Dictionary = entry
		if String(litter.get("id", "")) == litter_id:
			return litter
	return {}


func puppies_of(litter: Dictionary) -> Array[DogData]:
	var out: Array[DogData] = []
	for puppy_id in litter.get("puppy_ids", []):
		var dog := get_dog(StringName(String(puppy_id)))
		if dog != null:
			out.append(dog)
	return out


func to_dict() -> Dictionary:
	var dog_list: Array = []
	for id in dog_order:
		var d: DogData = dogs.get(id)
		if d != null:
			dog_list.append(d.to_dict())
	return {
		"version": SAVE_VERSION,
		"created_at": created_at,
		"seed": RNGService.seed_value,
		"rng_state": RNGService.get_state(),
		"calendar": {"day": day},
		"money": money,
		"reputation": reputation,
		"next_dog_number": next_dog_number,
		"dogs": dog_list,
		"external": _external_list(),
		"litters": litters.duplicate(true),
		"pregnancies": pregnancies.duplicate(true),
		"next_litter_number": next_litter_number,
		"families": families.duplicate(true),
		"pending_events": pending_events.duplicate(true),
		"flags": flags.duplicate(true),
	}


func _external_list() -> Array:
	var out: Array = []
	for id in external_dogs.keys():
		var d: DogData = external_dogs[id]
		if d != null:
			out.append(d.to_dict())
	return out


func from_dict(data: Dictionary) -> void:
	dogs.clear()
	external_dogs.clear()
	dog_order.clear()
	created_at = String(data.get("created_at", ""))
	var seed_value := int(data.get("seed", 0))
	RNGService.set_seed(seed_value)
	if data.has("rng_state"):
		RNGService.set_state(int(data["rng_state"]))
	var cal: Dictionary = data.get("calendar", {})
	day = int(cal.get("day", 1))
	money = int(data.get("money", START_MONEY))
	reputation = int(data.get("reputation", START_REPUTATION))
	next_dog_number = int(data.get("next_dog_number", 1))
	litters = (data.get("litters", []) as Array).duplicate(true)
	pregnancies = (data.get("pregnancies", []) as Array).duplicate(true)
	next_litter_number = int(data.get("next_litter_number", 1))
	families = (data.get("families", {}) as Dictionary).duplicate(true)
	pending_events = (data.get("pending_events", []) as Array).duplicate(true)
	flags = (data.get("flags", {}) as Dictionary).duplicate(true)
	for entry in data.get("dogs", []):
		var dog := DogData.from_dict(entry)
		dogs[dog.id] = dog
		dog_order.append(dog.id)
		next_dog_number = maxi(next_dog_number, int(String(dog.id).replace("dog_", "").to_int()) + 1)
	for entry in data.get("external", []):
		var ext := DogData.from_dict(entry)
		external_dogs[ext.id] = ext
	started = true
	EventBus.game_started.emit(false)


func reset_runtime() -> void:
	dogs.clear()
	external_dogs.clear()
	dog_order.clear()
	litters.clear()
	pregnancies.clear()
	next_litter_number = 1
	families.clear()
	pending_events.clear()
	flags = {}
	money = START_MONEY
	reputation = START_REPUTATION
	day = 1
	started = false
