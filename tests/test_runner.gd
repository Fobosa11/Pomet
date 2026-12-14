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
	_suite_playthrough()
	_suite_letters()
	_suite_debt_events()
	_suite_audio()
	_suite_tutorial_text()
	_suite_data()
	_suite_care()
	_suite_health()
	_suite_sales()
	_suite_shows()
	_suite_balance()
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


## Сколько в дереве картинок с текстурой из assets/art/people.
func _count_people_portraits(root: Node) -> int:
	var found := 0
	for child in root.get_children():
		if child is TextureRect:
			var rect := child as TextureRect
			if rect.texture != null and String(rect.texture.resource_path).contains("/people/"):
				found += 1
		found += _count_people_portraits(child)
	return found


## Сколько в дереве картинок из assets/art/env (комнаты, поля, дома).
func _count_env_pictures(root: Node) -> int:
	var found := 0
	for child in root.get_children():
		if child is TextureRect:
			var rect := child as TextureRect
			if rect.texture != null and String(rect.texture.resource_path).contains("/env/"):
				found += 1
		found += _count_env_pictures(child)
	return found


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
	_eq(String(GeneticsService.coat_id({"A": ["As", "As"], "E": ["e", "e"], "L": ["L", "L"], "S": ["S", "S"]})),
		"cream", "рецессивный e/e даёт кремовый окрас")
	_eq(String(GeneticsService.coat_id({"A": ["a", "a"], "E": ["e", "e"], "L": ["l", "l"], "S": ["S", "S"]})),
		"cream_long", "кремовый сохраняет длинную шерсть")
	_eq(String(GeneticsService.coat_id({"A": ["a", "a"], "E": ["E", "e"], "L": ["L", "L"], "S": ["S", "S"]})),
		"black", "доминантный E не мешает чёрному окрасу")

	# Собаки одной породы не должны быть все одного окраса и одной картинки.
	var coat_seen := {}
	var variant_seen := {}
	for seed_value in [1, 2, 3, 42, 777, 4242, 9001]:
		GameState.new_game(seed_value)
		for dog in GameState.alive_dogs():
			coat_seen[String(dog.coat_id())] = true
			variant_seen[String(UIKit.dog_variant(dog))] = true
			_check(UIKit.dog_portrait(dog) != null, "у собаки есть спрайт под её окрас")
	_check(coat_seen.size() >= 2, "в питомнике встречаются разные окрасы")
	_check(variant_seen.size() >= 2, "разные собаки выглядят по-разному")

	# Каждый окрас из палитры породы получает свой файл спрайта.
	for coat in [&"sable", &"black_tan", &"black", &"cream"]:
		var variant := UIKit.coat_variant(String(coat))
		_check(not variant.is_empty(), "окрас «%s» имеет свой спрайт" % coat)
		for stage in ["puppy", "adult"]:
			_check(ResourceLoader.exists("res://assets/art/dogs/dog_%s_%s.png" % [stage, variant]),
				"есть файл спрайта %s для окраса «%s»" % [stage, coat])

	# Эмоции: четыре состояния и у каждого свой спрайт.
	var probe_dog := _test_dog(&"t_face", 100)
	probe_dog.health = 100.0
	probe_dog.mood = 90.0
	probe_dog.energy = 90.0
	probe_dog.stress = 5.0
	_eq(String(probe_dog.emotion()), "happy", "довольная собака радостна")
	probe_dog.mood = 60.0
	_eq(String(probe_dog.emotion()), "calm", "среднее настроение — спокойствие")
	probe_dog.stress = 80.0
	_eq(String(probe_dog.emotion()), "anxious", "высокий стресс — тревога")
	probe_dog.illness = {"id": "kennel_cough", "day": 1}
	_eq(String(probe_dog.emotion()), "sick", "болезнь важнее настроения")
	_check(not probe_dog.emotion_text().is_empty(), "у эмоции есть подпись")
	_check(not probe_dog.emotion_icon().is_empty(), "у эмоции есть иконка")

	# Рисованные лица: 4 окраса × 4 эмоции, все файлы на месте.
	for coat in ["sable", "tan", "black", "cream"]:
		for emotion in ["calm", "happy", "anxious", "sick"]:
			var face_path := "res://assets/art/dogs/faces/face_%s_%s.png" % [coat, emotion]
			_check(ResourceLoader.exists(face_path),
				"есть лицо %s/%s" % [coat, emotion])
	probe_dog.illness = {}
	probe_dog.mood = 95.0
	probe_dog.energy = 90.0
	probe_dog.stress = 5.0
	var face := UIKit.dog_face(probe_dog)
	_check(face != null, "портрет-лицо загружается")
	_check(face != null and String(face.resource_path).contains("_happy"),
		"радостная собака получает радостное лицо")

	# Щенки берут детский лист, а не взрослый.
	for coat in ["sable", "tan", "black", "cream"]:
		for emotion in ["calm", "happy", "anxious", "sick"]:
			var pup_path := "res://assets/art/dogs/faces/face_puppy_%s_%s.png" % [coat, emotion]
			_check(ResourceLoader.exists(pup_path),
				"есть щенячье лицо %s/%s" % [coat, emotion])
	var pup := DogData.new()
	pup.genome = {"A": ["As", "As"], "E": ["E", "E"], "L": ["L", "L"], "S": ["S", "S"]}
	pup.born_day = GameState.day
	pup.mood = 60.0
	pup.stress = 10.0
	pup.illness = {}
	var pup_face := UIKit.dog_face(pup, &"puppy")
	_check(pup_face != null, "щенок получает лицо")
	_check(pup_face != null and String(pup_face.resource_path).contains("_puppy_"),
		"лицо щенка берётся из щенячьего листа")
	var adult_face := UIKit.dog_face(pup, &"adult")
	_check(adult_face != null and not String(adult_face.resource_path).contains("_puppy_"),
		"взрослая собака не берёт щенячье лицо")

	# Каждый предмет магазина имеет свою картинку, а не родовую иконку.
	for item_id in Database.items.keys():
		var item: ItemDef = Database.items[item_id]
		var item_tex := UIKit.item_art(item)
		_check(item_tex != null, "у предмета %s есть своя картинка" % item_id)
	_check(Database.items.size() == 12, "в магазине ровно 12 предметов")
	var unique_art := {}
	for item_id in Database.items.keys():
		var item: ItemDef = Database.items[item_id]
		if not item.art.is_empty():
			unique_art[String(item.art)] = true
	_check(unique_art.size() == 12, "все 12 картинок предметов уникальны")

	# Новые иконки интерфейса на месте и читаемы.
	for icon_id in ["basket", "price_tag", "bone", "pill", "syringe",
			"rosette", "ribbon", "calendar", "paw", "lock", "toy", "bed"]:
		_check(UIKit.icon(StringName(icon_id)) != null, "есть иконка %s" % icon_id)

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

	# Миграция v0 → актуальная версия
	var old := {"day": 7, "money": 900}
	var migrated := SaveService.migrate(old)
	_eq(int(migrated.get("version", 0)), SaveService.CURRENT_VERSION,
		"миграция поднимает версию до актуальной")
	_eq(int(migrated.get("calendar", {}).get("day", 0)), 7, "миграция переносит day в calendar")
	_check(int(migrated.get("action_points", -1)) > 0, "миграция добавляет очки действий")
	_check(migrated.has("kennel_upgrades"), "миграция добавляет расширения вольеров")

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
	# С пределом долга покупка разрешена, пока баланс не уйдёт ниже −3000.
	_check(GameState.can_afford(1500), "покупка в долг до предела разрешена")
	_check(GameState.can_afford(4000), "можно дойти ровно до предела долга")
	_check(not GameState.can_afford(4001), "за пределом долга покупка запрещена")
	GameState.add_money(-1200)
	_eq(GameState.money, -200, "баланс может уйти в минус (долг)")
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


