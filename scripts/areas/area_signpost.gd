extends Area2D

## Interactive signpost in the world that opens the AreaSelectUI.

@export var area_select_ui: CanvasLayer
@onready var prompt: Label = $Prompt

var _player_in_range := false
var _base_prompt_pos_y := -62.0


func _ready() -> void:
	if prompt:
		prompt.text = "E  Travel Map"
		_base_prompt_pos_y = prompt.position.y
		prompt.hide()

	# Auto-detect AreaSelectUI if not explicitly bound
	if not area_select_ui and is_inside_tree():
		if get_node_or_null("../../../AreaSelectUI"):
			area_select_ui = get_node("../../../AreaSelectUI")
		elif get_node_or_null("../../AreaSelectUI"):
			area_select_ui = get_node("../../AreaSelectUI")
		elif get_node_or_null("../AreaSelectUI"):
			area_select_ui = get_node("../AreaSelectUI")

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if area_select_ui and area_select_ui.has_signal("ui_closed"):
		area_select_ui.ui_closed.connect(_on_ui_closed)


func _process(_delta: float) -> void:
	if _player_in_range and prompt and prompt.visible:
		var bob := sin(float(Time.get_ticks_msec()) * 0.005) * 2.5
		prompt.position.y = _base_prompt_pos_y + bob


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		_player_in_range = true
		if prompt and (not area_select_ui or not area_select_ui.is_open()):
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
		if area_select_ui and not area_select_ui.is_open():
			get_viewport().set_input_as_handled()
			if prompt:
				prompt.hide()
			area_select_ui.open()


func _on_ui_closed() -> void:
	if _player_in_range and prompt:
		prompt.show()
