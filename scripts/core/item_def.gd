class_name ItemDef
extends Resource
## Товар магазина / снаряжение.

@export var id: StringName
@export var display_name: String = ""
@export var display_name_en: String = ""
@export var price: int = 1500
@export var category: StringName = &"gear"
@export var spawns_event: StringName = &""
