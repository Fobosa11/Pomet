class_name PedigreeService
extends RefCounted
## Родословная: построение дерева предков, отчёт по COI и рискам.

## Возвращает массив поколений: [0] — сама собака, [1] — родители, ... [N-1].
## Внутри поколения узлы идут парами: мать, отец, затем их родители и т.д.
## Отсутствующий предок — null.
static func build_tree(dog: DogData, by_id: Dictionary, generations: int = 4) -> Array:
	var gens: Array = []
	gens.append([dog])
	for _g in range(1, maxi(1, generations)):
		var prev: Array = gens[gens.size() - 1]
		var next: Array = []
		for node in prev:
			if node == null:
				next.append(null)
				next.append(null)
				continue
			var current: DogData = node
			next.append(_find(by_id, current.mother_id))
			next.append(_find(by_id, current.father_id))
		gens.append(next)
	return gens


static func _find(by_id: Dictionary, id: StringName) -> DogData:
	if id == &"" or not by_id.has(id):
		return null
	return by_id[id]


## Все известные предки вглубь на generations поколений.
static func known_ancestors(dog: DogData, by_id: Dictionary, generations: int = 4) -> Array[DogData]:
	var out: Array[DogData] = []
	var seen := {}
	for gen in build_tree(dog, by_id, generations):
		for node in gen:
			if node != null and node.id != dog.id and not seen.has(node.id):
				seen[node.id] = true
				out.append(node)
	return out


## Отчёт по инбридингу: значение, уровень риска и текст-пояснение.
static func coi_report(dog: DogData, by_id: Dictionary) -> Dictionary:
	var value := GeneticsService.coi(dog, by_id)
	var level := GeneticsService.pair_risk(value)
	var percent := int(round(value * 100.0))
	return {
		"value": value,
		"level": level,
		"percent": percent,
		"color": _coi_color(level),
	}


static func _coi_color(level: StringName) -> Color:
	match level:
		&"blocked": return PometTheme.RED
		&"severe": return Color("#b5622f")
		&"warn": return PometTheme.GOLD
		_: return PometTheme.GREEN


## Полнота родословной: сколько предков известно из возможных.
static func completeness(dog: DogData, by_id: Dictionary, generations: int = 4) -> Dictionary:
	var tree := build_tree(dog, by_id, generations)
	var total := 0
	var known := 0
	for g in range(1, tree.size()):
		for node in tree[g]:
			total += 1
			if node != null:
				known += 1
	return {"known": known, "total": total}


## Риски здоровья, которые видны по геному.
static func health_flags(genome: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var grade := GeneticsService.hd_grade(genome)
	out.append({
		"id": &"hd",
		"level": "ok" if (grade == &"hd_a" or grade == &"hd_b") else "risk",
		"value": String(grade).to_upper().replace("HD_", ""),
	})
	var sod1 := GeneticsService.express(genome, "SOD1")
	var dm_risk := (genome.get("SOD1", []) as Array).count("DM") == 2
	out.append({"id": &"dm", "level": "risk" if dm_risk else "ok", "value": "DM"})
	# MDR1 полудоминантен: чувствительность появляется уже у носителя.
	var mdr_pair: Array = genome.get("MDR1", [])
	var mdr_carrier := mdr_pair.has("m")
	out.append({"id": &"mdr1", "level": "risk" if mdr_carrier else "ok", "value": "MDR1"})
	return out