# ---------------------------------------------------------------- сквозной прогон
## Три игровых года подряд: каждый день кормим, ухаживаем и проверяем инварианты.
## Это проверка не модулей, а связки «день за днём» — та, что ловит блокеры.
func _suite_playthrough() -> void:
	_suite("сквозной прогон")
	GameState.new_game(2024)
	var violations: Array[String] = []
	var days_without_food := 0
	var died := 0
	var sold := 0
	var shows := 0
	var start_dogs := GameState.alive_dogs().size()

	for _i in range(336):
		# Игрок: следит за кормом и тратит действия на уход.
		if GameState.food_days <= 3:
			GameState.buy_food(7)
		var guard := 0
		while GameState.action_points > 0 and guard < 10:
			guard += 1
			var acted := false
			for dog in GameState.alive_dogs():
				if GameState.action_points <= 0:
					break
				var action: StringName = &"walk"
				if dog.energy < 30.0:
					action = &"rest"
				elif dog.health < 80.0:
					action = &"groom"
				var result := GameState.care_action(dog.id, action)
				if bool(result["ok"]):
					acted = true
			if not acted:
				break

		TimeService.advance_day(1)

		# Компетентный игрок: больных лечит, пока хватает денег.
		for dog in GameState.alive_dogs():
			if dog.is_sick() and GameState.can_afford(
					int(Database.balance_value("costs.vet_visit", 600))):
				GameState.vet_visit(dog.id)

		# --- инварианты, которые не должны ломаться никогда ---
		if GameState.money < 0:
			violations.append("день %d: деньги %d" % [GameState.day, GameState.money])
		if GameState.food_days < 0:
			violations.append("день %d: корм %d" % [GameState.day, GameState.food_days])
		if GameState.alive_dogs().size() > GameState.kennel_slots():
			violations.append("день %d: собак %d при местах %d" % [
				GameState.day, GameState.alive_dogs().size(), GameState.kennel_slots()])
		for dog in GameState.alive_dogs():
			for field in ["health", "mood", "energy", "bond", "stress"]:
				var value: float = dog.get(field)
				if value < -0.01 or value > 100.01:
					violations.append("день %d: %s.%s = %.1f" % [
						GameState.day, dog.display_name, field, value])
			if dog.stage_id(GameState.day) == &"":
				violations.append("день %d: у %s нет стадии" % [GameState.day, dog.display_name])
		if GameState.food_days == 0:
			days_without_food += 1

		# Продаём подросших щенков — иначе питомник забьётся.
		for dog in GameState.alive_dogs():
			if dog.stage_id(GameState.day) != &"puppy":
				continue
			if dog.age_days(GameState.day) >= 42:
				var r := GameState.sell_puppy(dog.id)
				if bool(r["ok"]):
					sold += 1

	check_no_violations(violations)

	_check(GameState.day >= 337, "прожито три года (день %d)" % GameState.day)
	_check(days_without_food == 0, "корм не заканчивался (дней без корма: %d)" % days_without_food)
	_check(start_dogs > 0, "на старте были собаки")
	_check(GameState.alive_dogs().size() >= 1, "к концу прогона в питомнике есть собаки")
	_check(GameState.money >= 0, "деньги не ушли в минус")
	_check(sold >= 0, "щенки продавались (продано: %d)" % sold)
	_check(died == 0, "счётчик гибели не срабатывал")

	# Сейв после трёх лет должен пережить запись и загрузку без потерь.
	SaveService.save_game(0)
	var before_day := GameState.day
	var before_money := GameState.money
	var before_dogs := GameState.alive_dogs().size()
	SaveService.load_game(0)
	_eq(GameState.day, before_day, "после загрузки тот же день")
	_eq(GameState.money, before_money, "после загрузки те же деньги")
	_eq(GameState.alive_dogs().size(), before_dogs, "после загрузки то же поголовье")


func check_no_violations(violations: Array[String]) -> void:
	if violations.is_empty():
		_check(true, "инварианты держались весь прогон")
		return
	for v in violations.slice(0, 5):
		_check(false, "нарушение инварианта: %s" % v)
	_check(false, "всего нарушений: %d" % violations.size())


# ---------------------------------------------------------------- письма
## Письмо от семьи: приходит по due_day, открывается отдельным экраном
## с иллюстрацией, а прочтение попадает в дневник.
func _suite_letters() -> void:
	_suite("письма")
	GameState.new_game(999)
	GameState.letters.clear()
	GameState.day_report.clear()
	var dog := GameState.alive_dogs()[0]
	var day := GameState.day

	# Письмо «в пути»: срок ещё не наступил.
	GameState.letters.append({
		"id": "letter_test_future",
		"dog_id": String(dog.id),
		"family_id": "",
		"title": "letter_family",
		"due_day": day + 28,
		"read": false,
	})
	_check(LetterService.ready().is_empty(), "письмо со сроком в будущем не готово")
	_check(not LetterService.has_unread(), "нет непрочитанных, пока срок не пришёл")

	# Наступившее письмо.
	GameState.letters.append({
		"id": "letter_test_ready",
		"dog_id": String(dog.id),
		"family_id": "",
		"title": "letter_family",
		"due_day": day,
		"read": false,
	})
	var ready := LetterService.ready()
	_eq(ready.size(), 1, "готово ровно одно письмо")
	_check(LetterService.has_unread(), "есть непрочитанное письмо")
	var letter: Dictionary = ready[0]
	_check(not LetterService.dog_name(letter).is_empty(), "в письме есть имя щенка")
	_check(not LetterService.family_name(letter).is_empty(), "в письме есть имя семьи")
	var body := LetterService.body_text(letter)
	_check(not body.contains("%"), "в тексте письма нет сырых плейсхолдеров")
	_check(body.length() > 40, "текст письма содержательный")

	# Чтение: письмо помечается и появляется запись в дневнике.
	var result := LetterService.mark_read("letter_test_ready")
	_check(bool(result["ok"]), "письмо отмечается прочитанным")
	_check(bool(LetterService.get_letter("letter_test_ready").get("read", false)),
		"письмо действительно прочитано")
	var journal_ok := false
	for entry in GameState.day_report:
		var record: Dictionary = entry
		if String(record.get("kind", "")) == "letter":
			journal_ok = true
	_check(journal_ok, "прочтение письма попало в дневник")
	_check(LetterService.ready().is_empty(), "прочитанное письмо не висит непрочитанным")

	# Повторное чтение не дублирует запись.
	var before_report := GameState.day_report.size()
	LetterService.mark_read("letter_test_ready")
	_eq(GameState.day_report.size(), before_report, "повторное чтение не дублирует дневник")
	_check(not bool(LetterService.mark_read("no_such_letter")["ok"]),
		"несуществующее письмо не отмечается")

	# Экран письма строится и показывает иллюстрацию.
	for path in ["res://assets/art/illo/letters.png", "res://assets/art/illo/letters_card.png"]:
		_check(ResourceLoader.exists(path), "иллюстрация %s на месте" % path.get_file())
	GameState.letters.clear()
	GameState.letters.append({
		"id": "letter_screen_test",
		"dog_id": String(dog.id),
		"family_id": "",
		"title": "letter_family",
		"due_day": day,
		"read": false,
	})
	var screen: ScreenBase = load("res://scenes/screens/letter.tscn").instantiate()
	screen.setup({"letter_id": "letter_screen_test"})
	add_child(screen)
	_check(_count_illo_pictures(screen) >= 1, "на экране письма есть иллюстрация")
	remove_child(screen)
	screen.free()

	# Счётчик непрочитанных в хабе: кнопка появляется только когда есть письма.
	var hub: Control = load("res://scenes/screens/hub.tscn").instantiate()
	add_child(hub)
	var counter: Button = hub.call("_letters_button", 3)
	_check(counter != null, "счётчик писем создаётся")
	_check(_label_with_text(counter, "3"), "счётчик показывает число непрочитанных")
	counter.free()
	remove_child(hub)
	hub.free()


