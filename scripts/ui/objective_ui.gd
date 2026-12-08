extends CanvasLayer

## Cozy top-right Objective HUD for Little Bloom.
## Displays the active milestone "Complete Your First Flower Collection"
## with real-time tracking for Bluebells (0/3), Lavender (0/3), Woods unlock status,
## and guidance when the target is ready to complete at the Flower Shop.

@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/TitleLabel
@onready var bluebell_progress: Label = $Panel/BluebellProgress
@onready var lavender_progress: Label = $Panel/LavenderProgress
@onready var woods_status: Label = $Panel/WoodsStatus
@onready var hint_label: Label = $Panel/HintLabel

var _current_tween: Tween


func _ready() -> void:
	if is_inside_tree() and get_tree().root.has_node("ObjectiveManager"):
		var om = get_tree().root.get_node("ObjectiveManager")
		om.progress_updated.connect(_on_progress_updated)
		om.collection_completed.connect(_on_collection_completed)

	if is_inside_tree() and get_tree().root.has_node("AreaManager"):
		var am = get_tree().root.get_node("AreaManager")
		am.area_unlocked.connect(func(_id, _data): _refresh_display())

	_refresh_display()


func _on_progress_updated(_bb: int, _lv: int, is_ready: bool) -> void:
	_refresh_display()
	if is_ready:
		_pulse_ready_hint()


func _on_collection_completed(_stats: Dictionary) -> void:
	_refresh_display()


func _refresh_display() -> void:
	var om = _get_objective_manager()
	var am = _get_area_manager()

	var bb_count: int = om.bluebells_collected if om else 0
	var lv_count: int = om.lavender_collected if om else 0
	var target_bb: int = om.TARGET_BLUEBELLS if om else 3
	var target_lv: int = om.TARGET_LAVENDER if om else 3
	var is_completed: bool = om.is_collection_completed if om else false
	var is_ready: bool = om.is_ready_to_complete() if om else false

	var woods_unlocked: bool = false
	if am:
		woods_unlocked = am.is_unlocked("whispering_woods")

	if bluebell_progress:
		bluebell_progress.text = "Bluebell: %d/%d" % [mini(bb_count, target_bb), target_bb]
		if bb_count >= target_bb:
			bluebell_progress.add_theme_color_override("font_color", Color(0.2, 0.45, 0.8, 1))
		else:
			bluebell_progress.add_theme_color_override("font_color", Color(0.4, 0.3, 0.2, 1))

	if lavender_progress:
		lavender_progress.text = "Lavender: %d/%d" % [mini(lv_count, target_lv), target_lv]
		if lv_count >= target_lv:
			lavender_progress.add_theme_color_override("font_color", Color(0.55, 0.25, 0.75, 1))
		else:
			lavender_progress.add_theme_color_override("font_color", Color(0.4, 0.3, 0.2, 1))

	if woods_status:
		if woods_unlocked:
			woods_status.text = "Woods: Unlocked"
			woods_status.add_theme_color_override("font_color", Color(0.2, 0.55, 0.2, 1))
		else:
			woods_status.text = "Woods: Locked (50c)"
			woods_status.add_theme_color_override("font_color", Color(0.7, 0.35, 0.2, 1))

	if hint_label:
		if is_completed:
			hint_label.text = "Collection Complete! 🎉"
			hint_label.add_theme_color_override("font_color", Color(0.2, 0.55, 0.2, 1))
		elif is_ready:
			hint_label.text = "Ready! Return to Flower Shop counter!"
			hint_label.add_theme_color_override("font_color", Color(0.85, 0.55, 0.1, 1))
		else:
			hint_label.text = "Gather flowers & unlock woods"
			hint_label.add_theme_color_override("font_color", Color(0.55, 0.45, 0.35, 1))


func _pulse_ready_hint() -> void:
	if not hint_label:
		return
	if _current_tween and _current_tween.is_valid():
		_current_tween.kill()

	_current_tween = create_tween().set_loops(3)
	_current_tween.tween_property(hint_label, "theme_override_colors/font_color", Color(0.95, 0.75, 0.1, 1), 0.2)
	_current_tween.tween_property(hint_label, "theme_override_colors/font_color", Color(0.85, 0.55, 0.1, 1), 0.2)


func _get_objective_manager() -> Node:
	if is_inside_tree() and get_tree().root.has_node("ObjectiveManager"):
		return get_tree().root.get_node("ObjectiveManager")
	return null


func _get_area_manager() -> Node:
	if is_inside_tree() and get_tree().root.has_node("AreaManager"):
		return get_tree().root.get_node("AreaManager")
	return null
