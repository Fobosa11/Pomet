class_name Calendar
extends RefCounted
## Игровой календарь: 7 дней в неделе, 28 в сезоне, 112 в году.

const DAYS_PER_WEEK := 7
const DAYS_PER_SEASON := 28
const DAYS_PER_YEAR := 112
const PREGNANCY_DAYS := 63

const SEASONS: Array[StringName] = [&"spring", &"summer", &"autumn", &"winter"]


## day — номер дня с начала игры, начиная с 1.
static func zero_based(day: int) -> int:
	return maxi(0, day - 1)


static func year(day: int) -> int:
	return zero_based(day) / DAYS_PER_YEAR + 1


static func season_index(day: int) -> int:
	return (zero_based(day) / DAYS_PER_SEASON) % SEASONS.size()


static func season(day: int) -> StringName:
	return SEASONS[season_index(day)]


static func week(day: int) -> int:
	return zero_based(day) / DAYS_PER_WEEK + 1


static func day_of_season(day: int) -> int:
	return zero_based(day) % DAYS_PER_SEASON + 1


static func is_week_start(day: int) -> bool:
	return zero_based(day) % DAYS_PER_WEEK == 0


static func season_icon(day: int) -> StringName:
	return season(day)


static func season_name(day: int) -> String:
	var key := "SEASON_" + String(season(day)).to_upper()
	return UIStrings.t(key, {"spring": "Весна", "summer": "Лето", "autumn": "Осень", "winter": "Зима"}.get(String(season(day)), ""))
