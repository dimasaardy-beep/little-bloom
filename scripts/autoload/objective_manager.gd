extends Node

## Centralized Objective & Game Completion Manager for Little Bloom.
## Tracks lifetime flower gathering progress, area unlock condition,
## and coordinates the "Complete Your First Flower Collection" victory state.

signal progress_updated(bluebells: int, lavender: int, is_ready: bool)
signal collection_completed(stats: Dictionary)

const TARGET_BLUEBELLS: int = 3
const TARGET_LAVENDER: int = 3

var bluebells_collected: int = 0
var lavender_collected: int = 0
var total_flowers_collected: int = 0
var total_coins_earned: int = 0
var is_collection_completed: bool = false
var _last_inv_counts: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_connect_listeners()


func reset() -> void:
	bluebells_collected = 0
	lavender_collected = 0
	total_flowers_collected = 0
	total_coins_earned = 0
	is_collection_completed = false
	_last_inv_counts.clear()
	progress_updated.emit(0, 0, false)


func _connect_listeners() -> void:
	if is_inside_tree():
		if get_tree().root.has_node("Inventory"):
			var inv = get_tree().root.get_node("Inventory")
			if not inv.flower_collected.is_connected(_on_flower_collected):
				inv.flower_collected.connect(_on_flower_collected)
			if not inv.flower_removed.is_connected(_on_flower_removed):
				inv.flower_removed.connect(_on_flower_removed)

		if get_tree().root.has_node("CoinManager"):
			var cm = get_tree().root.get_node("CoinManager")
			if not cm.coins_added.is_connected(_on_coins_added):
				cm.coins_added.connect(_on_coins_added)

		if get_tree().root.has_node("AreaManager"):
			var am = get_tree().root.get_node("AreaManager")
			if not am.area_unlocked.is_connected(_on_area_unlocked):
				am.area_unlocked.connect(_on_area_unlocked)


func _on_flower_collected(flower_name: String, new_quantity: int) -> void:
	var prev: int = _last_inv_counts.get(flower_name, 0)
	var diff: int = new_quantity - prev
	_last_inv_counts[flower_name] = new_quantity
	if diff > 0:
		record_flower_collected(flower_name, diff)
	else:
		record_flower_collected(flower_name, 1)


func _on_flower_removed(flower_name: String, _amount: int, new_quantity: int) -> void:
	_last_inv_counts[flower_name] = new_quantity


func _on_coins_added(amount: int, _new_balance: int) -> void:
	record_coins_earned(amount)


func _on_area_unlocked(_area_id: String, _data: AreaData) -> void:
	progress_updated.emit(bluebells_collected, lavender_collected, is_ready_to_complete())


## Records flower collection to lifetime historical tracking.
## Progress only increments and NEVER decreases when flowers are sold.
func record_flower_collected(flower_name: String, amount: int = 1) -> void:
	if amount <= 0:
		return

	total_flowers_collected += amount
	var clean := flower_name.to_lower().strip_edges()
	if clean == "bluebell":
		bluebells_collected += amount
	elif clean == "lavender":
		lavender_collected += amount

	progress_updated.emit(bluebells_collected, lavender_collected, is_ready_to_complete())


## Records coin earnings to lifetime historical tracking.
func record_coins_earned(amount: int) -> void:
	if amount > 0:
		total_coins_earned += amount


## Checks if all requirements for the objective are satisfied.
## Requires:
## 1. Whispering Woods is unlocked
## 2. At least 3 Bluebell collected
## 3. At least 3 Lavender collected
## 4. Victory has not already been completed
func is_ready_to_complete() -> bool:
	if is_collection_completed:
		return false

	var woods_unlocked := false
	if is_inside_tree() and get_tree().root.has_node("AreaManager"):
		woods_unlocked = get_tree().root.get_node("AreaManager").is_unlocked("whispering_woods")

	return woods_unlocked and bluebells_collected >= TARGET_BLUEBELLS and lavender_collected >= TARGET_LAVENDER


## Triggers final collection completion at the cashier counter.
## Returns true on success, false if requirements are not met or already completed.
func complete_collection() -> bool:
	if not is_ready_to_complete():
		return false

	is_collection_completed = true
	var stats := get_stats()
	collection_completed.emit(stats)

	if is_inside_tree() and get_tree().root.has_node("AudioManager"):
		get_tree().root.get_node("AudioManager").play_sfx("unlock_area")

	return true


func get_stats() -> Dictionary:
	return {
		"bluebells": bluebells_collected,
		"lavender": lavender_collected,
		"target_bluebells": TARGET_BLUEBELLS,
		"target_lavender": TARGET_LAVENDER,
		"total_flowers": total_flowers_collected,
		"total_coins": total_coins_earned,
		"is_completed": is_collection_completed,
	}
