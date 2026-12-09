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
		for dog in GameState.alive_dogs():
			DogService.tick_day(dog, GameState.day)
			EventBus.dog_changed.emit(dog.id)
		GameState.process_births()
		if not GameState.alive_dogs().is_empty():
			var feeding_cost := int(Database.balance_value("costs.food_per_dog_day", 40))
			if GameState.food_days > 0:
				GameState.food_days -= 1
			elif GameState.can_afford(feeding_cost):
				GameState.add_money(-feeding_cost)
				GameState.food_days = 0
			else:
				for dog in GameState.alive_dogs():
					dog.health = clampf(dog.health - 2.0, 0.0, 100.0)
					dog.mood = clampf(dog.mood - 3.0, 0.0, 100.0)
		GameState.process_daily_events()
		EventBus.day_advanced.emit(GameState.day)
		advanced.emit(GameState.day)
	_advancing = false
	SaveService.autosave()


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
