class_name AreaData
extends Resource

## Unique identifier for the area (e.g. "sunny_meadow", "whispering_woods")
@export var id: String = ""

## Display name of the area (e.g. "Sunny Meadow", "Whispering Woods")
@export var area_name: String = ""

## Cost in coins to unlock this area. 0 means free / unlocked by default.
@export var unlock_cost: int = 0

## True if area is available from the start without purchasing.
@export var is_initially_unlocked: bool = false

## Description of the area, flowers found within, and ambiance.
@export_multiline var description: String = ""

## Target scene path when traveling/exploring this area.
@export_file("*.tscn") var scene_path: String = ""

const RESOURCE_DIR := "res://resources/areas/"
static var _cache: Dictionary = {}


func _to_string() -> String:
	return "AreaData(id='%s', name='%s', cost=%d)" % [id, area_name, unlock_cost]


## Returns AreaData for the given area_id (e.g. "sunny_meadow", "whispering_woods").
static func get_data(area_id: String) -> AreaData:
	var clean_key := area_id.to_lower().strip_edges()
	if _cache.has(clean_key):
		return _cache[clean_key]

	var resource_path := RESOURCE_DIR + clean_key + ".tres"
	if ResourceLoader.exists(resource_path):
		var loaded_res := load(resource_path) as AreaData
		if loaded_res:
			_cache[clean_key] = loaded_res
			return loaded_res

	return null


## Returns all available AreaData resources.
static func get_all_area_data() -> Array[AreaData]:
	var result: Array[AreaData] = []
	var standard_ids := ["sunny_meadow", "whispering_woods"]
	for aid in standard_ids:
		var data := get_data(aid)
		if data and not result.has(data):
			result.append(data)
	return result
