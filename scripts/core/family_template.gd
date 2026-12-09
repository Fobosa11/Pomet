class_name FamilyTemplate
extends Resource
## Шаблон семьи-кандидата на щенка.

@export var id: StringName
@export var display_name: String = ""
@export var housing: int = 2
@export var children: int = 0
@export var experience: int = 1
@export var activity: int = 2
## Готовность взять собаку с поведенческими особенностями, 0..1
@export var tolerance: float = 0.5
@export var icon: StringName = &"home"
