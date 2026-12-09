class_name TraitDef
extends Resource
## Черта темперамента: одна из пяти шкал либо отдельная «метка».

@export var id: StringName
@export var display_name: String = ""
@export var display_name_en: String = ""
@export var description: String = ""
## Шкала-источник (energy / confidence / trainability / affection / anxiety).
@export var scale: StringName = &""
@export var icon: StringName = &""
## Цвет чипа в UI.
@export var color: Color = Color("#8b4a2b")
