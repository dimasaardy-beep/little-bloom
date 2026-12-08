extends CanvasLayer

## Victory / Ending screen for Little Bloom.
## Displays congratulations, collection stats, and buttons to continue exploring
## or restart with "Play Again".

signal ending_closed

@onready var panel: Panel = $Panel
@onready var stats_label: Label = $Panel/StatsLabel
@onready var continue_button: Button = $Panel/Buttons/ContinueButton
@onready var play_again_button: Button = $Panel/Buttons/PlayAgainButton

var _pop_tween: Tween


func _ready() -> void:
	hide()
	if continue_button:
		continue_button.pressed.connect(_on_continue_pressed)
		continue_button.mouse_entered.connect(func(): _play_sfx("button_hover"))
	if play_again_button:
		play_again_button.pressed.connect(_on_play_again_pressed)
		play_again_button.mouse_entered.connect(func(): _play_sfx("button_hover"))


func open(stats: Dictionary = {}) -> void:
	show()
	_play_sfx("unlock_area")
	_update_stats(stats)
	_animate_open()


func _animate_open() -> void:
	if not panel:
		return
	if _pop_tween and _pop_tween.is_valid():
		_pop_tween.kill()

	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.9, 0.9)
	panel.modulate.a = 0.4

	_pop_tween = create_tween().set_parallel(true)
	_pop_tween.tween_property(panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_property(panel, "modulate:a", 1.0, 0.2)


func _update_stats(stats: Dictionary) -> void:
	if not stats_label:
		return

	var om = _get_objective_manager()
	if stats.is_empty() and om:
		stats = om.get_stats()

	var bb: int = stats.get("bluebells", 0)
	var lv: int = stats.get("lavender", 0)
	var total_flowers: int = stats.get("total_flowers", 0)
	var total_coins: int = stats.get("total_coins", 0)

	stats_label.text = "Bluebells Gathered: %d\nLavender Gathered: %d\nTotal Flowers Picked: %d\nTotal Coins Earned: %d Coins\nWhispering Woods: Explored & Unlocked ✨" % [
		bb, lv, total_flowers, total_coins
	]


func _on_continue_pressed() -> void:
	_play_sfx("button_click")
	hide()
	ending_closed.emit()

	# Return player to Sunny Meadow in peaceful free exploration mode
	if is_inside_tree() and get_tree().root.has_node("SceneManager"):
		get_tree().root.get_node("SceneManager").change_scene("res://scenes/main/Main.tscn", Vector2(400, 270))
	else:
		get_tree().change_scene_to_file("res://scenes/main/Main.tscn")


func _on_play_again_pressed() -> void:
	_play_sfx("button_click")
	hide()
	ending_closed.emit()

	# Full state reset
	if is_inside_tree():
		if get_tree().root.has_node("ObjectiveManager"):
			get_tree().root.get_node("ObjectiveManager").reset()
		if get_tree().root.has_node("Inventory"):
			get_tree().root.get_node("Inventory").reset()
		if get_tree().root.has_node("CoinManager"):
			get_tree().root.get_node("CoinManager").reset(0)
		if get_tree().root.has_node("AreaManager"):
			get_tree().root.get_node("AreaManager").reset()

		if get_tree().root.has_node("SceneManager"):
			get_tree().root.get_node("SceneManager").change_scene("res://scenes/main/Main.tscn", Vector2(180, 250))
		else:
			get_tree().change_scene_to_file("res://scenes/main/Main.tscn")


func _get_objective_manager() -> Node:
	if is_inside_tree() and get_tree().root.has_node("ObjectiveManager"):
		return get_tree().root.get_node("ObjectiveManager")
	return null


func _play_sfx(sfx_key: String) -> void:
	if is_inside_tree() and get_tree().root.has_node("AudioManager"):
		get_tree().root.get_node("AudioManager").play_sfx(sfx_key)
