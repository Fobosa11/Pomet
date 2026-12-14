extends Node
## GameState — состояние мира: собаки, деньги, календарь, флаги.

const START_MONEY := 12_000
const START_REPUTATION := 0
const SAVE_VERSION := 2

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
var inventory: Dictionary = {}
var food_days: int = 14
var family_matches: Dictionary = {}
var letters: Array = []
var scheduled_events: Array = []
## Когда каждое событие выпадало в последний раз: id -> день. Нужно для кулдауна.
var event_last_day: Dictionary = {}
## День последнего крупного события — не чаще раза в N дней (ТЗ §4.7).
var last_major_day: int = -999
var tutorial_step: int = 0
var training_history: Dictionary = {}
## Очки действий на сегодня и сколько уже потрачено (для убывающего эффекта).
var action_points: int = 6
var actions_used: int = 0
## Сводка последнего дня для хаба: [{kind, dog_id, text}].
var day_report: Array = []
## Купленные расширения вольеров (сверх стартовых мест).
var kennel_upgrades: int = 0
## Активные платные курсы дрессировки: [{id, dog_name, progress, created_day, reward}].
var contracts: Array = []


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
	inventory.clear()
	family_matches.clear()
	letters.clear()
	scheduled_events.clear()
	training_history.clear()
	day_report.clear()
	kennel_upgrades = 0
	contracts.clear()
	money = START_MONEY
	reputation = START_REPUTATION
	day = 1
	next_dog_number = 1
	next_litter_number = 1
	food_days = int(Database.balance_value("start.food_days", 14))
	tutorial_step = 0
	action_points = CareService.action_points_max()
	actions_used = 0
	next_dog_number = 1
	created_at = Time.get_datetime_string_from_system(true)
	var use_seed := p_seed
	if use_seed == 0:
		use_seed = int(Time.get_unix_time_from_system())
	RNGService.set_seed(use_seed)

	var breed_id: StringName = &"gsd"
	var adult_genome := GeneticsService.make_genome(RNGService.rng, _breed_base(), _coat_pool())
	# Первая собака игрока — здоровая по бёдрам: стартовый опыт не должен наказывать.
	adult_genome[GeneticsService.HD_LOCUS] = [RNGService.randf_range(0.05, 0.3), RNGService.randf_range(0.05, 0.3)]
	var stud_genome := GeneticsService.make_genome(RNGService.rng, _breed_base(), _coat_pool())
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
	var genome := GeneticsService.make_genome(RNGService.rng, _breed_base(), _coat_pool())
	var dog := DogService.make_dog(id, dog_name, sex, &"gsd", born, genome)
	dog.flags["external"] = true
	return dog


func _breed_base() -> Dictionary:
	var breed := Database.breed(&"gsd")
	return breed.base_genome if breed != null else {}


## Разрешённые породой окрасы — из них выбирается фенотип новой собаки.
func _coat_pool() -> Array:
	var breed := Database.breed(&"gsd")
	if breed == null or breed.coat_palettes.is_empty():
		return []
	return breed.coat_palettes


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
	# Долг не может уйти ниже предела: игра не блокируется, но и не даёт
	# уходить в бесконечный минус (ТЗ §8.4).
	if money < debt_floor():
		money = debt_floor()
	EventBus.money_changed.emit(delta)


## Предел долга из баланса (по умолчанию −3000).
func debt_floor() -> int:
	return int(Database.balance_value("rules.debt_floor", -3000))


func in_debt() -> bool:
	return money < 0


func advance_tutorial(max_step: int = 6) -> void:
	tutorial_step = clampi(tutorial_step + 1, 0, max_step)


func can_afford(amount: int) -> bool:
	# Покупка разрешена, пока баланс после неё не уйдёт ниже предела долга.
	return money - amount >= debt_floor()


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


# ---------------------------------------------------------------- M3 экономика
func item_count(item_id: StringName) -> int:
	return int(inventory.get(String(item_id), 0))


## Продажа снаряжения из запаса: возвращает половину цены (ТЗ §8.4 —
## выход из долга без блокировки игры).
func sell_item(item_id: StringName, count: int = 1) -> Dictionary:
	if count <= 0 or item_count(item_id) < count:
		return {"ok": false, "error": &"count"}
	var item: ItemDef = Database.items.get(item_id)
	if item == null:
		return {"ok": false, "error": &"unknown_item"}
	var price := int(round(float(item.price) * 0.5)) * count
	inventory[String(item_id)] = item_count(item_id) - count
	add_money(price)
	return {"ok": true, "price": price, "left": item_count(item_id)}


