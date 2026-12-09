extends Node
## EventBus — глобальная шина сигналов.
## Системы не вызывают друг друга напрямую: только сигналы отсюда.

signal day_advanced(day: int)
signal dog_changed(dog_id: StringName)
signal dog_born(dog_id: StringName)
signal dog_died(dog_id: StringName)
signal pregnancy_started(dam_id: StringName)
signal litter_born(litter_id: StringName)
signal money_changed(amount: int)
signal reputation_changed(value: int)
signal event_triggered(event_id: StringName)
signal screen_requested(screen: StringName, payload: Dictionary)
signal save_completed(slot: int)
signal toast_requested(text: String)
signal game_started(is_new_game: bool)
signal settings_changed()
