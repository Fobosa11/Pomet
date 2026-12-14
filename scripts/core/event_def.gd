class_name EventDef
extends Resource
## Событие дня.

@export var id: StringName
@export var title: String = ""
@export var body: String = ""
@export var weight: float = 1.0
@export var cooldown_days: int = 0
@export var icon: StringName = &"letter"
@export var effects: Dictionary = {}
## Кто в этом событии: имя файла из assets/art/people (char_*, staff_*).
## Пусто — событие показывается одной иконкой.
@export var person: StringName = &""
## Крупное событие: не чаще одного раза в несколько дней (ТЗ §4.7).
@export var major: bool = false