func add_item(item_id: StringName, count: int = 1) -> void:
	inventory[String(item_id)] = maxi(0, item_count(item_id) + count)


func buy_item(item_id: StringName) -> Dictionary:
	var item: ItemDef = Database.items.get(item_id)
	if item == null:
		return {"ok": false, "error": &"unknown_item"}
	var price := int(item.price)
	if not can_afford(price):
		return {"ok": false, "error": &"money"}
	if item.effect == &"kennel_slot":
		if kennel_upgrades >= (Database.balance_value("costs.kennel_upgrade", []) as Array).size():
			return {"ok": false, "error": &"max"}
		add_money(-price)
		kennel_upgrades += 1
		EventBus.event_triggered.emit(item_id)
		return {"ok": true, "item": item, "cost": price, "slots": kennel_slots()}
	add_money(-price)
	add_item(item_id)
	EventBus.event_triggered.emit(item_id)
	return {"ok": true, "item": item, "cost": price}


## Использовать расходник из инвентаря на собаке.
func use_item(dog_id: StringName, item_id: StringName) -> Dictionary:
	var item: ItemDef = Database.items.get(item_id)
	var dog := get_dog(dog_id)
	if item == null or dog == null or not dog.is_alive():
		return {"ok": false, "error": &"item_or_dog"}
	if item_count(item_id) <= 0:
		return {"ok": false, "error": &"empty"}
	var applied := {}
	match item.effect:
		&"treat":
			dog.mood = clampf(dog.mood + 10.0, 0.0, 100.0)
			dog.bond = clampf(dog.bond + 4.0, 0.0, 100.0)
			dog.energy = clampf(dog.energy + 5.0, 0.0, 100.0)
			applied = {"mood": 10.0, "bond": 4.0, "energy": 5.0}
		&"care":
			dog.stress = clampf(dog.stress - 10.0, 0.0, 100.0)
			dog.health = clampf(dog.health + 4.0, 0.0, 100.0)
			applied = {"stress": -10.0, "health": 4.0}
		&"vitamins":
			dog.health = clampf(dog.health + 8.0, 0.0, 100.0)
			dog.flags["vitamins_until"] = day + 7
			applied = {"health": 8.0}
		_:
			return {"ok": false, "error": &"not_usable"}
	add_item(item_id, -1)
	EventBus.dog_changed.emit(dog.id)
	return {"ok": true, "item": item, "applied": applied}


func buy_food(days: int = 7) -> Dictionary:
	# Запас корма покупается на весь питомник: чем больше собак, тем дороже неделя.
	var cost := int(Database.balance_value("costs.food_per_dog_day", 40)) \
		* days * maxi(1, alive_dogs().size())
	if not can_afford(cost):
		return {"ok": false, "error": &"money", "cost": cost}
	add_money(-cost)
	food_days += days
	return {"ok": true, "cost": cost, "days": food_days}


## Цена недели корма без покупки — для подписи на кнопке.
func food_price(days: int = 7) -> int:
	return int(Database.balance_value("costs.food_per_dog_day", 40)) * days * maxi(1, alive_dogs().size())


func feed_dog(dog_id: StringName) -> Dictionary:
	var dog := get_dog(dog_id)
	if dog == null or not dog.is_alive():
		return {"ok": false, "error": &"dog"}
	if item_count(&"item_puppy_kit") > 0 and dog.stage(day) == DogData.Stage.PUPPY:
		inventory["item_puppy_kit"] -= 1
	if food_days <= 0:
		return {"ok": false, "error": &"food"}
	food_days -= 1
	dog.energy = clampf(dog.energy + 18.0, 0.0, 100.0)
	dog.mood = clampf(dog.mood + 4.0, 0.0, 100.0)
	dog.health = clampf(dog.health + 1.0, 0.0, 100.0)
	dog.bond = clampf(dog.bond + 2.0, 0.0, 100.0)
	EventBus.dog_changed.emit(dog.id)
	return {"ok": true}


