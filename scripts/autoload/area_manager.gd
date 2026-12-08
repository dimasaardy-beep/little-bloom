extends Node

## Centralized Area Unlock Manager for Little Bloom.
## Tracks unlocked areas across scenes and handles coin-based area purchasing.

signal area_unlocked(area_id: String, area_data: AreaData)
signal area_unlock_failed(area_id: String, reason: String)

var _unlocked_areas: Dictionary = {}


func _ready() -> void:
	reset()


## Initializes or resets unlocked areas to default state.
func reset() -> void:
	_unlocked_areas.clear()
	# Sunny Meadow is always initially unlocked
	_unlocked_areas["sunny_meadow"] = true


## Checks if the specified area is unlocked.
func is_unlocked(area_id: String) -> bool:
	var clean_id := area_id.to_lower().strip_edges()
	if clean_id == "sunny_meadow":
		return true
	return _unlocked_areas.get(clean_id, false)


## Attempts to unlock an area using coins.
## Returns true if successfully unlocked, false if insufficient coins or already unlocked.
func unlock_area(area_id: String) -> bool:
	var clean_id := area_id.to_lower().strip_edges()

	# Prevent duplicate unlock / double charge
	if is_unlocked(clean_id):
		return false

	var data: AreaData = AreaData.get_data(clean_id)
	if not data:
		area_unlock_failed.emit(clean_id, "Area data not found.")
		return false

	# If area has a coin cost, verify and deduct coins
	if data.unlock_cost > 0:
		var cm := _get_coin_manager()
		if not cm:
			area_unlock_failed.emit(clean_id, "Coin Manager not found.")
			return false

		if not cm.can_afford(data.unlock_cost):
			area_unlock_failed.emit(clean_id, "Not enough coins! You need %d coins." % data.unlock_cost)
			return false

		var success: bool = cm.remove_coins(data.unlock_cost)
		if not success:
			area_unlock_failed.emit(clean_id, "Failed to deduct coins.")
			return false

	_unlocked_areas[clean_id] = true
	area_unlocked.emit(clean_id, data)
	return true


func get_unlocked_areas() -> Array[String]:
	var list: Array[String] = []
	for k in _unlocked_areas.keys():
		if _unlocked_areas[k]:
			list.append(k)
	return list


func _get_coin_manager() -> Node:
	if is_inside_tree() and get_tree().root.has_node("CoinManager"):
		return get_tree().root.get_node("CoinManager")
	return null