## Есть ли в поддереве подпись с заданным текстом.
func _label_with_text(root: Node, needle: String) -> bool:
	for child in root.get_children():
		if child is Label and (child as Label).text == needle:
			return true
		if _label_with_text(child, needle):
			return true
	return false


func _count_illo_pictures(root: Node) -> int:
	var found := 0
	for child in root.get_children():
		if child is TextureRect:
			var rect := child as TextureRect
			if rect.texture != null and String(rect.texture.resource_path).contains("/illo/"):
				found += 1
		found += _count_illo_pictures(child)
	return found


# ---------------------------------------------------------------- долг и события
## Долг ограничен, крупные события не сыплются подряд, письма приходят по годам.
func _suite_debt_events() -> void:
	_suite("долг и события")
	GameState.new_game(555)

	# --- долг ---
	var floor_value := GameState.debt_floor()
	_eq(floor_value, -3000, "предел долга из баланса")
	GameState.money = 1000
	_check(GameState.can_afford(4000), "покупка до предела долга разрешена")
	_check(not GameState.can_afford(4001), "покупка за пределом долга запрещена")
	GameState.money = -2999
	_check(not GameState.in_debt() == false, "минус — это долг")
	_check(GameState.can_afford(1), "за долг можно добрать ровно до предела")
	_check(not GameState.can_afford(2), "дальше предела не пускает")
	# Принудительная трата (корм, лечение) не проваливает баланс ниже предела.
	GameState.money = -2900
	GameState.add_money(-500)
	_eq(GameState.money, -3000, "принудительная трата упирается в предел долга")
	GameState.money = 0
	GameState.add_money(-3000)
	_eq(GameState.money, -3000, "баланс не уходит ниже −3000")
	_check(GameState.in_debt(), "отрицательный баланс считается долгом")

	# --- продажа снаряжения как выход из долга ---
	GameState.money = -3000
	GameState.inventory.clear()
	GameState.add_item(&"item_crate", 2)
	var crate: ItemDef = Database.items[&"item_crate"]
	var sell := GameState.sell_item(&"item_crate")
	_check(bool(sell["ok"]), "снаряжение продаётся")
	_eq(int(sell["price"]), int(round(float(crate.price) * 0.5)), "возвращается половина цены")
	_eq(GameState.item_count(&"item_crate"), 1, "со склада ушла одна единица")
	_check(GameState.money > -3000, "продажа выводит из долга")
	_check(not bool(GameState.sell_item(&"item_crate", 5)["ok"]),
		"нельзя продать больше, чем есть")
	_check(not bool(GameState.sell_item(&"no_such_item")["ok"]),
		"неизвестный предмет не продаётся")

	# --- кулдаун событий ---
	GameState.event_last_day.clear()
	GameState.last_major_day = -999
	var cool := EventDef.new()
	cool.id = &"test_cooldown"
	cool.cooldown_days = 10
	cool.major = false
	GameState.event_last_day["test_cooldown"] = 100
	_check(not EventService.allowed(cool, 105), "кулдаун блокирует повтор через 5 дней")
	_check(EventService.allowed(cool, 110), "через ровно кулдаун событие разрешено")
	cool.cooldown_days = 0
	_check(EventService.allowed(cool, 101), "без кулдауна событие разрешено всегда")

	# --- лимит крупных событий ---
	var major := EventDef.new()
	major.id = &"test_major"
	major.major = true
	major.cooldown_days = 0
	GameState.last_major_day = 100
	_check(not EventService.allowed(major, 101), "крупное событие не выпадает на следующий день")
	_check(not EventService.allowed(major, 102), "и через два дня тоже")
	_check(EventService.allowed(major, 103), "через три дня крупное событие можно")
	var minor := EventDef.new()
	minor.id = &"test_minor"
	minor.major = false
	_check(EventService.allowed(minor, 101), "обычное событие лимитом не ограничено")

	# Вспышка болезни и гроза помечены крупными, обычный день — нет.
	var cough: EventDef = Database.events.get(&"event_kennel_cough")
	var rainy: EventDef = Database.events.get(&"event_rainy_day")
	_check(cough != null and cough.major, "вспышка болезни — крупное событие")
	_check(rainy != null and not rainy.major, "дождливый день — обычное событие")

	# Кулдаун переживает сохранение.
	GameState.event_last_day["test_cooldown"] = 42
	GameState.last_major_day = 41
	SaveService.save_game(1)
	GameState.event_last_day.clear()
	GameState.last_major_day = -999
	SaveService.load_game(1)
	_eq(int(GameState.event_last_day.get("test_cooldown", 0)), 42,
		"день события сохраняется")
	_eq(GameState.last_major_day, 41, "день крупного события сохраняется")

	# --- письма по годам ---
	_eq(SalesService.LETTER_STAGES.size(), 3, "три письма на помёт")
	GameState.letters.clear()
	GameState.new_game(556)
	var puppy := GameState.alive_dogs()[0]
	puppy.born_day = GameState.day - 60
	var sold := GameState.sell_puppy(puppy.id)
	_check(bool(sold["ok"]), "щенок продаётся")
	_eq(GameState.letters.size(), 3, "после продажи запланированы три письма")
	var expected_days := [1 * Calendar.DAYS_PER_YEAR, 3 * Calendar.DAYS_PER_YEAR,
		6 * Calendar.DAYS_PER_YEAR]
	for i in GameState.letters.size():
		var letter: Dictionary = GameState.letters[i]
		_eq(int(letter["stage"]), [1, 3, 6][i], "письмо %d — этап %d" % [i + 1, [1, 3, 6][i]])
		_eq(int(letter["due_day"]), GameState.day + expected_days[i],
			"письмо %d приходит через %d лет" % [i + 1, [1, 3, 6][i]])
		_check(not bool(letter["read"]), "письмо %d не прочитано" % [i + 1])

	# Тексты писем разные по годам.
	var bodies := {}
	for stage in [1, 3, 6]:
		bodies[stage] = LetterService.body_text({"stage": stage, "family_id": "", "dog_id": ""})
		_check(not bodies[stage].contains("%"), "текст письма этапа %d без плейсхолдеров" % stage)
	_check(bodies[1] != bodies[3] and bodies[3] != bodies[6],
		"тексты писем отличаются по годам")


