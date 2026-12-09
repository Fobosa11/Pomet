extends Node
## Database — загрузка .tres из res://data/** и JSON-баланса.
## Все игровые числа живут в данных, не в коде.

const DIRS := {
	"breeds": "res://data/breeds",
	"traits": "res://data/traits",
	"commands": "res://data/commands",
	"items": "res://data/items",
	"events": "res://data/events",
	"families": "res://data/families",
}

const BALANCE_PATH := "res://data/balance/economy.json"

var breeds: Dictionary = {}
var traits: Dictionary = {}
var commands: Dictionary = {}
var items: Dictionary = {}
var events: Dictionary = {}
var families: Dictionary = {}
var balance: Dictionary = {}
var errors: Array[String] = []


func _ready() -> void:
	reload()


func reload() -> void:
	breeds.clear()
	traits.clear()
	commands.clear()
	items.clear()
	events.clear()
	families.clear()
	errors.clear()
	_load_dir(DIRS["breeds"], breeds)
	_load_dir(DIRS["traits"], traits)
	_load_dir(DIRS["commands"], commands)
	_load_dir(DIRS["items"], items)
	_load_dir(DIRS["events"], events)
	_load_dir(DIRS["families"], families)
	_load_balance()
	_validate()
	for e in errors:
		push_warning("[Database] " + e)
	print("[Database] breeds=%d traits=%d commands=%d items=%d events=%d families=%d"
		% [breeds.size(), traits.size(), commands.size(), items.size(), events.size(), families.size()])


func _load_dir(path: String, target: Dictionary) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		errors.append("missing dir: " + path)
		return
	for file_name in dir.get_files():
		var clean := file_name.trim_suffix(".remap")
		if not clean.ends_with(".tres"):
			continue
		var full := path.path_join(clean)
		var res: Resource = load(full)
		if res == null:
			errors.append("cannot load " + full)
			continue
		if not ("id" in res):
			errors.append("no id in " + full)
			continue
		if target.has(res.id):
			errors.append("duplicate id %s in %s" % [res.id, full])
		target[res.id] = res


func _load_balance() -> void:
	if not FileAccess.file_exists(BALANCE_PATH):
		errors.append("missing balance: " + BALANCE_PATH)
		return
	var f := FileAccess.open(BALANCE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		balance = parsed
	else:
		errors.append("balance is not a dictionary")


func _validate() -> void:
	for id in breeds.keys():
		var breed: DogBreed = breeds[id]
		if breed.display_name.is_empty():
			errors.append("breed %s has no display_name" % id)
	for id in events.keys():
		var ev: EventDef = events[id]
		if ev.weight <= 0.0:
			errors.append("event %s has non-positive weight" % id)


func breed(id: StringName) -> DogBreed:
	return breeds.get(id)


func command(id: StringName) -> CommandDef:
	return commands.get(id)


func trait_def(id: StringName) -> TraitDef:
	return traits.get(id)


func balance_value(path: String, fallback: Variant = null) -> Variant:
	var node: Variant = balance
	for part in path.split("."):
		if not (node is Dictionary) or not node.has(part):
			return fallback
		node = node[part]
	return node
