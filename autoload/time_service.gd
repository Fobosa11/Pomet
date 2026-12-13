extends Node
## TimeService — шаг игрового дня. Время идёт только по действию игрока.

signal advanced(day: int)

var _advancing: bool = false


func advance_day(count: int = 1) -> void:
	if _advancing:
		return
	_advancing = true
	for _i in range(maxi(1, count)):
		GameState.day += 1
		GameState.day_report.clear()
		var dogs_at_home := GameState.alive_dogs().size()
		for dog in GameState.alive_dogs():
			var report := DogService.tick_day(dog, GameState.day, dogs_at_home)
			_collect(dog, report)
			EventBus.dog_changed.emit(dog.id)
		GameState.process_births()
		_feed_kennel()
		_maybe_contract()
		GameState.process_daily_events()
		GameState.reset_day_actions()
		EventBus.day_advanced.emit(GameState.day)
		advanced.emit(GameState.day)
	_advancing = false
	SaveService.autosave()


## Записать в дневную сводку болезнь/выздоровление — хаб покажет это игроку.
func _collect(dog: DogData, report: Dictionary) -> void:
	if bool(report.get("died", false)):
		GameState.day_report.append({
			"kind": "death",
			"dog_id": String(dog.id),
			"text": dog.display_name,
		})
		return
	var illness_id := StringName(String(report.get("illness", "")))
	if illness_id != &"":
		GameState.day_report.append({
			"kind": "illness",
			"dog_id": String(dog.id),
			"text": HealthService.title_of(illness_id),
		})
	elif bool(report.get("recovered", false)):
		GameState.day_report.append({
			"kind": "recovery",
			"dog_id": String(dog.id),
			"text": dog.display_name,
		})


## Корм: сначала запас, потом деньги, иначе голод (статы падают).
## Голод бьёт только по здоровью и настроению без тренировок — игра не блокируется.
func _feed_kennel() -> void:
	var alive := GameState.alive_dogs()
	if alive.is_empty():
		return
	var per_dog := int(Database.balance_value("costs.food_per_dog_day", 40))
	var needed := alive.size()
	if GameState.food_days >= needed:
		GameState.food_days -= needed
		return
	var shortfall := needed - GameState.food_days
	GameState.food_days = 0
	var cost := per_dog * shortfall
	if GameState.can_afford(cost):
		GameState.add_money(-cost)
		return
	# Денег не хватает: кормим сколько можем, остальные голодают.
	var fed := 0
	if per_dog > 0:
		fed = clampi(GameState.money / per_dog, 0, shortfall)
		GameState.add_money(-per_dog * fed)
	var starved := shortfall - fed
	if starved <= 0:
		return
	for i in range(alive.size()):
		if i < starved:
			var dog := alive[i]
			dog.health = clampf(dog.health - 2.0, 0.0, 100.0)
			dog.mood = clampf(dog.mood - 3.0, 0.0, 100.0)
			dog.stress = clampf(dog.stress + 4.0, 0.0, 100.0)
			EventBus.dog_changed.emit(dog.id)
	GameState.day_report.append({"kind": "hunger", "dog_id": "", "text": ""})


## Новая заявка на платный курс — источник дохода без разведения.
func _maybe_contract() -> void:
	if not ContractService.due_for_offer(GameState.day):
		return
	var offer := ContractService.make_offer(GameState.day)
	GameState.contracts.append(offer)
	GameState.flags["contract_offer_day"] = GameState.day
	GameState.flags["contract_seq"] = int(GameState.flags.get("contract_seq", 0)) + 1
	GameState.day_report.append({"kind": "contract_offer", "dog_id": "",
		"text": String(offer.get("dog_name", ""))})


func today() -> int:
	return GameState.day


func year() -> int:
	return Calendar.year(GameState.day)


func season() -> StringName:
	return Calendar.season(GameState.day)


func season_index() -> int:
	return Calendar.season_index(GameState.day)


func week() -> int:
	return Calendar.week(GameState.day)


func is_week_start() -> bool:
	return Calendar.is_week_start(GameState.day)


## Дата для верхней панели: «День 12 · 2-я неделя · Лето».
func date_text() -> String:
	var day_in_season := Calendar.day_of_season(GameState.day)
	return UIStrings.tf("HUD_DATE", "День %d · %s, неделя %d",
		[day_in_season, Calendar.season_name(GameState.day), Calendar.week(GameState.day)])
