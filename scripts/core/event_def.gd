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
