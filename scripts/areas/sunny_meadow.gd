extends Node2D

## World-space bounds used to keep the camera inside the level.
@export var camera_bounds := Rect2i(0, 0, 2560, 480)

@onready var camera: Camera2D = $Player/Camera2D
@onready var player: CharacterBody2D = $Player
@onready var clouds_node: Node2D = get_node_or_null("Background/Clouds")
@onready var trees_node: Node2D = get_node_or_null("Trees")

var _tree_canopies: Array[Node2D] = []


func _ready() -> void:
	# Ensure Sunny Meadow music is playing without stacking
	if is_inside_tree() and get_tree().root.has_node("AudioManager"):
		get_tree().root.get_node("AudioManager").play_music("sunny_meadow")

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

	_init_tree_canopies()


func _init_tree_canopies() -> void:
	if not trees_node:
		return
	for tree in trees_node.get_children():
		var canopy = tree.get_node_or_null("Canopy")
		if canopy:
			_tree_canopies.append(canopy)


func _process(delta: float) -> void:
	# Drifting clouds animation (wraps around 2600 px)
	if clouds_node:
		for cloud in clouds_node.get_children():
			if cloud is Node2D:
				cloud.position.x += 8.0 * delta
				if cloud.position.x > 2650.0:
					cloud.position.x = -80.0

	# Gentle tree breeze sway
	var time_sec := float(Time.get_ticks_msec()) * 0.001
	for i in range(_tree_canopies.size()):
		var c = _tree_canopies[i]
		if is_instance_valid(c):
			c.rotation = sin(time_sec * 1.5 + float(i) * 1.2) * 0.025
