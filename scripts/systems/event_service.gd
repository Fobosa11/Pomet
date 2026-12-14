class_name EventService
extends RefCounted


## Можно ли бросить это событие в этот день: кулдаун по id и лимит крупных.
static func allowed(ev: EventDef, day: int) -> bool:
	if ev.cooldown_days > 0 and GameState.event_last_day.has(String(ev.id)):
		var last := int(GameState.event_last_day[String(ev.id)])
		if day - last < ev.cooldown_days:
			return false
	if ev.major:
		var gap := int(Database.balance_value("rules.major_event_gap_days", 3))
		if day - GameState.last_major_day < gap:
			return false
	return true


static func roll(day: int, scheduled: Array) -> Dictionary:
	if Database.events.is_empty():
		return {}
	var weighted: Array = []
	var total := 0.0
	for id in Database.events.keys():
		var ev: EventDef = Database.events[id]
		# Кулдаун и лимит крупных событий (ТЗ §4.7).
		if not allowed(ev, day):
			continue
		weighted.append(ev)
		total += ev.weight
	if total <= 0.0:
		return {}
	var rng := RNGService.rng
	var pick := rng.randf() * total
	var chosen: EventDef = null
	for ev in weighted:
		pick -= ev.weight
		if pick <= 0.0:
			chosen = ev
			break
	if chosen == null:
		chosen = weighted.back()
	return {
		"id": String(chosen.id),
		"title": chosen.title,
		"body": chosen.body,
		"due_day": day,
		"effects": chosen.effects.duplicate(true),
	}


static func apply(ev: Dictionary, state: Variant) -> void:
	var effects: Dictionary = ev.get("effects", {})
	for dog in state.alive_dogs():
		if effects.has("mood"):
			dog.mood = clampf(dog.mood + float(effects["mood"]), 0.0, 100.0)
		if effects.has("health"):
			dog.health = clampf(dog.health + float(effects["health"]), 0.0, 100.0)
		if effects.has("energy"):
			dog.energy = clampf(dog.energy + float(effects["energy"]), 0.0, 100.0)
		if effects.has("bond"):
			dog.bond = clampf(dog.bond + float(effects["bond"]), 0.0, 100.0)
		if effects.has("stress"):
			dog.stress = clampf(dog.stress + float(effects["stress"]), 0.0, 100.0)
		# Событие может заразить собаку: выбор случайной болезни через HealthService.
		if effects.has("illness_chance"):
			if RNGService.chance(float(effects["illness_chance"])):
				var illness_id := HealthService.roll_illness(dog, RNGService.rng)
				if illness_id != &"":
					HealthService.start(dog, illness_id, GameState.day)
	if effects.has("money"):
		state.add_money(int(effects["money"]))
	if effects.has("reputation"):
		state.set_reputation(state.reputation + int(effects["reputation"]))