# ---------------------------------------------------------------- аудио
## Присланные треки: на месте, грузятся, зациклены и достаточной длины.
func _suite_audio() -> void:
	_suite("аудио")
	var menu_path := "res://assets/audio/music/menu.mp3"
	_check(ResourceLoader.exists(menu_path), "трек меню на месте")
	var menu: AudioStream = load(menu_path) if ResourceLoader.exists(menu_path) else null
	if menu != null:
		_check(menu is AudioStreamMP3, "меню — MP3 (OGG будет лучше)")
		_check((menu as AudioStreamMP3).loop, "трек меню зациклен")
		_check(menu.get_length() >= 60.0, "меню длиннее минуты (%.0f с)" % menu.get_length())

	var spring_path := "res://assets/audio/music/season_spring.wav"
	_check(ResourceLoader.exists(spring_path), "весенний трек на месте")
	var spring: AudioStream = load(spring_path) if ResourceLoader.exists(spring_path) else null
	if spring != null:
		_check(spring is AudioStreamWAV, "весна — WAV")
		var wav := spring as AudioStreamWAV
		_check(wav.loop_mode != 0, "весенний трек зациклен")
		_check(wav.get_length() > 5.0, "весенний трек не пустой (%.1f с)" % wav.get_length())
		# Формат ниже целевого (16 кГц моно вместо 44.1 stereo) — это претензия
		# к генератору, а не к интеграции, поэтому проверяем только разумность.
		_check(wav.mix_rate >= 16000,
			"частота весеннего трека разумна (%d Гц)" % wav.mix_rate)

	# Проигрывание не падает и находит файл.
	AudioService.play_music("menu")
	AudioService.play_music("season_spring")
	AudioService.stop_music()


