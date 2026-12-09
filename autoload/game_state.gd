extends Node
## GameState — состояние мира: собаки, деньги, календарь, флаги.

const START_MONEY := 12_000
const START_REPUTATION := 0
const SAVE_VERSION := 1

var dogs: Dictionary = {}          # StringName -> DogData
var dog_order: Array[StringName] = []
var money: int = START_MONEY
var reputation: int = START_REPUTATION
var day: int = 1
var flags: Dictionary = {}
var litters: Array = []
var families: Dictionary = {}
var pending_events: Array = []
var next_dog_number: int = 1
var started: bool = false
var created_at: String = ""


func new_game(p_seed: int = 0) -> void:
	dogs.clear()
	dog_order.clear()
	litters.clear()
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

	var mother := DogService.make_dog(&"dog_0001", UIStrings.t("DOG_NAME_EVA", "Ева"), DogData.Sex.FEMALE,
		breed_id, day - 420, adult_genome)
	mother.coi = 0.0
	var puppy := DogService.make_dog(&"dog_0002", UIStrings.t("DOG_NAME_BART", "Барт"), DogData.Sex.MALE,
		breed_id, day - 45, puppy_genome, mother.id, &"")
	puppy.bond = 40.0
	_add_dog(mother)
	_add_dog(puppy)
	next_dog_number = 3
	started = true
	EventBus.game_started.emit(true)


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
		"litters": litters.duplicate(true),
		"families": families.duplicate(true),
		"pending_events": pending_events.duplicate(true),
		"flags": flags.duplicate(true),
	}


func from_dict(data: Dictionary) -> void:
	dogs.clear()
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
	families = (data.get("families", {}) as Dictionary).duplicate(true)
	pending_events = (data.get("pending_events", []) as Array).duplicate(true)
	flags = (data.get("flags", {}) as Dictionary).duplicate(true)
	for entry in data.get("dogs", []):
		var dog := DogData.from_dict(entry)
		dogs[dog.id] = dog
		dog_order.append(dog.id)
		next_dog_number = maxi(next_dog_number, int(String(dog.id).replace("dog_", "").to_int()) + 1)
	started = true
	EventBus.game_started.emit(false)


func reset_runtime() -> void:
	dogs.clear()
	dog_order.clear()
	litters.clear()
	families.clear()
	pending_events.clear()
	flags = {}
	money = START_MONEY
	reputation = START_REPUTATION
	day = 1
	started = false
