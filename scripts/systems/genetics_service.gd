class_name GeneticsService
extends RefCounted
## Генетика: экспрессия окраса, наследование по Менделю, мутации, COI.
## Все броски — только через переданный RandomNumberGenerator (RNGService).

## Доминирование: первый аллель в списке — самый доминантный.
const DOMINANCE := {
	"A": ["As", "At", "a"],
	"B": ["B", "b"],
	"E": ["E", "e"],
	"S": ["S", "s"],
	"L": ["L", "l"],
	"D": ["D", "d"],
	"SOD1": ["N", "DM"],
	"MDR1": ["N", "m"],
}

const ALLELE_WEIGHTS := {
	"A": {"As": 0.45, "At": 0.4, "a": 0.15},
	"B": {"B": 0.9, "b": 0.1},
	"E": {"E": 0.8, "e": 0.2},
	"S": {"S": 0.7, "s": 0.3},
	"L": {"L": 0.75, "l": 0.25},
	"D": {"D": 0.95, "d": 0.05},
	"SOD1": {"N": 0.95, "DM": 0.05},
	"MDR1": {"N": 0.9, "m": 0.1},
}

## Полигенный балл дисплазии: два аллеля по 0..1, экспрессия — сумма с порогом.
const HD_LOCUS := "HD"
const MUTATION_CHANCE := 0.005
const COAT_BASE := {"As": "sable", "At": "black_tan", "a": "black"}


static func express(genome: Dictionary, locus: String) -> String:
	var pair: Array = genome.get(locus, [])
	var order: Array = DOMINANCE.get(locus, [])
	if pair.size() != 2 or order.is_empty():
		return ""
	var i0 := order.find(String(pair[0]))
	var i1 := order.find(String(pair[1]))
	if i0 < 0 or i1 < 0:
		return ""
	return order[mini(i0, i1)]


## Фенотип окраса в виде id, например "black_tan_long".
## Рецессивный «e/e» — эпистаз: перекрывает чёрный пигмент, собака кремовая,
## но длина шерсти и белые пятна при этом сохраняются.
static func coat_id(genome: Dictionary) -> StringName:
	var base: String = "cream" if express(genome, "E") == "e" else COAT_BASE.get(express(genome, "A"), "sable")
	if express(genome, "L") == "l":
		base += "_long"
	if express(genome, "S") == "s":
		base += "_white"
	return StringName(base)


## Полигенный индекс дисплазии: сумма аллелей 0..2.
static func hd_score(genome: Dictionary) -> float:
	var pair: Array = genome.get(HD_LOCUS, [0.3, 0.3])
	if pair.size() != 2:
		return 0.6
	return float(pair[0]) + float(pair[1])


static func hd_grade(genome: Dictionary) -> StringName:
	var s := hd_score(genome)
	if s <= 0.55:
		return &"hd_a"
	if s <= 0.95:
		return &"hd_b"
	if s <= 1.35:
		return &"hd_c"
	return &"hd_d"


## Случайный геном. base_genome позволяет породе задать обязательные аллели.
## Особый случай — локус «A»: порода задаёт допустимый НАБОР окрасов
## (coat_palettes), а не одну жёсткую пару. Иначе все собаки питомника
## рождаются одного окраса и различаются только по имени.
static func make_genome(rng: RandomNumberGenerator, base_genome: Dictionary = {}, coat_pool: Array = []) -> Dictionary:
	var g := {}
	for locus in ALLELE_WEIGHTS.keys():
		g[locus] = [_weighted_allele(rng, locus), _weighted_allele(rng, locus)]
	for locus in base_genome.keys():
		var forced: Array = base_genome[locus]
		if forced.size() == 2:
			g[locus] = [String(forced[0]), String(forced[1])]
	if not coat_pool.is_empty():
		_apply_coat_palette(rng, g, coat_pool)
	g[HD_LOCUS] = [rng.randf_range(0.0, 1.0), rng.randf_range(0.0, 1.0)]
	return g


## Подгоняет аллели под один из разрешённых породой окрасов.
## black_tan и black должны быть гомозиготны по аллелю локуса «A», иначе
## доминантный «As» перекроет их. Кремовый задаётся эпистазом «e/e».
static func _apply_coat_palette(rng: RandomNumberGenerator, genome: Dictionary, coat_pool: Array) -> void:
	var coat := String(coat_pool[rng.randi_range(0, coat_pool.size() - 1)])
	match coat:
		"black":
			genome["A"] = ["a", "a"]
			genome["E"] = ["E", "e"]
		"black_tan":
			genome["A"] = ["At", "a"] if rng.randf() < 0.6 else ["At", "At"]
			genome["E"] = ["E", "e"]
		"cream":
			genome["A"] = ["As", "As"]
			genome["E"] = ["e", "e"]
		_:
			genome["A"] = ["As", "a"] if rng.randf() < 0.7 else ["As", "As"]
			genome["E"] = ["E", "e"]