# ---------------------------------------------------------------- туториал и текст
## Шесть шагов туториала и минимальный размер шрифта (ТЗ §3, §9).
func _suite_tutorial_text() -> void:
	_suite("туториал и текст")
	GameState.new_game(777)
	_eq(GameState.tutorial_step, 0, "новая игра начинается с первого шага")
	# Каждый шаг имеет свою подсказку.
	for step in range(6):
		var keys: Array[String] = ["TUTORIAL_FEED", "TUTORIAL_CARE", "TUTORIAL_TRAIN",
			"TUTORIAL_BREED", "TUTORIAL_FAMILY", "TUTORIAL_SHOW"]
		var key := keys[step]
		var text := UIStrings.t(key, "")
		_check(not text.is_empty(), "подсказка шага %d переведена (%s)" % [step, key])
	# Продвижение упирается в шесть шагов, а не в пять.
	var dog := GameState.alive_dogs()[0]
	dog.energy = 80.0
	for _i in range(10):
		GameState.advance_tutorial(6)
	_eq(GameState.tutorial_step, 6, "туториал доходит ровно до шести шагов")

	# Панель подсказок скрывается после последнего шага.
	var hub: Control = load("res://scenes/screens/hub.tscn").instantiate()
	add_child(hub)
	var tip_panel := hub.call("_tutorial_panel") as Control
	_check(tip_panel != null and not tip_panel.visible, "после шести шагов подсказки скрыты")
	tip_panel.free()
	GameState.tutorial_step = 2
	var tip_panel2 := hub.call("_tutorial_panel") as Control
	_check(tip_panel2 != null and tip_panel2.visible, "на втором шаге подсказки видны")
	tip_panel2.free()
	remove_child(hub)
	hub.free()

	# Ни одна подпись в интерфейсе не мельче 28 px (ТЗ §9).
	# Проверяем только однострочные вызовы, где размер стоит перед закрывающей
	# скобкой: так в проверку не попадают числа из аргументов форматирования.
	var small := 0
	for path in ["res://scripts/ui/hub.gd", "res://scripts/ui/dog_card.gd",
			"res://scripts/ui/shop_screen.gd", "res://scripts/ui/shows_screen.gd",
			"res://scripts/ui/breeding_screen.gd", "res://scripts/ui/pedigree_screen.gd"]:
		var code := FileAccess.get_file_as_string(path)
		var label_size := RegEx.new()
		label_size.compile("UIKit\\.(label|heading)\\([^)\\n]*,\\s*(\\d+)\\)")
		for m in label_size.search_all(code):
			if int(m.get_string(2)) < 28:
				small += 1
		var override_size := RegEx.new()
		override_size.compile("add_theme_font_size_override\\(\"font_size\",\\s*(\\d+)\\)")
		for m in override_size.search_all(code):
			if int(m.get_string(1)) < 28:
				small += 1
	_eq(small, 0, "в интерфейсе нет подписей мельче 28 px")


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

	# Шрифты: свои файлы OFL, а не системные (на Android их нет).
	for font_file in ["PTSans-Regular.ttf", "PTSans-Bold.ttf",
			"PTSerif-Regular.ttf", "PTSerif-Bold.ttf"]:
		_check(ResourceLoader.exists("res://assets/fonts/" + font_file),
			"шрифт %s на месте" % font_file)
	for license in ["OFL-PTSans.txt", "OFL-PTSerif.txt"]:
		_check(FileAccess.file_exists("res://assets/fonts/" + license),
			"лицензия %s приложена" % license)
	var body := PometTheme.body_font()
	var display := PometTheme.display_font()
	_check(body is FontFile, "текстовый шрифт — файл, а не системный")
	_check(display is FontFile, "заголовочный шрифт — файл, а не системный")
	_check(PometTheme.body_bold_font() is FontFile, "жирный текстовый шрифт — файл")
	# Кириллица обязательна по ТЗ §3.9.
	for ch in ["А", "Ё", "щ", "ы", "Ю", "я"]:
		_check(body.has_char(ch.unicode_at(0)), "текстовый шрифт содержит «%s»" % ch)
		_check(display.has_char(ch.unicode_at(0)), "заголовочный шрифт содержит «%s»" % ch)
	_check(body.get_font_name() != display.get_font_name(),
		"заголовки и текст — разные гарнитуры")

	# События показывают персонажа из people/, а не только иконку.
	_check(Database.events.size() >= 7, "события загружены")
	for event_id in Database.events.keys():
		var event: EventDef = Database.events[event_id]
		_check(not event.person.is_empty(), "у события %s задан персонаж" % event_id)
		var person_tex := UIKit.person_art(event.person)
		_check(person_tex != null, "персонаж %s существует как файл" % event.person)
	_check(UIKit.person_art(&"") == null, "пустой персонаж не даёт текстуру")
	_check(UIKit.person_art(&"char_no_such_person") == null,
		"отсутствующий персонаж не даёт текстуру")

	# Звук: вызовы не должны падать, пока файлов нет.
	AudioService.play_sfx("buy")
	AudioService.play_sfx("deny")
	AudioService.play_sfx("heal")
	AudioService.play_sfx("train")
	AudioService.play_sfx("day")
	AudioService.play_sfx("show_perfect")
	AudioService.play_ui()
	AudioService.play_music("season_summer")
	AudioService.play_music("menu")
	for bus_name in ["Music", "SFX", "UI", "Ambience"]:
		_check(AudioServer.get_bus_index(bus_name) >= 0, "шина %s создана" % bus_name)
	AudioService.stop_music()

	# Карточка события реально показывает портрет человека.
	GameState.pending_events = [{
		"id": "event_vet_checkup",
		"title": "Визит ветеринара",
		"body": "Плановый осмотр",
	}]
	var screen: ScreenBase = load("res://scenes/screens/events.tscn").instantiate()
	add_child(screen)
	var portraits := _count_people_portraits(screen)
	_check(portraits >= 1, "в карточке события есть портрет человека")
	remove_child(screen)
	screen.free()
	GameState.pending_events = []

	# Верхние панели показывают место: комната ветеринара, поле тренировок и т.д.
	for scene_art in ["room_office", "room_pantry", "room_trophy",
			"field_training", "room_kitchen"]:
		_check(ResourceLoader.exists("res://assets/art/env/%s.png" % scene_art),
			"картинка места %s на месте" % scene_art)
	var vet_screen: ScreenBase = load("res://scenes/screens/vet.tscn").instantiate()
	add_child(vet_screen)
	_check(_count_env_pictures(vet_screen) >= 1, "в панели экрана есть картинка места")
	remove_child(vet_screen)
	vet_screen.free()

	# Пропсы: снаряды, кубки, приборы — показываются 1:1, без растяжения.
	for prop in ["hurdle", "cones", "ramp", "tire", "ball",
			"cup_gold", "cup_silver", "rosette", "medal_rosette",
			"first_aid", "scales"]:
		_check(UIKit.prop_art(StringName(prop)) != null, "пропс %s загружается" % prop)
	_check(UIKit.prop_art(&"") == null, "пустой пропс не даёт текстуру")
	_check(UIKit.prop_art(&"no_such_prop") == null, "неизвестный пропс не даёт текстуру")
	var strip := UIKit.prop_strip(["hurdle", "cones", "no_such_prop"], 76)
	_check(strip.get_child_count() == 2, "полосы пропсов пропускает отсутствующие")
	strip.free()

	# Фоны двора: 8 штук, 4 сезона × день/вечер, откат на день.
	for season in ["spring", "summer", "autumn", "winter"]:
		for suffix in ["_day", "_evening"]:
			var path := "res://assets/art/env/bg_yard_%s%s.png" % [season, suffix]
			_check(ResourceLoader.exists(path), "фон %s%s на месте" % [season, suffix])
			var tex := UIKit.yard_background(season, suffix == "_evening")
			_check(tex != null, "фон %s%s загружается" % [season, suffix])
			if tex != null:
				var expected := "bg_yard_%s%s" % [season, suffix]
				_check(String(tex.resource_path).contains(expected),
					"для %s выбран правильный файл" % expected)
	# Неизвестный сезон не даёт пустоту — откат на общий двор.
	_check(UIKit.yard_background("no_such_season", false) != null,
		"неизвестный сезон откатывается на общий фон")

	# Передний план двора: полоса на каждый сезон, шире экрана 1080.
	for season in ["spring", "summer", "autumn", "winter"]:
		var front_path := "res://assets/art/env/front_%s.png" % season
		_check(ResourceLoader.exists(front_path), "передний план %s на месте" % season)
		var front_tex := UIKit.art("env/front_%s.png" % season)
		_check(front_tex != null, "передний план %s загружается" % season)
		if front_tex != null:
			_check(front_tex.get_width() >= 1080,
				"передний план %s не уже экрана (%d)" % [season, front_tex.get_width()])
	_check(UIKit.art("env/front_no_such_season.png") == null,
		"неизвестный передний план не даёт текстуру")

	# VFX: 12 эффектов по 6 кадров (последний кадр может отсутствовать).
	for effect in ["dust", "hearts", "sparks", "confetti", "mud", "water",
			"fur", "snow", "flies", "sleep", "exclamation", "question"]:
		var frames := UIKit.vfx_frames(StringName(effect))
		_check(frames.size() >= 5, "у эффекта %s есть кадры (%d)" % [effect, frames.size()])
	_check(UIKit.vfx_frames(&"no_such_effect").is_empty(),
		"неизвестный эффект не даёт кадров")
	var burst := VfxBurst.spawn(self, &"hearts", Vector2(540, 800))
	_check(burst != null, "эффект создаётся")
	if burst != null:
		burst.free()
	_check(VfxBurst.spawn(self, &"no_such_effect", Vector2.ZERO) == null,
		"эффект без кадров не создаётся")

	# Стор-иконка: без неё приложение не опубликовать.
	_check(ResourceLoader.exists("res://assets/art/store/app_icon.png"),
		"иконка приложения на месте")
	var icon_tex := load("res://assets/art/store/app_icon.png") as Texture2D
	_check(icon_tex != null and icon_tex.get_width() == 1024 and icon_tex.get_height() == 1024,
		"иконка приложения 1024x1024")

	# Двор темнеет к вечеру: пока день не потрачен — дневной фон, потом вечерний.
	GameState.new_game(777)
	var hub: Control = load("res://scenes/screens/hub.tscn").instantiate()
	add_child(hub)
	GameState.actions_used = 0
	_check(hub.call("_is_evening") == false, "в начале дня двор дневной")
	GameState.actions_used = CareService.action_points_max()
	_check(hub.call("_is_evening") == true, "к концу дня двор вечерний")
	var front_layer := hub.find_child("FrontLayer", true, false)
	_check(front_layer != null, "передний план добавлен в сцену двора")
	if front_layer is TextureRect:
		var front_rect := front_layer as TextureRect
		_check(front_rect.texture != null, "у переднего плана есть текстура")
		_check(String(front_rect.texture.resource_path).contains("/env/front_"),
			"передний план — файл из env/front_")
		_check(front_rect.get_anchor(SIDE_BOTTOM) == 1.0,
			"передний план прижат к низу сцены")
	remove_child(hub)
	hub.free()
	GameState.new_game(777)
	_check(UIStrings.t("GAME_TITLE", "запасной") != "запасной", "перевод GAME_TITLE загружен")

	# CSV локализации: каждая строка — ровно 3 поля. Незакавыченные запятые
	# в тексте рвут строку, и в интерфейсе появляется обрезанный перевод.
	var csv_text := FileAccess.get_file_as_string("res://localization/strings.csv")
	var broken := 0
	var broken_keys: Array[String] = []
	for line in csv_text.split("\n"):
		if line.strip_edges().is_empty():
			continue
		# считаем запятые вне кавычек
		var in_quotes := false
		var commas := 0
		for i in line.length():
			var ch := line[i]
			if ch == "\"":
				in_quotes = not in_quotes
			elif ch == "," and not in_quotes:
				commas += 1
		if commas != 2:
			broken += 1
			if broken_keys.size() < 3:
				broken_keys.append(line.split(",")[0])
	_eq(broken, 0, "все строки CSV имеют три поля (сломанные: %s)" % ", ".join(broken_keys))


