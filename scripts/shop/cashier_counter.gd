extends Area2D

## Interaction trigger at the flower shop cashier counter.
## Opens the selling UI or triggers the Game Completed ending when requirements are met.

@export var shop_ui: CanvasLayer
@export var game_completed_ui: CanvasLayer

@onready var prompt: Label = $Prompt

var _player_in_range := false
var _base_prompt_pos_y := -80.0


func _ready() -> void:
	if prompt:
		_base_prompt_pos_y = prompt.position.y
		prompt.hide()

	# Auto-detect GameCompletedUI if not set
	if not game_completed_ui and is_inside_tree():
		if get_node_or_null("../../GameCompletedUI"):
			game_completed_ui = get_node("../../GameCompletedUI")
		elif get_node_or_null("../GameCompletedUI"):
			game_completed_ui = get_node("../GameCompletedUI")

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if shop_ui:
		shop_ui.shop_closed.connect(_on_shop_closed)


func _process(_delta: float) -> void:
	if _player_in_range and prompt and prompt.visible:
		var bob := sin(float(Time.get_ticks_msec()) * 0.005) * 2.5
		prompt.position.y = _base_prompt_pos_y + bob


func _update_prompt_text() -> void:
	if not prompt:
		return

	var om = _get_objective_manager()
	if om and om.is_ready_to_complete():
		prompt.text = "E  Complete Flower Collection! ✨"
	else:
		prompt.text = "Press E to Sell Flowers"


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		_player_in_range = true
		_update_prompt_text()
		if prompt and (not shop_ui or not shop_ui.is_open()) and (not game_completed_ui or not game_completed_ui.visible):
			prompt.show()


func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		_player_in_range = false
		if prompt:
			prompt.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range:
		return

	if event.is_action_pressed("interact"):
		var om = _get_objective_manager()

		# Check if ready for final completion
		if om and om.is_ready_to_complete():
			get_viewport().set_input_as_handled()
			if prompt:
				prompt.hide()

			var success: bool = om.complete_collection()
			if success:
				if game_completed_ui:
					game_completed_ui.open(om.get_stats())
			return

		# Otherwise open standard selling shop UI
		if shop_ui and not shop_ui.is_open():
			get_viewport().set_input_as_handled()
			if prompt:
				prompt.hide()
			shop_ui.open()


func _on_shop_closed() -> void:
	if _player_in_range and prompt:
		_update_prompt_text()
		prompt.show()


func _get_objective_manager() -> Node:
	if is_inside_tree() and get_tree().root.has_node("ObjectiveManager"):
		return get_tree().root.get_node("ObjectiveManager")
	return null
