class_name DogBreed
extends Resource
## Порода. Все числа — в данных, не в коде.

@export var id: StringName
@export var display_name: String = ""
@export var display_name_en: String = ""
## Базовые аллели, из которых собирается стартовый геном.
@export var base_genome: Dictionary = {}
@export var coat_palettes: Array[StringName] = []
@export var base_lifespan_days: int = 1200
## 1 — мелкая, 2 — средняя, 3 — крупная
@export var size_class: int = 2
@export var health_modifiers: Dictionary = {}
@export var description: String = ""
@export var accent_color: Color = Color("#8b4a2b")
