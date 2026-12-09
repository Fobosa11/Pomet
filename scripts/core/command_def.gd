class_name CommandDef
extends Resource
## Команда дрессировки.

@export var id: StringName
@export var display_name: String = ""
@export var display_name_en: String = ""
@export var difficulty: int = 1
@export var required_stage: StringName = &"teen"
@export var icon: StringName = &""