func vet_visit(dog_id: StringName) -> Dictionary:
	var dog := get_dog(dog_id)
	if dog == null or not dog.is_alive():
		return {"ok": false, "error": &"dog"}
	var result := HealthService.treat(dog, day)
	if bool(result["ok"]):
		advance_tutorial(6)
	return result


func vaccinate(dog_id: StringName) -> Dictionary:
	var dog := get_dog(dog_id)
	if dog == null or not dog.is_alive():
		return {"ok": false, "error": &"dog"}
	var cost := int(Database.balance_value("costs.vaccination", 900))
	if not can_afford(cost):
		return {"ok": false, "error": &"money"}
	add_money(-cost)
	dog.flags["vaccinated"] = true
	dog.flags["vaccination_day"] = day
	dog.health = clampf(dog.health + 8.0, 0.0, 100.0)
	EventBus.dog_changed.emit(dog.id)
	return {"ok": true, "cost": cost}


func train_command(dog_id: StringName, command_id: StringName, method: StringName = &"reward") -> Dictionary:
	var dog := get_dog(dog_id)
	var command: CommandDef = Database.commands.get(command_id)
	if dog == null or command == null:
		return {"ok": false, "error": &"dog_or_command"}
	var result := TrainingService.train(dog, command, method, day)
	if bool(result["ok"]):
		var history: Dictionary = training_history.get(String(dog_id), {})
		history[String(command_id)] = int(result["skill"])
		training_history[String(dog_id)] = history
		advance_tutorial(6)
		EventBus.dog_changed.emit(dog.id)
	return result


# ---------------------------------------------------------------- M4 семьи и события
func match_family(dog_id: StringName, family_id: StringName) -> Dictionary:
	var dog := get_dog(dog_id)
	var family: FamilyTemplate = Database.families.get(family_id)
	if dog == null or family == null:
		return {"ok": false, "error": &"dog_or_family"}
	var result := MatchingService.match(dog, family)
	if bool(result["ok"]):
		family_matches[String(dog_id)] = family_id
		dog.family_id = family_id
		EventBus.reputation_changed.emit(reputation)
	return result


## Передача щенка семье. Деньги начисляет SalesService — цена зависит от класса.
func place_dog(dog_id: StringName, family_id: StringName) -> Dictionary:
	return sell_puppy(dog_id, family_id)


func process_daily_events() -> Array:
	var triggered: Array = []
	for entry in scheduled_events.duplicate():
		var ev: Dictionary = entry
		if int(ev.get("due_day", 0)) == day:
			triggered.append(ev)
	pending_events = triggered.duplicate(true)
	if triggered.is_empty():
		var event_result := EventService.roll(day, scheduled_events)
		if not event_result.is_empty():
			triggered.append(event_result)
			pending_events.append(event_result)
	for ev in triggered:
		EventService.apply(ev, self)
		_remember_event(StringName(String(ev.get("id", ""))))
		EventBus.event_triggered.emit(StringName(String(ev.get("id", ""))))
	return triggered


## Запоминаем день события: по нему работает кулдаун и лимит крупных событий.
func _remember_event(event_id: StringName) -> void:
	if event_id == &"":
		return
	event_last_day[String(event_id)] = day
	var ev: EventDef = Database.events.get(event_id)
	if ev != null and ev.major:
		last_major_day = day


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
		"inventory": inventory.duplicate(true),
		"food_days": food_days,
		"family_matches": family_matches.duplicate(true),
		"letters": letters.duplicate(true),
		"scheduled_events": scheduled_events.duplicate(true),
		"event_last_day": event_last_day.duplicate(true),
		"last_major_day": last_major_day,
		"tutorial_step": tutorial_step,
		"training_history": training_history.duplicate(true),
		"action_points": action_points,
		"actions_used": actions_used,
		"day_report": day_report.duplicate(true),
		"kennel_upgrades": kennel_upgrades,
		"contracts": contracts.duplicate(true),
	}


## Сброс дневных очков действий. Вызывается TimeService после тика.
func reset_day_actions() -> void:
	action_points = CareService.action_points_max()
	actions_used = 0


# ---------------------------------------------------------------- уход и продажи
func care_action(dog_id: StringName, action: StringName) -> Dictionary:
	var dog := get_dog(dog_id)
	if dog == null:
		return {"ok": false, "error": &"dog"}
	var result := CareService.perform(dog, action, action_points, actions_used)
	if bool(result["ok"]):
		action_points = maxi(0, action_points - 1)
		actions_used += 1
		advance_tutorial(6)
		EventBus.dog_changed.emit(dog.id)
	return result


