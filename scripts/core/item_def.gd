class_name ItemDef
extends Resource
## Товар магазина / снаряжение / расходник.
## effect — что делает покупка помимо попадания в инвентарь:
## "" — просто снаряжение, "care" — расходник ухода, "kennel_slot" — место в питомнике.

@export var id: StringName
@export var display_name: String = ""
@export var display_name_en: String = ""
@export var price: int = 1500
@export var category: StringName = &"gear"
@export var spawns_event: StringName = &""
@export var effect: StringName = &""
@export var effect_value: float = 0.0
@export var description: String = ""
@export var description_en: String = ""
## Своя картинка предмета (файл в assets/art/props без расширения).
## Пусто — магазин покажет родовую иконку категории.
@export var art: StringName = &""


func name_for(locale: String) -> String:
	return display_name if locale.begins_with("ru") else display_name_en


func description_for(locale: String) -> String:
	return description if locale.begins_with("ru") else description_en
