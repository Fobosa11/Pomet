extends Node
## Головной прогон автотестов: godot --headless --path . res://tests/test_runner.tscn
## Выход с кодом 1, если есть падения (удобно для CI).

var _checks: int = 0
var _failures: Array[String] = []
var _current_suite: String = ""


func _ready() -> void:
	print("=== Помёт: автотесты ===")
	_suite_calendar()
	_suite_genetics()
	_suite_pedigree()
	_suite_breeding()
	_suite_save()
	_suite_economy()
	_suite_training_families()
	_suite_time()
	_suite_data()
	_suite_ui()
	_finish()


func _finish() -> void:
	print("")
	if _failures.is_empty():
		print("OK: %d проверок пройдено" % _checks)
		get_tree().quit(0)
	else:
		print("FAILED: %d из %d проверок" % [_failures.size(), _checks])
		for message in _failures:
			print("  - " + message)
		get_tree().quit(1)


func _suite(name: String) -> void:
	_current_suite = name
	print("-- " + name)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append("[%s] %s" % [_current_suite, message])


func _eq(actual: Variant, expected: Variant, message: String) -> void:
	_check(actual == expected, "%s (получено %s, ожидалось %s)" % [message, str(actual), str(expected)])


func _approx(actual: float, expected: float, tolerance: float, message: String) -> void:
	_check(absf(actual - expected) <= tolerance, "%s (получено %.4f, ожидалось %.4f ± %.4f)"
		% [message, actual, expected, tolerance])


# ---------------------------------------------------------------- календарь
func _suite_calendar() -> void:
	_suite("календарь")
	_eq(Calendar.DAYS_PER_YEAR, 112, "в году 112 дней")
	_eq(Calendar.DAYS_PER_SEASON, 28, "в сезоне 28 дней")
	_eq(Calendar.year(1), 1, "день 1 — первый год")
	_eq(Calendar.year(112), 1, "день 112 — ещё первый год")
	_eq(Calendar.year(113), 2, "день 113 — второй год")
	_eq(Calendar.season(1), &"spring", "день 1 — весна")
	_eq(Calendar.season(29), &"summer", "день 29 — лето")
	_eq(Calendar.season(57), &"autumn", "день 57 — осень")
	_eq(Calendar.season(85), &"winter", "день 85 — зима")
	_eq(Calendar.season(113), &"spring", "день 113 — снова весна")
	_eq(Calendar.week(1), 1, "неделя 1")
	_eq(Calendar.week(8), 2, "неделя 2")
	_eq(Calendar.day_of_season(29), 1, "первый день лета")
	_eq(Calendar.PREGNANCY_DAYS, 63, "беременность 63 дня")


