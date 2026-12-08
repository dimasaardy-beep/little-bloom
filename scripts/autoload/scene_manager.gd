extends Node

## Scene transition manager for Little Bloom.
## Persists player spawn position across scene changes, provides smooth
## cinematic fade transitions, and coordinates background music without stacking.

signal scene_changed(new_scene_path: String)

var spawn_position: Vector2 = Vector2.ZERO
var _is_transitioning := false

# Overlay for smooth scene fade-out / fade-in
var _overlay_layer: CanvasLayer
var _overlay_rect: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_transition_overlay()
	# Automatically play music for current starting scene
	call_deferred("_sync_music_for_current_scene")


func _setup_transition_overlay() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "SceneTransitionOverlay"
	_overlay_layer.layer = 100
	add_child(_overlay_layer)

	_overlay_rect = ColorRect.new()
	_overlay_rect.name = "FadeRect"
	_overlay_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_rect.color = Color(0.12, 0.09, 0.08, 0.0) # Cozy warm dark fade
	_overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_layer.add_child(_overlay_rect)


## Changes active scene with smooth fade-out and fade-in, and saves spawn position.
func change_scene(scene_path: String, spawn_pos: Vector2 = Vector2.ZERO, fade_time: float = 0.22) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true

	spawn_position = spawn_pos

	# Play door sound
	if get_tree().root.has_node("AudioManager"):
		get_tree().root.get_node("AudioManager").play_sfx("door")

	# Fade out
	if _overlay_rect and fade_time > 0.0:
		var tween := create_tween()
		tween.tween_property(_overlay_rect, "color:a", 1.0, fade_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await tween.finished

	# Change scene
	get_tree().change_scene_to_file(scene_path)
	scene_changed.emit(scene_path)

	# Sync music smoothly
	_sync_music_for_path(scene_path)

	# Fade back in
	if _overlay_rect and fade_time > 0.0:
		var tween_in := create_tween()
		tween_in.tween_property(_overlay_rect, "color:a", 0.0, fade_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tween_in.finished

	_is_transitioning = false


## Retrieves and clears the stored spawn position.
func consume_spawn_position() -> Vector2:
	var pos := spawn_position
	spawn_position = Vector2.ZERO
	return pos


func _sync_music_for_current_scene() -> void:
	var path := ""
	if get_tree().current_scene:
		path = get_tree().current_scene.scene_file_path
	_sync_music_for_path(path)


func _sync_music_for_path(path: String) -> void:
	if not get_tree().root.has_node("AudioManager"):
		return
	var am = get_tree().root.get_node("AudioManager")

	if path.ends_with("WhisperingWoods.tscn"):
		am.play_music("whispering_woods")
	elif path.ends_with("FlowerShop.tscn"):
		am.play_music("flower_shop")
	else:
		# Main.tscn or SunnyMeadow.tscn defaults to sunny_meadow
		am.play_music("sunny_meadow")
