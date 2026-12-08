extends Node2D

## World-space bounds used to keep the camera inside Whispering Woods.
@export var camera_bounds := Rect2i(0, 0, 2560, 480)

@onready var camera: Camera2D = $Player/Camera2D
@onready var player: CharacterBody2D = $Player
@onready var spores_node: Node2D = get_node_or_null("Background/GlowingSpores")
@onready var trees_node: Node2D = get_node_or_null("Trees")
@onready var mushrooms_node: Node2D = get_node_or_null("Mushrooms")

var _spore_base_positions: Array[Vector2] = []
var _tree_canopies: Array[Node2D] = []


func _ready() -> void:
	# Ensure Whispering Woods music is playing without stacking
	if is_inside_tree() and get_tree().root.has_node("AudioManager"):
		get_tree().root.get_node("AudioManager").play_music("whispering_woods")

	# Enforce area unlock guard: Whispering Woods cannot be explored unless unlocked
	if is_inside_tree() and get_tree().root.has_node("AreaManager"):
		var am = get_tree().root.get_node("AreaManager")
		if not am.is_unlocked("whispering_woods"):
			if get_tree().root.has_node("SceneManager"):
				get_tree().root.get_node("SceneManager").change_scene("res://scenes/main/Main.tscn")
			else:
				get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
			return

	# Handle custom spawn position from SceneManager
	if is_inside_tree() and get_tree().root.has_node("SceneManager"):
		var sm = get_tree().root.get_node("SceneManager")
		var spawn_pos: Vector2 = sm.consume_spawn_position()
		if spawn_pos != Vector2.ZERO and player:
			player.global_position = spawn_pos

	if camera:
		camera.limit_left = camera_bounds.position.x
		camera.limit_top = camera_bounds.position.y
		camera.limit_right = camera_bounds.end.x
		camera.limit_bottom = camera_bounds.end.y
		camera.reset_smoothing()

	_init_ambient_nodes()


func _init_ambient_nodes() -> void:
	if spores_node:
		for s in spores_node.get_children():
			if s is Node2D:
				_spore_base_positions.append(s.position)

	if trees_node:
		for tree in trees_node.get_children():
			var canopy = tree.get_node_or_null("Canopy")
			if canopy:
				_tree_canopies.append(canopy)


func _process(_delta: float) -> void:
	var time_sec := float(Time.get_ticks_msec()) * 0.001

	# Magical floating spores oscillation
	if spores_node:
		var children = spores_node.get_children()
		for i in range(mini(children.size(), _spore_base_positions.size())):
			var s = children[i]
			if is_instance_valid(s) and s is Node2D:
				var offset_y := sin(time_sec * 2.0 + float(i) * 0.9) * 4.0
				var offset_x := cos(time_sec * 1.2 + float(i) * 0.7) * 2.0
				s.position = _spore_base_positions[i] + Vector2(offset_x, offset_y)

	# Gentle magical tree sway
	for i in range(_tree_canopies.size()):
		var c = _tree_canopies[i]
		if is_instance_valid(c):
			c.rotation = sin(time_sec * 1.2 + float(i) * 1.1) * 0.02

	# Subtle magical mushroom glow pulse
	if mushrooms_node:
		for m in mushrooms_node.get_children():
			var cap = m.get_node_or_null("Cap")
			if cap and is_instance_valid(cap):
				var pulse := 0.9 + 0.15 * sin(time_sec * 2.5 + float(m.get_index()))
				cap.modulate = Color(pulse, pulse, 1.05, 1.0)