# ---------------------------------------------------------------- генетика
func _suite_genetics() -> void:
	_suite("генетика")
	var rng := RandomNumberGenerator.new()
	rng.seed = 777

	# 1. At/At × a/a → все щенки At/a, фенотип чепрачный.
	for _i in range(200):
		var child := GeneticsService.inherit(
			{"A": ["At", "At"], "B": ["B", "B"]},
			{"A": ["a", "a"], "B": ["B", "B"]}, rng)
		_eq(child["A"][0], "At", "аллель матери At")
		_eq(child["A"][1], "a", "аллель отца a")
		_eq(GeneticsService.express(child, "A"), "At", "фенотип чепрачный")

	# 2. B/b × b/b → около 50% b/b (фенотип b).
	var brown := 0
	var total := 2000
	for _i in range(total):
		var child := GeneticsService.inherit(
			{"A": ["At", "a"], "B": ["B", "b"]},
			{"A": ["At", "a"], "B": ["b", "b"]}, rng)
		if GeneticsService.express(child, "B") == "b":
			brown += 1
	var share := float(brown) / float(total)
	_approx(share, 0.5, 0.06, "доля b/b у потомства ≈ 50%")

	# 3. Мутация не выходит за список допустимых аллелей.
	var pool_ok := true
	for _i in range(400):
		var child := GeneticsService.inherit(
			GeneticsService.make_genome(rng), GeneticsService.make_genome(rng), rng)
		for locus in GeneticsService.DOMINANCE.keys():
			var pool: Array = GeneticsService.DOMINANCE[locus]
			for allele in child[locus]:
				if not pool.has(allele):
					pool_ok = false
	_check(pool_ok, "все аллели из допустимого пула")
	_check(GeneticsService.hd_score({"HD": [0.4, 0.6]}) >= 1.0, "HD-балл складывается из аллелей")
	_eq(String(GeneticsService.coat_id({"A": ["At", "a"], "L": ["L", "L"], "S": ["S", "S"]})),
		"black_tan", "чепрачный окрас")
	_eq(String(GeneticsService.coat_id({"A": ["As", "a"], "L": ["l", "l"], "S": ["s", "s"]})),
		"sable_long_white", "зонарный длинношёрстный с пятнами")

	# 4. COI потомства единокровных сибсов ≈ 0.25.
	var by_id := {}
	var sire := _test_dog(&"t_sire", 1)
	var dam := _test_dog(&"t_dam", 1)
	var sib1 := _test_dog(&"t_sib1", 100, &"t_sire", &"t_dam")
	var sib2 := _test_dog(&"t_sib2", 100, &"t_sire", &"t_dam")
	var kid := _test_dog(&"t_kid", 200, &"t_sib1", &"t_sib2")
	for d in [sire, dam, sib1, sib2, kid]:
		by_id[d.id] = d
	var kid_coi := GeneticsService.coi(kid, by_id)
	_approx(kid_coi, 0.25, 0.02, "COI щенка от сибсов ≈ 0.25")
	var unrelated := _test_dog(&"t_other", 1)
	by_id[unrelated.id] = unrelated
	_approx(GeneticsService.coi(sib1, by_id), 0.0, 0.001, "COI щенка от неродственных родителей = 0")

	# 5. Одинаковый сид → идентичный помёт.
	var a := _litter_fingerprint(4815162342)
	var b := _litter_fingerprint(4815162342)
	_eq(a, b, "одинаковый сид даёт одинаковый помёт")
	var c := _litter_fingerprint(999)
	_check(a != c, "разные сиды дают разный помёт")

	# Пороговые правила §6.5
	_eq(GeneticsService.pair_risk(0.05), &"ok", "COI 0.05 — норма")
	_eq(GeneticsService.pair_risk(0.15), &"warn", "COI 0.15 — предупреждение")
	_eq(GeneticsService.pair_risk(0.30), &"severe", "COI 0.30 — сильное предупреждение")
	_eq(GeneticsService.pair_risk(0.45), &"blocked", "COI 0.45 — вязка заблокирована")


func _test_dog(id: StringName, born: int, mother: StringName = &"", father: StringName = &"") -> DogData:
	var dog := DogData.new()
	dog.id = id
	dog.display_name = String(id)
	dog.born_day = born
	dog.mother_id = mother
	dog.father_id = father
	dog.genome = GeneticsService.make_genome(RNGService.rng)
	return dog


