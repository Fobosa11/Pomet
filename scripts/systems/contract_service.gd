class_name ContractService
extends RefCounted
## Платные курсы дрессировки чужой собаки — доход без разведения (ТЗ §4.6).
## Заявка появляется раз в N дней; курс проходится очками действий.
## Требуется свой обученный наставник: без навыка работать не с кем.


static func _num(path: String, fallback: float) -> float:
	return float(Database.balance_value(path, fallback))


static func reward() -> int:
	return int(_num("contracts.reward", 1200.0))


static func min_skill() -> int:
	return int(_num("contracts.min_instructor_skill", 35.0))


static func offer_every() -> int:
	return int(_num("contracts.offer_every_days", 9.0))


static func max_active() -> int:
	return int(_num("contracts.max_active", 2.0))


## Лучший навык среди своих собак — «кто может вести курс».
static func instructor_skill() -> int:
	var best := 0
	for dog in GameState.alive_dogs():
		for key in dog.skills.keys():
			best = maxi(best, int(float(dog.skills[key])))
	return best


static func can_teach() -> bool:
	return instructor_skill() >= min_skill()


## Пришло ли время новой заявки.
static func due_for_offer(day: int) -> bool:
	if GameState.contracts.size() >= max_active():
		return false
	if not can_teach():
		return false
	if int(GameState.flags.get("contract_offer_day", 0)) <= 0:
		return true
	return day - int(GameState.flags.get("contract_offer_day", 0)) >= offer_every()


## Сгенерировать заявку (имя, прогресс, награда).
static func make_offer(day: int) -> Dictionary:
	var names: Array = Database.balance_value("contracts.names", ["Джесси"])
	var name := String(names[RNGService.rng.randi_range(0, names.size() - 1)])
	return {
		"id": "contract_%04d" % (GameState.contracts.size() + 1 + int(GameState.flags.get("contract_seq", 0))),
		"dog_name": name,
		"progress": 0,
		"created_day": day,
		"reward": reward(),
	}


## Провести занятие: одно очко действия, прогресс курса.
static func train_step(contract_index: int) -> Dictionary:
	if contract_index < 0 or contract_index >= GameState.contracts.size():
		return {"ok": false, "error": &"contract"}
	if not can_teach():
		return {"ok": false, "error": &"skill"}
	if GameState.action_points <= 0:
		return {"ok": false, "error": &"points"}
	var contract: Dictionary = GameState.contracts[contract_index]
	var step := _num("contracts.progress_per_action", 34.0)
	contract["progress"] = minf(100.0, float(contract.get("progress", 0.0)) + step)
	GameState.contracts[contract_index] = contract
	GameState.action_points = maxi(0, GameState.action_points - 1)
	GameState.actions_used += 1

	if float(contract["progress"]) >= 100.0:
		GameState.contracts.remove_at(contract_index)
		var income := int(contract.get("reward", reward()))
		GameState.add_money(income)
		var rep := int(_num("contracts.reputation_per_course", 1.0))
		GameState.set_reputation(GameState.reputation + rep)
		GameState.day_report.append({
			"kind": "contract",
			"dog_id": "",
			"text": "%s|%d" % [String(contract.get("dog_name", "")), income],
		})
		GameState.advance_tutorial(6)
		return {"ok": true, "finished": true, "income": income, "reputation": rep,
			"dog_name": String(contract.get("dog_name", ""))}
	return {"ok": true, "finished": false, "progress": float(contract["progress"]),
		"dog_name": String(contract.get("dog_name", ""))}
