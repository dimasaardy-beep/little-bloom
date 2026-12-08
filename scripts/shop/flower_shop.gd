extends Node2D

## Controls the Flower Shop interior scene, handles camera bounds,
## manages ambient shop cozy effects, and coordinates shop music.

@onready var camera: Camera2D = $Player/Camera2D
@onready var player: CharacterBody2D = $Player
@onready var garland: Node2D = get_node_or_null("Background/Garland")


func _ready() -> void:
	# Ensure Flower Shop music is playing without stacking
	if is_inside_tree() and get_tree().root.has_node("AudioManager"):
		get_tree().root.get_node("AudioManager").play_music("flower_shop")

	# Handle custom spawn position from SceneManager
	if is_inside_tree() and get_tree().root.has_node("SceneManager"):
		var sm = get_tree().root.get_node("SceneManager")
		var spawn_pos: Vector2 = sm.consume_spawn_position()
		if spawn_pos != Vector2.ZERO and player:
			player.global_position = spawn_pos

	if camera:
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = 640
		camera.limit_bottom = 360
		camera.reset_smoothing()


func _process(_delta: float) -> void:
	# Subtle warm garland sway
	if garland:
		var time_sec := float(Time.get_ticks_msec()) * 0.001
		garland.rotation = sin(time_sec * 1.4) * 0.015
