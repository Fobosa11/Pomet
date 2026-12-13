class_name DogService
extends RefCounted
## Создание собак и ежедневная симуляция потребностей.
## Изменение любого стата за день ≤ 15 (кроме болезни) — правило ТЗ §2.3.

const SCALES := ["energy", "confidence", "trainability", "affection", "anxiety"]

## Сколько энергии «съедает» день без активностей.
const ENERGY_RECOVERY := 15.0
const BOND_PER_DAY := 2.0
const STRESS_DECAY := 2.5
## Ежедневное восстановление здоровья при хорошем уходе.
## Без него здоровье только падало, и любая собака умирала до старости.
const HEALTH_RECOVERY := 0.28
## С какого возраста (доля жизни) здоровье начинает падать всерьёз.
const HEALTH_DECLINE_START := 0.45


static func make_dog(
	p_id: StringName,
	p_name: String,
	p_sex: DogData.Sex,
	p_breed_id: StringName,
	p_born_day: int,
	p_genome: Dictionary,
	mother_id: StringName = &"",
	father_id: StringName = &""
) -> DogData:
	var dog := DogData.new()
	dog.id = p_id
	dog.display_name = p_name
	dog.sex = p_sex
	dog.breed_id = p_breed_id
	dog.born_day = p_born_day
	dog.genome = p_genome
	dog.mother_id = mother_id
	dog.father_id = father_id
	dog.traits = make_traits(dog.genome)
	dog.energy = 100.0
	dog.health = 100.0
	dog.mood = 70.0
	dog.bond = 30.0
	dog.stress = 10.0
	return dog


## Темперамент: 5 шкал, 0..1. Наследуемость 0.5 (ТЗ §6.3).
static func make_traits(genome: Dictionary, mother: DogData = null, father: DogData = null) -> Dictionary:
	var rng := RNGService
	var out := {}
	for scale in SCALES:
		var base := 0.5
		if mother != null and father != null:
			base = 0.25 * float(mother.traits.get(scale, 0.5)) + 0.25 * float(father.traits.get(scale, 0.5)) + 0.5 * 0.5
		out[scale] = clampf(rng.gaussian(base, 0.13), 0.05, 0.95)
	# Полигенный бонус к уверенности для «чепрачных» линий — читаемая связь генетики и характера.
	if GeneticsService.express(genome, "A") == "As":
		out["confidence"] = clampf(float(out["confidence"]) + 0.05, 0.05, 0.95)
	return out


## Один игровой день для собаки. day — сегодняшний номер дня.
## dogs_at_home — сколько собак живёт в питомнике (риск заражения).
## Возвращает {illness: StringName, died: bool} — для дневной сводки хаба.
static func tick_day(dog: DogData, day: int, dogs_at_home: int = 1) -> Dictionary:
	var report := {"illness": &"", "died": false, "recovered": false}
	if not dog.is_alive():
		return report
	var age := dog.age_days(day)
	var stage := dog.stage(day)
	var lifespan := 1120.0
	var breed := Database.breed(dog.breed_id)
	if breed != null:
		lifespan = float(breed.base_lifespan_days)

	# Энергия: ночь восстанавливает, щенки быстрее.
	dog.energy = clampf(dog.energy + ENERGY_RECOVERY, 0.0, 100.0)

	# Здоровье: до середины жизни держится, потом падает всё быстрее.
	# Раньше кривая съедала здоровье с первого дня, и собаки умирали «молодыми».
	var age_ratio := clampf(float(age) / lifespan, 0.0, 1.5)
	var decline_span := maxf(0.0, age_ratio - HEALTH_DECLINE_START) / maxf(0.01, 1.0 - HEALTH_DECLINE_START)
	var health_delta := -0.05 - pow(decline_span, 3.0) * 1.6
	if dog.health < 40.0:
		health_delta -= 0.4
	var hd := GeneticsService.hd_score(dog.genome)
	if hd > 1.2 and stage == DogData.Stage.SENIOR:
		health_delta -= 0.3
	# Собака с болезнью теряет здоровье быстрее, но лечение всегда сильнее болезни.
	if dog.is_sick():
		health_delta -= 0.5
	# Уход восстанавливает здоровье: ухоженная собака не «сгорает» за пару лет.
	if not dog.is_sick() and dog.stress < 55.0 and dog.energy > 30.0:
		health_delta += HEALTH_RECOVERY
	dog.health = clampf(dog.health + maxf(health_delta, -15.0), 0.0, 100.0)

	# Настроение: зависит от потребностей и стресса.
	var mood_delta := 0.0
	mood_delta += 2.0 if dog.energy > 50.0 else -3.0
	mood_delta += 1.5 if dog.bond > 60.0 else 0.0
	mood_delta -= float(dog.stress) * 0.08
	mood_delta -= 0.5 if dog.health < 50.0 else 0.0
	dog.mood = clampf(dog.mood + clampf(mood_delta, -15.0, 15.0), 0.0, 100.0)

	# Связь растёт от времени вместе, но не выше 100.
	dog.bond = clampf(dog.bond + BOND_PER_DAY, 0.0, 100.0)

	# Стресс спадает, если обстановка спокойная. Болезнь держит напряжение.
	if dog.mood > 60.0 and not dog.is_sick():
		dog.stress = clampf(dog.stress - STRESS_DECAY, 0.0, 100.0)
	else:
		dog.stress = clampf(dog.stress + 0.5, 0.0, 100.0)

	# Течение болезни: ухудшение, выздоровление или смерть.
	if dog.is_sick():
		var illness_result := HealthService.tick(dog, day, RNGService.rng)
		if bool(illness_result.get("died", false)):
			report["died"] = true
			return report
		if bool(illness_result.get("recovered", false)):
			report["recovered"] = true
	else:
		# Заражение: чем хуже условия, тем выше шанс.
		if RNGService.chance(HealthService.catch_chance(dog, dogs_at_home)):
			var illness_id := HealthService.roll_illness(dog, RNGService.rng)
			if illness_id != &"":
				HealthService.start(dog, illness_id, day)
				report["illness"] = illness_id

	# Нулевое здоровье — угасание, а не «бессмертная» собака.
	# Без этого правила собака жила с health=0 месяцами: уход не спасал.
	if dog.is_alive() and dog.health <= 0.5:
		if RNGService.chance(0.22):
			dog.dead_day = day
			EventBus.dog_died.emit(dog.id)
			report["died"] = true
			return report

	# Смерть от старости — событие, а не «геймовер».
	if dog.is_alive() and age > lifespan and dog.health < 35.0 and RNGService.chance(0.01):
		dog.dead_day = day
		EventBus.dog_died.emit(dog.id)
		report["died"] = true
	return report


## Текстовое состояние для карточки (без цифр в основном UI).
static func condition(dog: DogData) -> StringName:
	if dog.is_sick():
		return &"sick"
	if dog.health < 35.0:
		return &"sick"
	if dog.stress > 65.0:
		return &"anxious"
	if dog.mood > 75.0 and dog.energy > 55.0:
		return &"happy"
	if dog.energy < 25.0:
		return &"tired"
	return &"calm"


static func condition_icon(dog: DogData) -> StringName:
	match condition(dog):
		&"sick": return &"health"
		&"anxious": return &"mood"
		&"happy": return &"mood"
		&"tired": return &"sleep"
		_: return &"mood"