func _litter_fingerprint(seed_value: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var mother := GeneticsService.make_genome(rng)
	var father := GeneticsService.make_genome(rng)
	var parts: Array[String] = []
	for _i in range(6):
		var pup := GeneticsService.inherit(mother, father, rng)
		parts.append(str(pup))
	return "|".join(parts)


# ---------------------------------------------------------------- родословная
func _suite_pedigree() -> void:
	_suite("родословная")
	var sire := _test_dog(&"p_sire", 1)
	var dam := _test_dog(&"p_dam", 1)
	var kid := _test_dog(&"p_kid", 100, &"p_sire", &"p_dam")
	# build_tree: сначала мать, потом отец (и так же попарно в каждом поколении).
	var by_id := {sire.id: sire, dam.id: dam, kid.id: kid}

	var tree := PedigreeService.build_tree(kid, by_id, 4)
	_eq(tree.size(), 4, "дерево из 4 поколений")
	_check(tree[0][0] == kid, "в первом поколении сама собака")
	_eq((tree[1] as Array).size(), 2, "во втором поколении два родителя")
	_check(tree[1][0] == sire, "первый узел — мать (p_sire в тесте)")
	_check(tree[2][0] == null, "неизвестные предки — null")
	_eq((tree[3] as Array).size(), 8, "в четвёртом поколении восемь слотов")

	var known := PedigreeService.known_ancestors(kid, by_id, 4)
	_eq(known.size(), 2, "известны только двое предков")
	var completeness := PedigreeService.completeness(kid, by_id, 4)
	_eq(completeness["known"], 2, "полнота: известно 2")
	_eq(completeness["total"], 14, "полнота: всего 14 слотов предков")

	# Инбридинг: отец × дочь ≈ 0.25
	var incest := _test_dog(&"p_incest", 200, &"p_kid", &"p_sire")
	by_id[incest.id] = incest
	_approx(GeneticsService.coi(incest, by_id), 0.25, 0.02, "COI отец × дочь ≈ 0.25")

	# Полусибсы: общий отец, разные матери → потомство ≈ 0.125
	var dam2 := _test_dog(&"p_dam2", 1)
	var half1 := _test_dog(&"p_half1", 100, &"p_dam", &"p_sire")
	var half2 := _test_dog(&"p_half2", 100, &"p_dam2", &"p_sire")
	var half_kid := _test_dog(&"p_halfkid", 200, &"p_half1", &"p_half2")
	for d in [dam2, half1, half2, half_kid]:
		by_id[d.id] = d
	_approx(GeneticsService.coi(half_kid, by_id), 0.125, 0.02, "COI полусибсов ≈ 0.125")

	# Отчёт по инбридингу и риски здоровья
	var report := PedigreeService.coi_report(incest, by_id)
	_eq(report["level"], &"severe", "COI 0.25 — уровень «severe»")
	_eq(report["percent"], 25, "COI в процентах — 25")
	var flags := PedigreeService.health_flags(incest.genome)
	_eq(flags.size(), 3, "три флага здоровья: HD, DM, MDR1")
	var dm_genome := {"SOD1": ["DM", "DM"], "MDR1": ["N", "m"], "HD": [0.8, 0.8]}
	var dm_flags := PedigreeService.health_flags(dm_genome)
	_eq(dm_flags[1]["level"], "risk", "SOD1 DM/DM — риск")
	var mdr_risk := false
	for flag in dm_flags:
		if flag["id"] == &"mdr1" and flag["level"] == "risk":
			mdr_risk = true
	_check(mdr_risk, "MDR1 m — чувствительность к препаратам")

	# Описание окраса доступно для UI
	_eq(kid.coat_text().is_empty(), false, "у окраса есть текстовое описание")


# ---------------------------------------------------------------- разведение
func _suite_breeding() -> void:
	_suite("разведение")
	GameState.new_game(777)
	var dam := GameState.get_dog(&"dog_0001")
	var sire := GameState.find_dog(&"ext_0003")
	_check(dam != null and sire != null, "в новой игре есть сука и внешний кобель")
	if dam == null or sire == null:
		return

	var check := BreedingService.check_pair(dam, sire, GameState.dog_index(),
		GameState.day, GameState.pregnancies)
	_check(bool(check["ok"]), "здоровая неродственная пара допустима")
	_eq(int(check["cost"]), int(Database.balance_value("costs.breeding_max", 0)),
		"внешний кобель — премиум-стоимость")
	_eq(int(check["litter_min"]), 4, "минимум помёта из баланса")
	_eq(int(check["litter_max"]), 9, "максимум помёта из баланса")
	_approx(float(check["coi"]), 0.0, 0.01, "COI неродственной пары ≈ 0")
	_eq(check["risk"], &"ok", "риск пары — норма")

	var money_before := GameState.money
	var result := GameState.start_pregnancy(dam.id, sire.id)
	_check(bool(result["ok"]), "вязка проходит")
	_eq(GameState.money, money_before - int(check["cost"]), "стоимость вязки списана")
	_eq(GameState.pregnancies.size(), 1, "беременность записана")
	var pregnancy: Dictionary = GameState.pregnancies[0]
	_eq(int(pregnancy["due_day"]), GameState.day + 63, "роды через 63 дня")
	var size := int(pregnancy["litter_size"])
	_check(size >= 4 and size <= 9, "размер помёта в границах 4–9")
	_check(not GameState.pregnancy_of(dam.id).is_empty(), "беременность видна по собаке")

	var again := BreedingService.check_pair(dam, sire, GameState.dog_index(),
		GameState.day, GameState.pregnancies)
	_check(not bool(again["ok"]), "повторная вязка беременной суки запрещена")
	_check((again["reasons"] as Array).has(&"dam_pregnant"), "причина — сука уже ждёт щенков")

	# Критерий приёмки M2: помёт из 6 щенков собирается и сохраняется.
	GameState.pregnancies[0]["litter_size"] = 6
	GameState.day += 62
	_eq(GameState.process_births().size(), 0, "до срока родов нет")
	GameState.day += 1
	var births := GameState.process_births()
	_eq(births.size(), 1, "в срок родился помёт")
	if births.is_empty():
		return
	var litter: Dictionary = births[0]["litter"]
	_eq(int(litter["born"]), 6, "помёт из шести щенков")
	_eq(int(litter["planned"]), 6, "планировалось шесть щенков")
	_eq(GameState.litters.size(), 1, "помёт записан в GameState")
	var puppies := GameState.puppies_of(litter)
	_eq(puppies.size(), 6, "шесть щенков в питомнике")
	for puppy in puppies:
		_eq(puppy.mother_id, dam.id, "у щенка мать — Ева")
		_eq(puppy.father_id, sire.id, "у щенка отец — Кайзер")
		_check(puppy.genome.has("A"), "у щенка есть геном")
		_check(puppy.coi >= 0.0 and puppy.coi <= 1.0, "COI щенка в диапазоне")
	_eq(GameState.pregnancies.size(), 0, "после родов беременность снята")
	_check(GameState.alive_dogs().size() >= 2 + puppies.size(), "щенки добавились в питомник")

	# Round-trip: помёт и беременность переживают сохранение/загрузку.
	GameState.add_money(10_000)
	var second := GameState.start_pregnancy(dam.id, sire.id)
	_check(bool(second["ok"]), "вторая вязка проходит")
	var slot := 97
	SaveService.save(slot, GameState.to_dict())
	SaveService.load_game(slot)
	_eq(GameState.litters.size(), 1, "после загрузки помёт на месте")
	_eq(GameState.puppies_of(GameState.litters[0]).size(), 6, "после загрузки шесть щенков")
	_eq(GameState.pregnancies.size(), 1, "после загрузки беременность на месте")
	SaveService.delete_slot(slot)

	# Пороговые правила пары: отец × дочь — предупреждение, не блок.
	var by_id := {}
	var old_sire := _test_dog(&"b_sire", 100)
	var daughter := _test_dog(&"b_daughter", 200, &"", old_sire.id)
	daughter.sex = DogData.Sex.FEMALE
	by_id[old_sire.id] = old_sire
	by_id[daughter.id] = daughter
	GameState.day = 900
	var incest := BreedingService.check_pair(daughter, old_sire, by_id, GameState.day, [])
	_approx(float(incest["coi"]), 0.25, 0.02, "COI отец × дочь ≈ 25%")
	_eq(incest["risk"], &"severe", "риск отец × дочь — severe")
	_check(bool(incest["ok"]), "вязка отца с дочерью разрешена с предупреждением")
	_check((incest["warnings"] as Array).has(&"severe"), "предупреждение попало в прогноз")

	# Четыре поколения сибсов дают COI > 0.4 — блок.
	var founders_a := _test_dog(&"b_pa", 1)
	var founders_b := _test_dog(&"b_pb", 1)
	var sib_a := _test_dog(&"b_a", 100, founders_a.id, founders_b.id)
	var sib_b := _test_dog(&"b_b", 100, founders_a.id, founders_b.id)
	var sib_c := _test_dog(&"b_c", 200, sib_a.id, sib_b.id)
	var sib_d := _test_dog(&"b_d", 200, sib_a.id, sib_b.id)
	var gen_e := _test_dog(&"b_e", 300, sib_c.id, sib_d.id)
	var gen_f := _test_dog(&"b_f", 300, sib_c.id, sib_d.id)
	var gen_g := _test_dog(&"b_g", 400, gen_e.id, gen_f.id)
	var gen_h := _test_dog(&"b_h", 400, gen_e.id, gen_f.id)
	sib_c.sex = DogData.Sex.FEMALE
	sib_d.sex = DogData.Sex.MALE
	gen_e.sex = DogData.Sex.FEMALE
	gen_f.sex = DogData.Sex.MALE
	gen_g.sex = DogData.Sex.FEMALE
	gen_h.sex = DogData.Sex.MALE
	GameState.day = 900
	var high := {}
	for d in [founders_a, founders_b, sib_a, sib_b, sib_c, sib_d, gen_e, gen_f, gen_g, gen_h]:
		high[d.id] = d
	var blocked := BreedingService.check_pair(gen_g, gen_h, high, GameState.day, [])
	_check(float(blocked["coi"]) > 0.4, "четыре поколения сибсов дают COI > 40%")
	_eq(blocked["risk"], &"blocked", "такая пара заблокирована")
	_check(not bool(blocked["ok"]), "блокировка запрещает вязку")
	_check((blocked["reasons"] as Array).has(&"coi_block"), "причина — слишком близкое родство")

	# Здоровье и возраст блокируют пару.
	var weak := _test_dog(&"b_weak", 100)
	weak.sex = DogData.Sex.FEMALE
	weak.health = 30.0
	var weak_check := BreedingService.check_pair(weak, old_sire,
		{weak.id: weak, old_sire.id: old_sire}, GameState.day, [])
	_check((weak_check["reasons"] as Array).has(&"dam_health"), "слабое здоровье блокирует вязку")
	var young := _test_dog(&"b_young", 890)
	young.sex = DogData.Sex.FEMALE
	var young_check := BreedingService.check_pair(young, old_sire,
		{young.id: young, old_sire.id: old_sire}, GameState.day, [])
	_check((young_check["reasons"] as Array).has(&"dam_not_adult"), "щенок не допускается к вязке")

	# Риск осложнений растёт с COI.
	_check(BreedingService.birth_risk(0.3, dam) > BreedingService.birth_risk(0.0, dam),
		"при высоком COI риск осложнений выше")


# ---------------------------------------------------------------- сейвы
func _suite_save() -> void:
	_suite("сейвы")
	GameState.new_game(1234)
	GameState.add_money(500)
	GameState.day = 42
	var snapshot := GameState.to_dict()
	_eq(int(snapshot["calendar"]["day"]), 42, "в снимке сохраняется день")
	_eq(int(snapshot["money"]), 12_500, "в снимке сохраняется баланс")

	var test_slot := 99
	var err := SaveService.save(test_slot, snapshot)
	_eq(err, OK, "запись слота без ошибки")
	_check(FileAccess.file_exists(SaveService.slot_path(test_slot)), "файл слота существует")

	var loaded := SaveService.load_slot(test_slot)
	_eq(int(loaded.get("money", 0)), 12_500, "round-trip: баланс")
	_eq(int(loaded.get("calendar", {}).get("day", 0)), 42, "round-trip: день")
	_eq((loaded.get("dogs", []) as Array).size(), 2, "round-trip: две собаки")

	# Перезапись создаёт .bak
	SaveService.save(test_slot, snapshot)
	_check(FileAccess.file_exists(SaveService.slot_path(test_slot) + ".bak"), "перед перезаписью создаётся .bak")

	# Битый файл не роняет игру
	var broken_path := SaveService.slot_path(98)
	var f := FileAccess.open(broken_path, FileAccess.WRITE)
	f.store_string("{ это не json")
	f.close()
	var broken := SaveService.load_slot(98)
	_check(broken.is_empty(), "битый сейв возвращает пустой словарь")
	DirAccess.remove_absolute(broken_path)

	# Миграция v0 → v1
	var old := {"day": 7, "money": 900}
	var migrated := SaveService.migrate(old)
	_eq(int(migrated.get("version", 0)), 2, "миграция поднимает версию до актуальной")
	_eq(int(migrated.get("calendar", {}).get("day", 0)), 7, "миграция переносит day в calendar")

	# Загрузка в GameState
	SaveService.load_game(test_slot)
	_eq(GameState.day, 42, "загрузка восстанавливает день")
	_eq(GameState.money, 12_500, "загрузка восстанавливает баланс")
	SaveService.delete_slot(test_slot)


# ---------------------------------------------------------------- экономика
func _suite_economy() -> void:
	_suite("экономика")
	GameState.reset_runtime()
	GameState.money = 1000
	_check(GameState.can_afford(500), "хватает на покупку за 500")
	_check(not GameState.can_afford(1500), "не хватает на покупку за 1500")
	GameState.add_money(-1200)
	_eq(GameState.money, -200, "баланс может уйти в минус (софтлок-защита в M3)")
	GameState.add_money(1200)
	_eq(GameState.money, 1000, "доход возвращает баланс")
	_eq(int(Database.balance_value("costs.food_per_dog_day", 0)), 40, "цена корма из balance/economy.json")
	_eq(int(Database.balance_value("income.puppy_show", 0)), 30_000, "цена шоу-щенка из баланса")


# ---------------------------------------------------------------- M3/M4
func _suite_training_families() -> void:
	_suite("тренировки и семьи")
	GameState.new_game(2026)
	var dog := GameState.get_dog(&"dog_0001")
	var command: CommandDef = Database.commands.get(&"cmd_sit")
	_check(dog != null and command != null, "собака и команда найдены")
	if dog == null or command == null:
		return
	dog.energy = 100.0
	var trained := GameState.train_command(dog.id, command.id, &"reward")
	_check(bool(trained["ok"]), "поощрительное обучение проходит")
	_check(float(dog.skills.get("cmd_sit", 0.0)) > 0.0, "навык команды увеличился")
	_check(GameState.training_history.has(String(dog.id)), "история обучения сохраняется")

	var food_before := GameState.food_days
	var purchase := GameState.buy_food(7)
	_check(bool(purchase["ok"]), "покупка кормового запаса проходит")
	_check(GameState.food_days == food_before + 7, "запас корма увеличился")

	var vet_money := GameState.money
	var vet := GameState.vet_visit(dog.id)
	_check(bool(vet["ok"]), "ветеринарный осмотр проходит")
	_check(GameState.money == vet_money - int(Database.balance_value("costs.vet_visit", 600)),
		"осмотр списывает стоимость")

	var family: FamilyTemplate = Database.families.get(&"fam_family_kids")
	_check(family != null, "семья-кандидат загружена")
	if family != null:
		var match_result := MatchingService.match(dog, family)
		_check(match_result.has("score"), "матчинг возвращает совместимость")


# ---------------------------------------------------------------- время
func _suite_time() -> void:
	_suite("время")
	GameState.new_game(4242)
	_eq(GameState.day, 1, "новая игра начинается с дня 1")
	_eq(GameState.alive_dogs().size(), 2, "в новой игре две собаки")
	var adult := GameState.alive_dogs()[0]
	_eq(adult.stage(GameState.day), DogData.Stage.ADULT, "старшая собака — взрослая")

	var before_energy := adult.energy
	TimeService.advance_day(10)
	_eq(GameState.day, 11, "десять дней прошли")
	_eq(GameState.alive_dogs().size(), 2, "никто не потерялся за 10 дней")
	_check(adult.energy >= before_energy - 15.0, "энергия меняется не более чем на 15 за день")
	_check(adult.mood >= 0.0 and adult.mood <= 100.0, "настроение в диапазоне 0..100")
	_check(adult.health >= 0.0 and adult.health <= 100.0, "здоровье в диапазоне 0..100")
	_check(SaveService.has_save(SaveService.AUTOSAVE_SLOT), "после дня есть автосейв")

	# Стадии жизни
	var puppy := _test_dog(&"t_pup", 1)
	_eq(puppy.stage(30), DogData.Stage.PUPPY, "30 дней — щенок")
	_eq(puppy.stage(100), DogData.Stage.TEEN, "100 дней — подросток")
	_eq(puppy.stage(500), DogData.Stage.ADULT, "500 дней — взрослый")
	_eq(puppy.stage(2600), DogData.Stage.SENIOR, "2600 дней — пожилой")


# ---------------------------------------------------------------- данные
func _suite_data() -> void:
	_suite("данные")
	_check(Database.errors.is_empty(), "нет ошибок загрузки данных: %s" % str(Database.errors))
	_check(Database.breeds.size() >= 3, "загружены породы")
	_check(Database.traits.size() >= 10, "загружены черты")
	_check(Database.commands.size() >= 9, "загружены команды")
	_check(not Database.balance.is_empty(), "баланс загружен")
	for id in Database.breeds.keys():
		var breed: DogBreed = Database.breeds[id]
		_check(not breed.base_genome.is_empty(), "у породы %s задан базовый геном" % id)
	_check(ResourceLoader.exists("res://assets/art/ui/btn_wood.png"), "текстура кнопки на месте")
	_check(UIStrings.t("GAME_TITLE", "запасной") != "запасной", "перевод GAME_TITLE загружен")


# ---------------------------------------------------------------- интерфейс
func _suite_ui() -> void:
	_suite("интерфейс")

	# Кнопка — не контейнер: дочерняя подпись не влияет на минимальный размер.
	# Если ширину не задать явно, в HFlow/HBox текст обрезается до нуля.
	for text in ["Поощрение", "Коррекция", "Социальный", "Купить +7 дн."]:
		var btn := UIKit.button(text, &"cup", 24)
		_check(btn.custom_minimum_size.x > 0.0, "у кнопки «%s» задана минимальная ширина" % text)
		var needed := PometTheme.body_font().get_string_size(
			text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24.0).x
		_check(btn.custom_minimum_size.x >= needed,
			"ширина кнопки «%s» вмещает подпись (%.0f >= %.0f)" % [text, btn.custom_minimum_size.x, needed])
		btn.free()

	# replace() обнуляет стек, refresh() — нет: иначе «назад» перестаёт работать.
	# Ловим именно тот шаблон, из-за которого кнопка «назад» умирала:
	# экран перерисовывает сам себя через replace(своё_имя).
	_check(SceneRouter.has_method("refresh"), "у роутера есть refresh() для перерисовки на месте")
	var screens := {
		"training": "res://scripts/ui/training_screen.gd",
		"vet": "res://scripts/ui/vet_screen.gd",
		"shop": "res://scripts/ui/shop_screen.gd",
		"families": "res://scripts/ui/families_screen.gd",
		"settings": "res://scripts/ui/settings_screen.gd",
		"hub": "res://scripts/ui/hub.gd",
	}
	for screen in screens.keys():
		var source := FileAccess.get_file_as_string(screens[screen])
		_check(not source.is_empty(), "читается скрипт экрана %s" % screen)
		var self_replace := 'SceneRouter.replace(&"%s")' % screen
		_check(not source.contains(self_replace),
			"экран %s не сбрасывает историю через replace(сам себя)" % screen)

	# Экран тренировки перерисовывается на месте — выбранный метод должен пережить refresh().
	var training_script: GDScript = load("res://scripts/ui/training_screen.gd")
	var training: Control = training_script.new()
	training.setup({"method": "pressure"})
	_eq(String(training.get("method")), "pressure", "тренировка берёт метод из payload")
	training.setup({})
	_eq(String(training.get("method")), "reward", "без payload метод по умолчанию — поощрение")
	training.free()
	_check(TranslationServer.get_loaded_locales().size() > 0, "локализация подключена")
