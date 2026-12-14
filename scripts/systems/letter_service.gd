class_name LetterService
extends RefCounted
## Письма от семей: приходят через 28 дней после продажи щенка.
## Экран письма показывает иллюстрацию, а факт прочтения попадает в дневник.


## Письма, срок которых наступил (по due_day).
static func ready() -> Array:
	var out: Array = []
	for entry in GameState.letters:
		var letter: Dictionary = entry
		if bool(letter.get("read", false)):
			continue
		if int(letter.get("due_day", 0)) <= GameState.day:
			out.append(letter)
	return out


static func has_unread() -> bool:
	return not ready().is_empty()


static func all_for_list() -> Array:
	## Все письма, включая прочитанные: экран должен показывать и старые.
	return GameState.letters


static func get_letter(letter_id: String) -> Dictionary:
	for entry in GameState.letters:
		var letter: Dictionary = entry
		if String(letter.get("id", "")) == letter_id:
			return letter
	return {}


static func family_of(letter: Dictionary) -> FamilyTemplate:
	var family_id := StringName(String(letter.get("family_id", "")))
	if family_id == &"":
		return null
	return Database.families.get(family_id)


static func dog_of(letter: Dictionary) -> DogData:
	var dog_id := StringName(String(letter.get("dog_id", "")))
	if dog_id == &"":
		return null
	return GameState.get_dog(dog_id)


static func family_name(letter: Dictionary) -> String:
	var family := family_of(letter)
	if family == null:
		return UIStrings.t("LETTER_UNKNOWN_FAMILY", "Семья")
	return family.display_name


static func dog_name(letter: Dictionary) -> String:
	var dog := dog_of(letter)
	if dog == null:
		return UIStrings.t("LETTER_UNKNOWN_DOG", "щенок")
	return dog.display_name


static func body_text(letter: Dictionary) -> String:
	return UIStrings.tf("LETTER_FAMILY_BODY",
		"%s пишут, что %s уже освоился и стал полноправным членом семьи. Прислали фотографию: щенок спит у печи, рядом его новая лежанка. Просят передать спасибо питомнику за терпеливую работу.",
		[family_name(letter), dog_name(letter)])


## Отметить письмо прочитанным и записать это в дневник дня.
static func mark_read(letter_id: String) -> Dictionary:
	for entry in GameState.letters:
		var letter: Dictionary = entry
		if String(letter.get("id", "")) != letter_id:
			continue
		if bool(letter.get("read", false)):
			return {"ok": true, "already": true}
		letter["read"] = true
		GameState.day_report.append({
			"kind": "letter",
			"text": family_name(letter),
		})
		return {"ok": true, "already": false}
	return {"ok": false, "error": &"not_found"}
