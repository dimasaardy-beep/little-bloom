extends CanvasLayer

## A small, cozy inventory panel. It only reads from the Inventory autoload;
## it does not store any flower counts of its own.

@onready var panel: Panel = $Panel
@onready var _counts: Dictionary = {
	"Daisy": $Panel/DaisyCount,
	"Tulip": $Panel/TulipCount,
	"Dandelion": $Panel/DandelionCount,
	"Bluebell": $Panel/BluebellCount,
	"Lavender": $Panel/LavenderCount,
}

var _pop_tween: Tween


func _ready() -> void:
	hide()
	var inv := _get_inventory()
	if inv:
		inv.inventory_changed.connect(_on_inventory_changed)
		_update_counts(inv.get_all())


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		toggle()
		get_viewport().set_input_as_handled()


## Shows the panel when hidden and hides it when shown. Does not pause the game.
func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open() -> void:
	show()
	_play_sfx("open_inventory")
	_animate_open()
	var inv := _get_inventory()
	if inv:
		_update_counts(inv.get_all())


func close() -> void:
	if visible:
		_play_sfx("close_inventory")
	hide()


func is_open() -> bool:
	return visible


func _animate_open() -> void:
	if not panel:
		return
	if _pop_tween and _pop_tween.is_valid():
		_pop_tween.kill()

	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.94, 0.94)
	panel.modulate.a = 0.5

	_pop_tween = create_tween().set_parallel(true)
	_pop_tween.tween_property(panel, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_property(panel, "modulate:a", 1.0, 0.12)


func _on_inventory_changed(flowers: Dictionary) -> void:
	_update_counts(flowers)


func _update_counts(flowers: Dictionary) -> void:
	for flower_name in _counts:
		if _counts[flower_name]:
			_counts[flower_name].text = str(flowers.get(flower_name, 0))


func _get_inventory() -> Node:
	if is_inside_tree() and get_tree().root.has_node("Inventory"):
		return get_tree().root.get_node("Inventory")
	return null


func _play_sfx(sfx_key: String) -> void:
	if is_inside_tree() and get_tree().root.has_node("AudioManager"):
		get_tree().root.get_node("AudioManager").play_sfx(sfx_key)
