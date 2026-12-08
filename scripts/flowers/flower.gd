@tool
extends Area2D

enum FlowerType { DAISY, TULIP, DANDELION, BLUEBELL, LAVENDER }

@export var flower_type: FlowerType = FlowerType.DAISY:
	set(value):
		flower_type = value
		if is_node_ready():
			_apply_flower_type()

@onready var daisy_visual: Node2D = $Visuals/Daisy
@onready var tulip_visual: Node2D = $Visuals/Tulip
@onready var dandelion_visual: Node2D = $Visuals/Dandelion
@onready var bluebell_visual: Node2D = $Visuals/Bluebell
@onready var lavender_visual: Node2D = $Visuals/Lavender
@onready var prompt: Label = $Prompt

var _player_in_range := false
var _collected := false
var _base_prompt_pos_y := -50.0


func _ready() -> void:
	_apply_flower_type()
	if prompt:
		_base_prompt_pos_y = prompt.position.y
		prompt.hide()

	if Engine.is_editor_hint():
		return

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or _collected:
		return

	# Gentle floating bob animation for interaction prompt
	if _player_in_range and prompt and prompt.visible:
		var bob := sin(float(Time.get_ticks_msec()) * 0.005) * 2.5
		prompt.position.y = _base_prompt_pos_y + bob


func get_flower_name() -> String:
	match flower_type:
		FlowerType.TULIP:
			return "Tulip"
		FlowerType.DANDELION:
			return "Dandelion"
		FlowerType.BLUEBELL:
			return "Bluebell"
		FlowerType.LAVENDER:
			return "Lavender"
		_:
			return "Daisy"


func _apply_flower_type() -> void:
	daisy_visual.visible = flower_type == FlowerType.DAISY
	tulip_visual.visible = flower_type == FlowerType.TULIP
	dandelion_visual.visible = flower_type == FlowerType.DANDELION
	bluebell_visual.visible = flower_type == FlowerType.BLUEBELL
	lavender_visual.visible = flower_type == FlowerType.LAVENDER
	if prompt:
		prompt.text = "E  %s" % get_flower_name()


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body is Player:
		return

	_player_in_range = true
	prompt.show()


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		_player_in_range = false
		prompt.hide()


func _unhandled_input(event: InputEvent) -> void:
	if _collected or not _player_in_range:
		return

	if event.is_action_pressed("interact"):
		_collect()
		get_viewport().set_input_as_handled()


func _collect() -> void:
	if _collected:
		return
	_collected = true
	_player_in_range = false
	monitoring = false
	prompt.hide()

	var fname := get_flower_name()
	var inv := _get_inventory()
	if inv:
		inv.add_flower(fname)

	# Play collection sound effect
	if is_inside_tree() and get_tree().root.has_node("AudioManager"):
		get_tree().root.get_node("AudioManager").play_sfx("collect_flower")

	# Visual collection juice animation:
	_spawn_floating_popup("+1 " + fname)

	var visuals: Node2D = get_node_or_null("Visuals")
	if visuals:
		var tween := create_tween().set_parallel(true)
		tween.tween_property(visuals, "position:y", -24.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(visuals, "scale", Vector2(1.25, 1.25), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.chain().tween_property(visuals, "scale", Vector2.ZERO, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(visuals, "modulate:a", 0.0, 0.28)
		tween.chain().tween_callback(queue_free)
	else:
		queue_free()


func _spawn_floating_popup(text_str: String) -> void:
	var popup := Label.new()
	popup.text = text_str
	popup.z_index = 25
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.position = Vector2(-40, -40)
	popup.custom_minimum_size = Vector2(80, 20)
	popup.add_theme_font_size_override("font_size", 10)
	popup.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78, 1.0))
	popup.add_theme_color_override("font_outline_color", Color(0.25, 0.18, 0.12, 1.0))
	popup.add_theme_constant_override("outline_size", 4)
	add_child(popup)

	var tween := create_tween().set_parallel(true)
	tween.tween_property(popup, "position:y", -64.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


func _get_inventory() -> Node:
	if is_inside_tree() and get_tree().root.has_node("Inventory"):
		return get_tree().root.get_node("Inventory")
	return null