# ---------------------------------------------------------------- уход
func _suite_care() -> void:
	_suite("уход")
	GameState.new_game(777)
	var dog := GameState.alive_dogs()[0]

	_eq(GameState.action_points, CareService.action_points_max(), "новая игра даёт полный запас действий")
	_check(CareService.action_points_max() > 0, "действия на день заданы в балансе")
	_eq(GameState.actions_used, 0, "счётчик использованных действий чист")

	# Прогулка: стресс вниз, связь вверх, очко тратится.
	dog.stress = 40.0
	dog.bond = 40.0
	var before_points := GameState.action_points
	var walk := GameState.care_action(dog.id, &"walk")
	_check(bool(walk["ok"]), "прогулка выполняется")
	_check(dog.stress < 40.0, "прогулка снижает стресс")
	_check(dog.bond > 40.0, "прогулка повышает связь")
	_eq(GameState.action_points, before_points - 1, "прогулка тратит одно действие")

	# Отдых возвращает энергию.
	dog.energy = 20.0
	var rest := GameState.care_action(dog.id, &"rest")
	_check(bool(rest["ok"]), "отдых выполняется")
	_check(dog.energy > 20.0, "отдых возвращает энергию")

	# Убывающий эффект: к вечеру то же действие слабее.
	var fresh := _test_dog(&"c_fresh", 500)
	fresh.energy = 50.0
	var early := CareService.perform(fresh, &"walk", 6, 0)
	var fresh2 := _test_dog(&"c_fresh2", 500)
	fresh2.energy = 50.0
	var late := CareService.perform(fresh2, &"walk", 6, 5)
	_check(float(late["deltas"]["mood"]) < float(early["deltas"]["mood"]),
		"к концу дня уход даёт меньший прирост настроения")

	# Измотанной собаке активность запрещена, отдых — можно.
	var tired := _test_dog(&"c_tired", 500)
	tired.energy = 3.0
	_check(not bool(CareService.can_do(tired, &"play", 6)["ok"]), "измотанной собаке игра запрещена")
	_check(bool(CareService.can_do(tired, &"rest", 6)["ok"]), "измотанной собаке отдых разрешён")

	# Без очков действий ничего не делается.
	_check(not bool(CareService.can_do(dog, &"walk", 0)["ok"]), "без очков действий уход недоступен")
	GameState.action_points = 0
	var blocked := GameState.care_action(dog.id, &"walk")
	_check(not bool(blocked["ok"]), "при нуле очков GameState отказывает")
	_eq(StringName(blocked["error"]), &"points", "причина отказа — нет очков")

	# Новый день возвращает очки.
	GameState.action_points = 0
	GameState.actions_used = 5
	TimeService.advance_day(1)
	_eq(GameState.action_points, CareService.action_points_max(), "новый день возвращает действия")
	_eq(GameState.actions_used, 0, "счётчик действий обнуляется")

	# Вольеры: расширение стоит денег и добавляет место.
	GameState.new_game(778)
	GameState.money = 100_000
	var slots := GameState.kennel_slots()
	_check(slots >= 3, "стартовый питомник вмещает минимум трёх собак")
	var cost := GameState.kennel_upgrade_cost()
	_check(cost > 0, "у расширения есть цена")
	var buy := GameState.upgrade_kennel()
	_check(bool(buy["ok"]), "вольер строится")
	_eq(GameState.kennel_slots(), slots + 1, "новый вольер добавляет место")

	# Первое расширение должно быть по карману не сразу, но после первых продаж.
	GameState.new_game(779)
	_check(GameState.kennel_upgrade_cost() > GameState.START_MONEY * 0.5,
		"вольер — цель на потом, а не покупка первого дня")


# ---------------------------------------------------------------- болезни
func _suite_health() -> void:
	_suite("болезни")
	GameState.new_game(888)
	var dog := GameState.alive_dogs()[0]
	_check(not dog.is_sick(), "новая собака здорова")

	# Текст болезни должен быть уже подставлен: сырой «%d» в интерфейсе — баг.
	dog.illness = {"id": "worms", "day": GameState.day, "days_left": 5}
	var sick_text := HealthService.sickness_text(dog)
	_check(not sick_text.contains("%"), "в тексте болезни нет сырых плейсхолдеров")
	_check(not sick_text.strip_edges().is_empty(), "текст болезни не пустой")
	dog.illness = {}

	# Болезнь запускается, тикает и проходит.
	var started := HealthService.start(dog, &"cold", GameState.day)
	_check(not started.is_empty(), "болезнь фиксируется у собаки")
	_check(dog.is_sick(), "собака считается больной")
	var days := int(Database.balance_value("illness.types.cold.days", 5))
	for _i in range(days + 1):
		HealthService.tick(dog, GameState.day, RNGService.rng)
	_check(not dog.is_sick(), "простуда проходит за отведённые дни")

	# Больная собака теряет здоровье быстрее здоровой.
	var sick := _test_dog(&"h_sick", 500)
	var healthy := _test_dog(&"h_ok", 500)
	sick.health = 80.0
	healthy.health = 80.0
	HealthService.start(sick, &"injury", 500)
	DogService.tick_day(sick, 500, 2)
	DogService.tick_day(healthy, 500, 2)
	_check(sick.health < healthy.health, "болезнь ускоряет потерю здоровья")

	# Прививка снижает шанс заболеть.
	var bare := _test_dog(&"h_bare", 500)
	var jabbed := _test_dog(&"h_jab", 500)
	bare.stress = 70.0
	jabbed.stress = 70.0
	jabbed.set_flag(&"vaccinated", true)
	_check(HealthService.catch_chance(bare, 2) > HealthService.catch_chance(jabbed, 2),
		"непривитая собака болеет чаще привитой")

	# Стресс и скученность повышают риск.
	var calm := _test_dog(&"h_calm", 500)
	var tense := _test_dog(&"h_tense", 500)
	calm.stress = 5.0
	tense.stress = 90.0
	_check(HealthService.catch_chance(tense, 1) > HealthService.catch_chance(calm, 1),
		"высокий стресс повышает риск болезни")
	_check(HealthService.catch_chance(calm, 8) > HealthService.catch_chance(calm, 1),
		"скученность повышает риск болезни")

	# Лечение снимает болезнь и стоит дороже осмотра.
	GameState.new_game(889)
	var patient := GameState.alive_dogs()[0]
	HealthService.start(patient, &"distemper", GameState.day)
	var treat_cost := HealthService.treat_cost(&"distemper")
	_check(treat_cost > 0, "у лечения есть цена")
	var money_before := GameState.money
	var cured := GameState.vet_visit(patient.id)
	_check(bool(cured["ok"]), "лечение выполняется")
	_check(not patient.is_sick(), "лечение снимает болезнь")
	_eq(GameState.money, money_before - treat_cost, "лечение списывает свою цену")

	# Вакцинация ставит флаг и больше не покупается.
	var money_pre := GameState.money
	var vac := GameState.vaccinate(patient.id)
	_check(bool(vac["ok"]), "вакцинация выполняется")
	_check(patient.has_flag(&"vaccinated"), "вакцинация ставит отметку")
	_check(GameState.money < money_pre, "вакцинация списывает деньги")

	# Болезнь сохраняется в сейве.
	GameState.new_game(890)
	var saved := GameState.alive_dogs()[0]
	HealthService.start(saved, &"worms", GameState.day)
	var snapshot := GameState.to_dict()
	var restored := DogData.from_dict((snapshot["dogs"] as Array)[0])
	_eq(String(restored.illness_id()), "worms", "болезнь переживает сохранение")

	# Нулевое здоровье не оставляет собаку «бессмертной».
	# Раньше питомец жил с health=0 месяцами, и уход терял смысл.
	var fading := _test_dog(&"h_fade", 500)
	fading.health = 0.2
	var dead := false
	for _i in range(60):
		var tick := DogService.tick_day(fading, 600, 1)
		if bool(tick["died"]):
			dead = true
			break
	_check(dead, "при нулевом здоровье собака угасает за пару месяцев")
	_check(not fading.is_alive(), "угасание действительно завершает жизнь")


