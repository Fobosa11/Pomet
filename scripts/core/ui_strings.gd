class_name UIStrings
extends RefCounted
## Единая точка получения локализованных строк.
## Строка живёт в localization/strings.csv; если перевода нет — fallback из кода,
## чтобы UI никогда не показывал голый ключ.


static func t(key: String, fallback: String = "") -> String:
	var translated := TranslationServer.translate(key)
	if translated == key or translated.is_empty():
		return fallback if not fallback.is_empty() else key
	return translated


## Строка вида «%d мес.» с подстановкой аргументов.
static func tf(key: String, fallback: String, args: Array) -> String:
	return t(key, fallback) % args
