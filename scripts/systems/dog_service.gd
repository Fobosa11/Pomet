class_name DogService
extends RefCounted
## Создание собак и ежедневная симуляция потребностей.
## Изменение любого стата за день ≤ 15 (кроме болезни) — правило ТЗ §2.3.

const SCALES := ["energy", "confidence", "trainability", "affection", "anxiety"]

## Сколько энергии «съедает» день без активностей.
const ENERGY_RECOVERY := 15.0
const BOND_PER_DAY := 2.0
const STRESS_DECAY := 2.5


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
static func tick_day(dog: DogData, day: int) -> void:
	if not dog.is_alive():
		return
	var age := dog.age_days(day)
	var stage := dog.stage(day)
	var lifespan := 1120.0
	var breed := Database.breed(dog.breed_id)
	if breed != null:
		lifespan = float(breed.base_lifespan_days)

	# Энергия: ночь восстанавливает, щенки быстрее.
	dog.energy = clampf(dog.energy + ENERGY_RECOVERY, 0.0, 100.0)

	# Здоровье: медленно падает с возрастом, быстрее у старых и больных.
	var age_ratio := clampf(float(age) / lifespan, 0.0, 1.5)
	var health_delta := -0.05 - pow(age_ratio, 3.0) * 1.2
	if dog.health < 40.0:
		health_delta -= 0.4
	var hd := GeneticsService.hd_score(dog.genome)
	if hd > 1.2 and stage == DogData.Stage.SENIOR:
		health_delta -= 0.3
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

	# Стресс спадает, если обстановка спокойная.
	if dog.mood > 60.0:
		dog.stress = clampf(dog.stress - STRESS_DECAY, 0.0, 100.0)
	else:
		dog.stress = clampf(dog.stress + 0.5, 0.0, 100.0)

	# Смерть от старости — событие, а не «геймовер».
	if age > lifespan and dog.health < 35.0 and RNGService.chance(0.01):
		dog.dead_day = day
		EventBus.dog_died.emit(dog.id)


## Текстовое состояние для карточки (без цифр в основном UI).
static func condition(dog: DogData) -> StringName:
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
