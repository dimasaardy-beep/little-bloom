class_name Player
extends CharacterBody2D

## Horizontal movement speed in pixels per second.
@export var move_speed: float = 170.0
## Upward velocity applied when jumping (negative is up).
@export var jump_velocity: float = -340.0
## Downward acceleration in pixels per second squared.
@export var gravity: float = 1000.0

@onready var visual: Node2D = $Visual


func _physics_process(delta: float) -> void:
	# Apply gravity only while airborne so the player stays settled on the floor.
	if not is_on_floor():
		velocity.y += gravity * delta

	# Jumping is only allowed from the floor, which prevents unlimited mid-air jumps.
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var direction := Input.get_axis("move_left", "move_right")
	if is_zero_approx(direction):
		velocity.x = 0.0
	else:
		velocity.x = direction * move_speed
		visual.scale.x = signf(direction)

	move_and_slide()
