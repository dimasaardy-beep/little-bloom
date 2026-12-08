extends Node

## Emitted after a flower is added. The quantity is the new total for that type.
signal flower_collected(flower_name: String, quantity: int)
## Emitted after a flower is removed/sold.
signal flower_removed(flower_name: String, amount: int, new_quantity: int)
## Emitted whenever any quantity changes, including when the inventory is reset.
signal inventory_changed(flowers: Dictionary)

const FLOWER_NAMES := ["Daisy", "Tulip", "Dandelion", "Bluebell", "Lavender"]

var _flowers: Dictionary = {}


func _ready() -> void:
	reset()


## Clears all flower quantities. Useful when starting a new game or testing.
func reset() -> void:
	_flowers.clear()
	for flower_name in FLOWER_NAMES:
		_flowers[flower_name] = 0
	inventory_changed.emit(get_all())


func add_flower(flower_name: String, amount: int = 1) -> void:
	if amount <= 0:
		return

	# Support dynamically adding flowers not initially in FLOWER_NAMES
	if not _flowers.has(flower_name):
		_flowers[flower_name] = 0

	_flowers[flower_name] += amount
	flower_collected.emit(flower_name, _flowers[flower_name])
	inventory_changed.emit(get_all())


## Checks if the inventory contains at least [param amount] of [param flower_name].
func has_flower(flower_name: String, amount: int = 1) -> bool:
	if amount <= 0:
		return true
	return get_count(flower_name) >= amount


## Removes [param amount] flowers of [param flower_name].
## Returns true if successful, false if insufficient quantity.
func remove_flower(flower_name: String, amount: int = 1) -> bool:
	if amount <= 0:
		return false

	var current := get_count(flower_name)
	if current < amount:
		return false

	_flowers[flower_name] = current - amount
	flower_removed.emit(flower_name, amount, _flowers[flower_name])
	inventory_changed.emit(get_all())
	return true


## Removes all flowers from inventory and returns a dictionary of the removed quantities.
func remove_all_flowers() -> Dictionary:
	var removed := get_all()
	for flower_name in _flowers:
		_flowers[flower_name] = 0
	inventory_changed.emit(get_all())
	return removed


func get_count(flower_name: String) -> int:
	return _flowers.get(flower_name, 0)


func get_all() -> Dictionary:
	return _flowers.duplicate()


func get_total() -> int:
	var total := 0
	for quantity in _flowers.values():
		total += quantity
	return total
