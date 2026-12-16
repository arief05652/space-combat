extends Node
## Persistent economy/selection save (coins, owned ships, selected ship, high score).

const FILE := "user://space_combat_save.json"

signal coins_changed(coins: int)
signal selected_changed(selected: String)

var coins := 0
var owned: Array[String] = ["foozle"]
var selected := "foozle"
var hi := 0

var _dirty := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_save()


func load_save() -> void:
	if not FileAccess.file_exists(FILE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if typeof(data) != TYPE_DICTIONARY:
		return
	coins = int(data.get("coins", 0))
	owned.clear()
	for s in PackedStringArray(data.get("owned", ["foozle"])):
		owned.append(s)
	if owned.is_empty():
		owned.append("foozle")
	selected = str(data.get("selected", "foozle"))
	hi = int(data.get("hi", 0))


func save() -> void:
	if not _dirty:
		return
	_dirty = false
	var data := {
		"coins": coins,
		"owned": owned,
		"selected": selected,
		"hi": hi,
	}
	FileAccess.open(FILE, FileAccess.WRITE).store_string(JSON.stringify(data))


func add_coins(n: int) -> void:
	coins += n
	_dirty = true
	save()
	coins_changed.emit(coins)


func is_owned(id: String) -> bool:
	return owned.has(id)


func buy(id: String) -> bool:
	var price := ShipCatalog.price(id)
	if is_owned(id) or coins < price:
		return false
	coins -= price
	owned.append(id)
	_dirty = true
	select(id)
	save()
	return true


func select(id: String) -> void:
	if not is_owned(id):
		return
	selected = id
	_dirty = true
	save()
	selected_changed.emit(id)