## Наследование: по одному случайному аллелю от каждого родителя на локус + мутации.
static func inherit(mother: Dictionary, father: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var child := {}
	for locus in DOMINANCE.keys():
		var from_mother := _pick_allele(rng, mother, locus)
		var from_father := _pick_allele(rng, father, locus)
		child[locus] = [from_mother, from_father]
	# Полигенный балл дисплазии наследуется как два независимых аллеля.
	var md: Array = mother.get(HD_LOCUS, [0.3, 0.3])
	var fd: Array = father.get(HD_LOCUS, [0.3, 0.3])
	child[HD_LOCUS] = [float(_pick_one(rng, md)), float(_pick_one(rng, fd))]
	_mutate(child, rng)
	return child


static func _pick_allele(rng: RandomNumberGenerator, genome: Dictionary, locus: String) -> String:
	var pair: Array = genome.get(locus, [])
	if pair.is_empty():
		return _weighted_allele(rng, locus)
	return String(_pick_one(rng, pair))


static func _pick_one(rng: RandomNumberGenerator, pair: Array) -> Variant:
	if pair.size() == 1:
		return pair[0]
	return pair[rng.randi_range(0, 1)]


static func _weighted_allele(rng: RandomNumberGenerator, locus: String) -> String:
	var weights: Dictionary = ALLELE_WEIGHTS.get(locus, {})
	var total := 0.0
	for w in weights.values():
		total += float(w)
	var roll := rng.randf() * total
	for allele in weights.keys():
		roll -= float(weights[allele])
		if roll <= 0.0:
			return String(allele)
	return String(weights.keys().back())


static func _mutate(genome: Dictionary, rng: RandomNumberGenerator) -> void:
	for locus in genome.keys():
		if rng.randf() >= MUTATION_CHANCE:
			continue
		var pool: Array = DOMINANCE.get(locus, [])
		if pool.is_empty():
			continue
		var pair: Array = genome[locus]
		var idx := rng.randi_range(0, 1)
		var replacement := String(pool[rng.randi_range(0, pool.size() - 1)])
		pair[idx] = replacement


## Коэффициент инбридинга по родословной (табличный метод, глубина 6).
## Возвращает 0.0..1.0. Сигнатура из ТЗ: coi(dog, by_id, depth).
static func coi(dog: DogData, by_id: Dictionary, depth: int = 6) -> float:
	if dog == null:
		return 0.0
	var ids := _ancestor_ids(dog, by_id, depth)
	ids.append(dog.id)
	# От старых к молодым: родители всегда обработаны раньше потомка.
	ids.sort_custom(func(a, b): return _birth_key(by_id, a) < _birth_key(by_id, b))
	var kin := {}
	var f := {}
	var processed: Array[StringName] = []
	for x in ids:
		var dx: DogData = by_id.get(x)
		if dx == null:
			continue
		# F особи = кинсшип её родителей (оба уже обработаны: они старше).
		var fx := 0.0
		if dx.mother_id != &"" and dx.father_id != &"" and by_id.has(dx.mother_id) and by_id.has(dx.father_id):
			fx = _kinship(kin, dx.mother_id, dx.father_id)
		f[x] = fx
		_kin_set(kin, x, x, 0.5 * (1.0 + fx))
		# Кинсшип только с уже обработанными (более старыми) собаками.
		for y in processed:
			var value := 0.5 * (_kinship_raw(kin, f, dx.mother_id, y) + _kinship_raw(kin, f, dx.father_id, y))
			_kin_set(kin, x, y, value)
		processed.append(x)
	return clampf(f.get(dog.id, 0.0), 0.0, 1.0)


static func _birth_key(by_id: Dictionary, id: StringName) -> int:
	var d: DogData = by_id.get(id)
	return d.born_day if d != null else 0


static func _kin_key(a: StringName, b: StringName) -> String:
	var sa := String(a)
	var sb := String(b)
	return sa + "\u0001" + sb if sa < sb else sb + "\u0001" + sa


static func _kin_set(kin: Dictionary, a: StringName, b: StringName, value: float) -> void:
	kin[_kin_key(a, b)] = value


static func _kinship(kin: Dictionary, a: StringName, b: StringName) -> float:
	return float(kin.get(_kin_key(a, b), 0.0))


## Кинсшип с учётом того, что y может ещё не быть в таблице (нет в родословной).
static func _kinship_raw(kin: Dictionary, f: Dictionary, a: StringName, b: StringName) -> float:
	if a == b:
		return 0.5 * (1.0 + float(f.get(a, 0.0)))
	return _kinship(kin, a, b)


static func _ancestor_ids(dog: DogData, by_id: Dictionary, depth: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var seen := {}
	var frontier: Array[StringName] = [dog.id]
	for _gen in range(depth):
		var next: Array[StringName] = []
		for id in frontier:
			var d: DogData = by_id.get(id)
			if d == null:
				continue
			for parent in [d.mother_id, d.father_id]:
				if parent == &"" or not by_id.has(parent) or seen.has(parent) or parent == dog.id:
					continue
				seen[parent] = true
				out.append(parent)
				next.append(parent)
		frontier = next
	return out


## Проверка допустимости пары по COI (пороговые правила §6.5).
static func pair_risk(child_coi: float) -> StringName:
	if child_coi > 0.40:
		return &"blocked"
	if child_coi >= 0.25:
		return &"severe"
	if child_coi >= 0.10:
		return &"warn"
	return &"ok"
