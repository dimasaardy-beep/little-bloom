extends Area2D

## Handles player interaction to enter or leave the Flower Shop or travel between areas.

@export_file("*.tscn") var target_scene: String = "res://scenes/shop/FlowerShop.tscn"
@export var target_spawn_position: Vector2 = Vector2.ZERO
@export var prompt_text: String = "E  Enter Shop"

@onready var prompt: Label = $Prompt

var _player_in_range := false
var _base_prompt_pos_y := -70.0


func _ready() -> void:
	if prompt:
		prompt.text = prompt_text
		_base_prompt_pos_y = prompt.position.y
		prompt.hide()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:
	if _player_in_range and prompt and prompt.visible:
		var bob := sin(float(Time.get_ticks_msec()) * 0.005) * 2.5
		prompt.position.y = _base_prompt_pos_y + bob


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		_player_in_range = true
		if prompt:
			prompt.show()


func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		_player_in_range = false
		if prompt:
			prompt.hide()


func _unhandled_input(event: InputEvent) -> void:
	if _player_in_range and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_transition()


func _transition() -> void:
	if is_inside_tree() and get_tree().root.has_node("SceneManager"):
		get_tree().root.get_node("SceneManager").change_scene(target_scene, target_spawn_position)
	else:
		get_tree().change_scene_to_file(target_scene)