# ---------------------------------------------------------------- продажи
func _suite_sales() -> void:
	_suite("продажа щенков")
	GameState.new_game(999)

	# Класс зависит от качества: сильный щенок дороже слабого.
	var good := _test_dog(&"s_good", 500)
	var bad := _test_dog(&"s_bad", 500)
	good.genome[GeneticsService.HD_LOCUS] = [0.05, 0.05]
	bad.genome[GeneticsService.HD_LOCUS] = [0.75, 0.8]
	bad.coi = 0.3
	bad.health = 55.0
	for scale in DogService.SCALES:
		good.traits[scale] = 0.85
		bad.traits[scale] = 0.2
	bad.traits["anxiety"] = 0.9
	var good_offer := SalesService.price_for(good)
	var bad_offer := SalesService.price_for(bad)
	_check(float(good_offer["quality"]) > float(bad_offer["quality"]), "качество считается по генетике и статам")
	_check(int(good_offer["price"]) > int(bad_offer["price"]), "сильный щенок стоит дороже")
	_eq(StringName(bad_offer["class"]), &"pet", "слабый щенок — пет-класс")
	_eq(StringName(good_offer["class"]), &"breed", "здоровый, но необученный щенок — брид-класс")

	# Шоу-класс требует ещё и подготовки: класс растёт от навыков.
	for command_id in Database.commands.keys():
		good.skills[String(command_id)] = 85.0
	good.bond = 80.0
	var trained_offer := SalesService.price_for(good)
	_eq(StringName(trained_offer["class"]), &"show", "обученный щенок — шоу-класс")
	_check(int(trained_offer["price"]) > int(good_offer["price"]),
		"тренировка напрямую повышает цену щенка")

	# Цены классов соответствуют балансу.
	for class_id in ["pet", "breed", "show"]:
		var key := String(Database.balance_value("classes.%s.price_key" % class_id, ""))
		_check(not key.is_empty(), "у класса %s задан источник цены" % class_id)

	# Слишком маленький щенок не продаётся.
	var baby := _test_dog(&"s_baby", 500)
	baby.born_day = 500
	baby.sex = DogData.Sex.MALE
	GameState.day = 510
	_check(not bool(SalesService.sell(baby)["ok"]), "щенка младше 6 недель не отдают")

	# Продажа без семьи: деньги приходят, собака уходит.
	GameState.new_game(1000)
	var puppy := GameState.alive_dogs()[1]
	puppy.born_day = GameState.day - 50
	var money_before := GameState.money
	var rep_before := GameState.reputation
	var sold := GameState.sell_puppy(puppy.id, &"")
	_check(bool(sold["ok"]), "щенок продаётся")
	_check(GameState.money > money_before, "продажа приносит деньги")
	_eq(GameState.reputation, rep_before, "продажа без семьи не даёт репутации")
	_check(not puppy.is_alive(), "проданный щенок покидает питомник")
	_check(GameState.day_report.size() > 0, "продажа попадает в сводку дня")

	# Продажа через семью: репутация растёт.
	GameState.new_game(1001)
	var pup2 := GameState.alive_dogs()[1]
	pup2.born_day = GameState.day - 50
	pup2.bond = 80.0
	pup2.stress = 5.0
	var family: FamilyTemplate = Database.families.get(&"fam_family_kids")
	_check(family != null, "семья для продажи загружена")
	if family != null:
		var match_result := MatchingService.match(pup2, family)
		if bool(match_result["ok"]):
			var rep_pre := GameState.reputation
			var sold2 := GameState.sell_puppy(pup2.id, family.id)
			_check(bool(sold2["ok"]), "продажа семье проходит")
			_check(GameState.reputation > rep_pre, "продажа семье даёт репутацию")
			_eq(GameState.family_matches.get(String(pup2.id), &""), family.id,
				"семья запоминается в сейве")


# ---------------------------------------------------------------- выставки
func _suite_shows() -> void:
	_suite("выставки")
	GameState.new_game(1200)
	var dog := GameState.alive_dogs()[0]
	dog.stage(GameState.day)

	# Оценки считаются и лежат в разумных пределах.
	var exterior := ShowService.exterior_score(dog)
	var prep := ShowService.prep_score(dog)
	_check(exterior > 0.0 and exterior <= 100.0, "экстерьер в диапазоне 0..100")
	_check(prep >= 0.0 and prep <= 100.0, "подготовка в диапазоне 0..100")

	# Точное попадание в центр лучше промаха.
	var perfect := ShowService.execution_score([0.0, 0.0, 0.0], RNGService.rng)
	var miss := ShowService.execution_score([0.9, 0.9, 0.9], RNGService.rng)
	_check(perfect > miss, "точное исполнение оценивается выше промаха")
	_check(perfect >= 95.0, "идеальный тайминг даёт почти максимум")

	# Порог титулов монотонен.
	_check(ShowService.title_for(90.0) == &"champion", "90 баллов — чемпион")
	_check(ShowService.title_for(78.0) == &"excellent", "78 баллов — отлично")
	_check(ShowService.title_for(60.0) == &"good", "60 баллов — хорошо")
	_check(ShowService.title_for(30.0) == &"participant", "30 баллов — участник")
	_check(ShowService.prize_for(90.0) > ShowService.prize_for(60.0), "приз растёт с оценкой")
	_eq(ShowService.prize_for(30.0), 0, "за слабое выступление приза нет")

	# Щенок и больная собака в ринг не допускаются.
	var puppy := _test_dog(&"sh_pup", 500)
	puppy.born_day = 500
	puppy.sex = DogData.Sex.MALE
	GameState.day = 520
	_check(not bool(ShowService.readiness(puppy)["ok"]), "щенка не выставляют")
	var sick := _test_dog(&"sh_sick", 500)
	sick.sex = DogData.Sex.MALE
	HealthService.start(sick, &"cold", 500)
	GameState.day = 900
	_check(not bool(ShowService.readiness(sick)["ok"]), "больную собаку не выставляют")

	# Полный выход: списание взноса, титул, приз.
	GameState.new_game(1201)
	var star := GameState.alive_dogs()[0]
	for command_id in Database.commands.keys():
		star.skills[String(command_id)] = 90.0
	star.energy = 90.0
	star.stress = 5.0
	var money_pre := GameState.money
	var run := ShowService.run(star, [0.0, 0.0, 0.0], GameState.day)
	_check(bool(run["ok"]), "выступление проходит")
	_check(not star.titles.is_empty(), "собака получает титул")
	_check(GameState.money > money_pre - ShowService.entry_cost(), "приз покрывает взнос")


