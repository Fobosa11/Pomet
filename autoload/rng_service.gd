extends Node
## RNGService — единственный источник случайности в игре.
## Состояние сохраняется в сейв: одинаковый сид даёт одинаковый помёт.

var seed_value: int = 4815162342
## Публичный доступ к генератору: статические сервисы (генетика) принимают его явно.
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = seed_value


func set_seed(value: int) -> void:
	seed_value = value
	rng.seed = value


func get_state() -> int:
	return rng.state


func set_state(state: int) -> void:
	rng.state = state


func randf() -> float:
	return rng.randf()


func randf_range(from: float, to: float) -> float:
	return rng.randf_range(from, to)


func randi_range(from: int, to: int) -> int:
	return rng.randi_range(from, to)


func pick(array: Array) -> Variant:
	if array.is_empty():
		return null
	return array[rng.randi_range(0, array.size() - 1)]


func chance(probability: float) -> bool:
	return rng.randf() < probability


## Взвешенный выбор ключа словаря {ключ: вес}.
func weighted_pick(weights: Dictionary) -> Variant:
	var total := 0.0
	for w in weights.values():
		total += maxf(0.0, float(w))
	if total <= 0.0:
		return null
	var roll := rng.randf() * total
	for key in weights.keys():
		roll -= maxf(0.0, float(weights[key]))
		if roll <= 0.0:
			return key
	return weights.keys().back()


## Детерминированное перемешивание (Фишер—Йетс), не трогает Array.shuffle().
func shuffle(array: Array) -> Array:
	for i in range(array.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = array[i]
		array[i] = array[j]
		array[j] = tmp
	return array


func gaussian(mean: float, deviation: float) -> float:
	return rng.randfn(mean, deviation)