## Доступность действия для UI: {ok, error}.
func care_available(dog_id: StringName, action: StringName) -> bool:
	var dog := get_dog(dog_id)
	if dog == null:
		return false
	return bool(CareService.can_do(dog, action, action_points)["ok"])


func show_dog(dog_id: StringName, timings: Array = []) -> Dictionary:
	var dog := get_dog(dog_id)
	if dog == null:
		return {"ok": false, "error": &"dog"}
	var result := ShowService.run(dog, timings, day)
	if bool(result["ok"]):
		advance_tutorial(6)
		if day_report.size() < 40:
			day_report.append({
				"kind": "show",
				"dog_id": String(dog.id),
				"text": ShowService.title_text(StringName(String(result["title"]))),
			})
	return result


func sell_puppy(dog_id: StringName, family_id: StringName = &"") -> Dictionary:
	var dog := get_dog(dog_id)
	if dog == null:
		return {"ok": false, "error": &"dog"}
	var result := SalesService.sell(dog, family_id)
	if bool(result["ok"]):
		advance_tutorial(6)
		day_report.append({
			"kind": "sale",
			"dog_id": String(dog_id),
			"text": "%d" % int(result["price"]),
		})
	return result


## Одно занятие по платному курсу (делегирует ContractService).
func contract_step(index: int) -> Dictionary:
	return ContractService.train_step(index)


## Мест в питомнике: стартовые + купленные расширения.
func kennel_slots() -> int:
	return int(Database.balance_value("start.kennel_slots", 4)) + kennel_upgrades


func kennel_slots_max() -> int:
	var tiers: Array = Database.balance_value("costs.kennel_upgrade", [])
	return int(Database.balance_value("start.kennel_slots", 4)) + tiers.size()


func kennel_upgrade_cost() -> int:
	var tiers: Array = Database.balance_value("costs.kennel_upgrade", [])
	if kennel_upgrades >= tiers.size():
		return -1
	return int(tiers[kennel_upgrades])


func kennel_full() -> bool:
	return alive_dogs().size() >= kennel_slots()


func upgrade_kennel() -> Dictionary:
	var cost := kennel_upgrade_cost()
	if cost < 0:
		return {"ok": false, "error": &"max"}
	if not can_afford(cost):
		return {"ok": false, "error": &"money", "cost": cost}
	add_money(-cost)
	kennel_upgrades += 1
	return {"ok": true, "cost": cost, "slots": kennel_slots()}


## Сводка дня «что случилось» для хаба.
func report_of(kind: String) -> Array:
	var out: Array = []
	for entry in day_report:
		var record: Dictionary = entry
		if String(record.get("kind", "")) == kind:
			out.append(record)
	return out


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
	inventory = (data.get("inventory", {}) as Dictionary).duplicate(true)
	food_days = int(data.get("food_days", int(Database.balance_value("start.food_days", 14))))
	family_matches = (data.get("family_matches", {}) as Dictionary).duplicate(true)
	letters = (data.get("letters", []) as Array).duplicate(true)
	scheduled_events = (data.get("scheduled_events", []) as Array).duplicate(true)
	event_last_day = (data.get("event_last_day", {}) as Dictionary).duplicate(true)
	last_major_day = int(data.get("last_major_day", -999))
	tutorial_step = int(data.get("tutorial_step", 0))
	training_history = (data.get("training_history", {}) as Dictionary).duplicate(true)
	action_points = int(data.get("action_points", CareService.action_points_max()))
	actions_used = int(data.get("actions_used", 0))
	day_report = (data.get("day_report", []) as Array).duplicate(true)
	kennel_upgrades = int(data.get("kennel_upgrades", 0))
	contracts = (data.get("contracts", []) as Array).duplicate(true)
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
	inventory.clear()
	family_matches.clear()
	letters.clear()
	scheduled_events.clear()
	training_history.clear()
	day_report.clear()
	kennel_upgrades = 0
	contracts.clear()
	event_last_day.clear()
	last_major_day = -999
	money = START_MONEY
	reputation = START_REPUTATION
	day = 1
	food_days = int(Database.balance_value("start.food_days", 14))
	tutorial_step = 0
	action_points = CareService.action_points_max()
	actions_used = 0
	started = false
