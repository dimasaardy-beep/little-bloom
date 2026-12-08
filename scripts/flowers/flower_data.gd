class_name FlowerData
extends Resource

## Unique string identifier for the flower (e.g. "daisy", "tulip", "dandelion", "bluebell", "lavender")
@export var id: String = ""

## Display name of the flower (e.g. "Daisy", "Tulip")
@export var flower_name: String = ""

## Selling price in coins when sold at the flower shop
@export var sell_price: int = 0

## Descriptive text for tooltips, shop details, or flower guide
@export_multiline var description: String = ""

## Optional texture/icon if pixel art sprites are attached
@export var icon: Texture2D

## Path to directory where flower resources are stored
const RESOURCE_DIR := "res://resources/flowers/"

## Static cache for loaded flower data
static var _cache: Dictionary = {}

## Property alias so scripts can access either .flower_name or .name
var name: String:
	get:
		return flower_name
	set(value):
		flower_name = value


func _to_string() -> String:
	return "FlowerData(id='%s', name='%s', price=%d)" % [id, flower_name, sell_price]


## Loads a FlowerData resource by ID or name (case-insensitive, e.g. "daisy" or "Daisy").
static func get_data(flower_id_or_name: String) -> FlowerData:
	var clean_key := flower_id_or_name.to_lower().strip_edges()
	if _cache.has(clean_key):
		return _cache[clean_key]

	var resource_path := RESOURCE_DIR + clean_key + ".tres"
	if ResourceLoader.exists(resource_path):
		var loaded_res := load(resource_path) as FlowerData
		if loaded_res:
			_cache[clean_key] = loaded_res
			# Also cache under flower_name if available
			if not loaded_res.flower_name.is_empty():
				_cache[loaded_res.flower_name.to_lower()] = loaded_res
			return loaded_res

	return null


## Returns all available FlowerData resources.
static func get_all_flower_data() -> Array[FlowerData]:
	var result: Array[FlowerData] = []
	var standard_ids := ["daisy", "tulip", "dandelion", "bluebell", "lavender"]
	for fid in standard_ids:
		var data := get_data(fid)
		if data and not result.has(data):
			result.append(data)
	return result
