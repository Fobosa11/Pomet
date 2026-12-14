class_name DogData
extends Resource
## Одна собака питомника. Сериализуется в сейв через GameState.

enum Sex { MALE, FEMALE }
enum Stage { PUPPY, TEEN, ADULT, SENIOR }

const STAGE_PUPPY_END := 60
const STAGE_TEEN_END := 365
const STAGE_ADULT_END := 2500

@export var id: StringName
@export var display_name: String = ""
@export var sex: Sex = Sex.MALE
@export var breed_id: StringName = &"gsd"
@export var born_day: int = 1
@export var dead_day: int = -1

## Геном: локус -> [аллель, аллель]. Ключи и аллели — обычные String
## (не StringName), чтобы JSON-сейв был прямым.
@export var genome: Dictionary = {}
## Черты темперамента: имя -> 0..1
@export var traits: Dictionary = {}
## Навыки: команда -> 0..100
@export var skills: Dictionary = {}

@export var health: float = 100.0
@export var mood: float = 70.0
@export var energy: float = 100.0
@export var bond: float = 50.0
@export var stress: float = 10.0
@export var coi: float = 0.0

@export var mother_id: StringName
@export var father_id: StringName
@export var family_id: StringName
@export var flags: Dictionary = {}
## Активная болезнь: {} — здорова. Иначе {id, since, days_left, chronic}.
@export var illness: Dictionary = {}
## Титулы с выставок: ["champion", "excellent"].
@export var titles: Array = []


func is_alive() -> bool:
	return dead_day < 0


func is_sick() -> bool:
	return not illness.is_empty()


## Эмоция для портрета: sick / anxious / happy / calm.
## Считается из состояния, а не хранится — так портрет всегда честный.
func emotion() -> StringName:
	if is_sick():
		return &"sick"
	if stress >= 55.0 or mood <= 32.0:
		return &"anxious"
	if mood >= 72.0 and energy >= 50.0 and stress <= 30.0:
		return &"happy"
	return &"calm"


## Локализованное название эмоции — для подписи под портретом.
func emotion_text() -> String:
	return UIStrings.t("EMOTION_" + String(emotion()).to_upper(), String(emotion()))


func emotion_icon() -> StringName:
	match emotion():
		&"sick":
			return &"stethoscope"
		&"anxious":
			return &"storm"
		&"happy":
			return &"mood"
		_:
			return &"bond"


func illness_id() -> StringName:
	return StringName(String(illness.get("id", "")))


## Данные болезни из баланса ({} если здорова).
func illness_def() -> Dictionary:
	var defs: Dictionary = Database.balance_value("illness.types", {})
	return defs.get(String(illness_id()), {})


func add_title(title: StringName) -> bool:
	if titles.has(String(title)):
		return false
	titles.append(String(title))
	return true


func age_days(today: int) -> int:
	var end := dead_day if dead_day >= 0 else today
	return maxi(0, end - born_day)


func age_years(today: int) -> float:
	return float(age_days(today)) / 112.0


func stage(today: int) -> Stage:
	var a := age_days(today)
	if a <= STAGE_PUPPY_END:
		return Stage.PUPPY
	if a <= STAGE_TEEN_END:
		return Stage.TEEN
	if a <= STAGE_ADULT_END:
		return Stage.ADULT
	return Stage.SENIOR


func stage_id(today: int) -> StringName:
	match stage(today):
		Stage.PUPPY: return &"puppy"
		Stage.TEEN: return &"teen"
		Stage.ADULT: return &"adult"
		_: return &"senior"


func coat_id() -> StringName:
	return GeneticsService.coat_id(genome)


const COAT_BASE_NAMES := {
	"sable": "Зонарный",
	"black_tan": "Чепрачный",
	"black": "Чёрный",
	"cream": "Кремовый",
}


## Локализованное название окраса: «Чепрачный, длинная шерсть».
func coat_text() -> String:
	var coat := String(coat_id())
	var base := coat.replace("_long", "").replace("_white", "")
	var text := UIStrings.t("COAT_" + base.to_upper(), String(COAT_BASE_NAMES.get(base, base)))
	if coat.contains("_long"):
		text += ", " + UIStrings.t("COAT_LONG", "длинная шерсть")
	if coat.contains("_white"):
		text += ", " + UIStrings.t("COAT_WHITE", "белые пятна")
	return text


func is_female() -> bool:
	return sex == Sex.FEMALE


func has_flag(flag: StringName) -> bool:
	return bool(flags.get(String(flag), false))


func set_flag(flag: StringName, value: bool = true) -> void:
	flags[String(flag)] = value


## Человекочитаемый возраст: «6 нед.», «11 мес.», «3 г.».
func age_text(today: int) -> String:
	var days := age_days(today)
	if days < 70:
		return UIStrings.t("AGE_WEEKS", "%d нед.") % int(round(days / 7.0))
	if days < 112:
		return UIStrings.t("AGE_MONTHS", "%d мес.") % int(round(days / 28.0))
	var years := int(days / 112.0)
	return UIStrings.t("AGE_YEARS", "%d г.") % years


func to_dict() -> Dictionary:
	return {
		"id": String(id),
		"name": display_name,
		"sex": int(sex),
		"breed": String(breed_id),
		"born_day": born_day,
		"dead_day": dead_day,
		"genome": genome.duplicate(true),
		"traits": traits.duplicate(true),
		"skills": skills.duplicate(true),
		"health": health,
		"mood": mood,
		"energy": energy,
		"bond": bond,
		"stress": stress,
		"coi": coi,
		"mother_id": String(mother_id),
		"father_id": String(father_id),
		"family_id": String(family_id),
		"flags": flags.duplicate(true),
		"illness": illness.duplicate(true),
		"titles": titles.duplicate(true),
	}


static func from_dict(d: Dictionary) -> DogData:
	var dog := DogData.new()
	dog.id = StringName(d.get("id", ""))
	dog.display_name = String(d.get("name", ""))
	dog.sex = int(d.get("sex", Sex.MALE)) as Sex
	dog.breed_id = StringName(d.get("breed", "gsd"))
	dog.born_day = int(d.get("born_day", 1))
	dog.dead_day = int(d.get("dead_day", -1))
	dog.genome = (d.get("genome", {}) as Dictionary).duplicate(true)
	dog.traits = (d.get("traits", {}) as Dictionary).duplicate(true)
	dog.skills = (d.get("skills", {}) as Dictionary).duplicate(true)
	dog.health = float(d.get("health", 100.0))
	dog.mood = float(d.get("mood", 70.0))
	dog.energy = float(d.get("energy", 100.0))
	dog.bond = float(d.get("bond", 50.0))
	dog.stress = float(d.get("stress", 10.0))
	dog.coi = float(d.get("coi", 0.0))
	dog.mother_id = StringName(d.get("mother_id", ""))
	dog.father_id = StringName(d.get("father_id", ""))
	dog.family_id = StringName(d.get("family_id", ""))
	dog.flags = (d.get("flags", {}) as Dictionary).duplicate(true)
	dog.illness = (d.get("illness", {}) as Dictionary).duplicate(true)
	dog.titles = (d.get("titles", []) as Array).duplicate(true)
	return dog