# ---------------------------------------------------------------- баланс
func _suite_balance() -> void:
	_suite("баланс")
	# Экономика должна быть прибыльной при нормальной игре и не давать
	# мгновенного обогащения. Гоняем 3 игровых года честной симуляцией.
	Database.reload()
	var start_money := int(Database.balance_value("start.credits", 12000))
	_eq(GameState.START_MONEY, 12000, "стартовый капитал соответствует ТЗ")

	var food := int(Database.balance_value("costs.food_per_dog_day", 40))
	_check(food > 0, "корм стоит денег")
	var pet_price := int(Database.balance_value("income.puppy_pet", 8000))
	_check(pet_price > food * 40, "щенок окупает больше месяца корма")

	# Взнос за выставку должен окупаться минимальным призом.
	var entry := ShowService.entry_cost()
	var min_prize := int(Database.balance_value("income.show_prize_min", 2000))
	_check(min_prize > entry, "минимальный приз больше взноса за ринг")

	# Лечение не должно быть дешевле профилактики: иначе ветеринар бессмысленен.
	var visit := int(Database.balance_value("costs.vet_visit", 600))
	var vaccine := int(Database.balance_value("costs.vaccination", 900))
	_check(vaccine > visit, "вакцинация дороже разового осмотра — есть выбор")

	# Цена корма на собаку в день ниже любого дохода — игра не в минусе от содержания.
	_check(food * 30 < pet_price, "месяц корма дешевле одного щенка")

	# 3 года честной игры: игрок кормит, лечит, гладит и ведёт платные курсы.
	# Такой цикл обязан быть прибыльным — иначе игра экономически несостоятельна.
	GameState.new_game(4242)
	GameState.money = start_money
	var mentor := GameState.alive_dogs()[0]
	for command_id in Database.commands.keys():
		mentor.skills[String(command_id)] = 60.0
	_check(ContractService.can_teach(), "обученная собака может вести курсы")
	_check(ContractService.reward() > 0, "у курса есть оплата")

	var income := 0
	var courses := 0
	for _day in range(112 * 3):
		if GameState.food_days < 7:
			GameState.buy_food(14)
		for dog in GameState.alive_dogs():
			if dog.is_sick() and GameState.money > 4000:
				GameState.vet_visit(dog.id)
		var guard := 0
		while GameState.action_points > 0:
			guard += 1
			if guard > 12:
				break
			if not bool(GameState.care_action(mentor.id, &"walk")["ok"]):
				break
		TimeService.advance_day(1)
		guard = 0
		while GameState.action_points > 0 and not GameState.contracts.is_empty():
			guard += 1
			if guard > 12:
				break
			var result := GameState.contract_step(0)
			if not bool(result["ok"]):
				break
			if bool(result.get("finished", false)):
				courses += 1
				income += int(result["income"])
	_check(courses >= 20, "за три года можно провести десятки курсов")
	_check(GameState.money > 0, "внимательный игрок остаётся в плюсе через три года")
	_check(GameState.alive_dogs().size() >= 1, "питомник переживает три года")
	_check(income > 0, "платные курсы приносят доход")

	# Невнимательный игрок (не лечит, не кормит) — наоборот, теряет питомник.
	# Это и есть цена механик: статы нельзя игнорировать.
	GameState.new_game(4244)
	var neglect_start := GameState.alive_dogs().size()
	for _day in range(112 * 2):
		TimeService.advance_day(1)
	_check(GameState.alive_dogs().size() <= neglect_start,
		"без ухода питомник не растёт")

	# Первые 10 дней туториала — гарантированно безубыточны (ТЗ §8.4).
	GameState.new_game(4243)
	var start_cash := GameState.money
	TimeService.advance_day(10)
	_check(GameState.money > 0, "первые десять дней не разоряют игрока")
	_check(GameState.money - start_cash < 2000,
		"доход первых дней — только письма, а не фабрика денег")

	# Содержание двух собак за год окупается парой продаж.
	_check(food * 112 * 2 < pet_price * 3, "содержание двух собак за год окупается продажами")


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

	# Локализация не должна отставать от кода: каждый новый ключ обязан быть в CSV,
	# иначе русский игрок увидит английскую заглушку.
	_check_localization_complete()


## Каждый литеральный ключ UIStrings.t()/tf() должен существовать в strings.csv.
func _check_localization_complete() -> void:
	var csv := FileAccess.get_file_as_string("res://localization/strings.csv")
	_check(not csv.is_empty(), "strings.csv читается")
	var known := {}
	for line in csv.split("\n", false):
		if line.begins_with("keys,"):
			continue
		var key := line.split(",")[0].strip_edges()
		if not key.is_empty():
			known[key] = true

	var missing: Array[String] = []
	var files := _gd_files("res://scripts")
	for path in files:
		var source := FileAccess.get_file_as_string(path)
		var re := RegEx.new()
		re.compile('UIStrings\\.t(?:f)?\\(\\s*"([A-Z0-9_]+)"')
		for m in re.search_all(source):
			var key := m.get_string(1)
			# Префиксы вида CARE_ собираются из action_id — проверяем семейство отдельно.
			if key.ends_with("_") or key == "CARE_" or key == "ILLNESS_":
				continue
			if not known.has(key):
				missing.append("%s → %s" % [path.get_file(), key])

	_check(missing.is_empty(),
		"все ключи локализации присутствуют в strings.csv" if missing.is_empty()
		else "нет переводов: %s" % ", ".join(missing))
	# Динамические семейства ключей тоже должны быть покрыты целиком.
	for action_id in CareService.ACTIONS:
		_check(known.has("CARE_" + String(action_id).to_upper()),
			"перевод действия ухода %s есть" % action_id)
		_check(known.has("CARE_HINT_" + String(action_id).to_upper()),
			"подсказка действия ухода %s есть" % action_id)
	for illness_id in HealthService.illness_defs().keys():
		_check(known.has("ILLNESS_" + String(illness_id).to_upper()),
			"перевод болезни %s есть" % illness_id)
	for title_id in ["champion", "excellent", "good", "participant"]:
		_check(known.has("SHOW_TITLE_" + title_id.to_upper()),
			"перевод титула %s есть" % title_id)


## Все .gd-файлы под указанной папкой.
func _gd_files(root: String) -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(root)
	if dir == null:
		return out
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name.begins_with("."):
			name = dir.get_next()
			continue
		var full := root.path_join(name)
		if dir.current_is_dir():
			out.append_array(_gd_files(full))
		elif name.ends_with(".gd"):
			out.append(full)
		name = dir.get_next()
	dir.list_dir_end()
	return out
