extends CanvasLayer

## UI for viewing available areas, checking unlock status, and unlocking new areas with coins.

signal ui_closed

@onready var panel: Panel = $Panel
@onready var status_label: Label = $Panel/StatusLabel
@onready var close_button: Button = $Panel/CloseButton
@onready var area_list: VBoxContainer = $Panel/ScrollContainer/AreaList

var _area_cards: Dictionary = {}
var _pop_tween: Tween


func _ready() -> void:
	hide()
	if close_button:
		close_button.pressed.connect(func():
			_play_sfx("button_click")
			close()
		)
		close_button.mouse_entered.connect(func(): _play_sfx("button_hover"))

	if is_inside_tree() and get_tree().root.has_node("AreaManager"):
		get_tree().root.get_node("AreaManager").area_unlocked.connect(_on_area_unlocked)
		get_tree().root.get_node("AreaManager").area_unlock_failed.connect(_on_area_unlock_failed)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return

	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE) or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	show()
	_play_sfx("open_inventory")
	_animate_open()
	_refresh_ui()
	_set_status("Choose a destination to explore or unlock with coins:")


func close() -> void:
	if visible:
		_play_sfx("close_inventory")
	hide()
	ui_closed.emit()


func is_open() -> bool:
	return visible


func _animate_open() -> void:
	if not panel:
		return
	if _pop_tween and _pop_tween.is_valid():
		_pop_tween.kill()

	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.95, 0.95)
	panel.modulate.a = 0.6

	_pop_tween = create_tween().set_parallel(true)
	_pop_tween.tween_property(panel, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_property(panel, "modulate:a", 1.0, 0.12)


func _on_area_unlocked(area_id: String, area_data: AreaData) -> void:
	_play_sfx("unlock_area")
	_set_status("✨ Unlocked %s for %d coins!" % [area_data.area_name, area_data.unlock_cost])
	_pulse_status(Color(0.2, 0.6, 0.2, 1))
	_refresh_ui()


func _on_area_unlock_failed(_area_id: String, reason: String) -> void:
	_set_status(reason)
	_pulse_status(Color(0.8, 0.25, 0.2, 1))


func _pulse_status(flash_color: Color) -> void:
	if not status_label:
		return
	var orig := status_label.get_theme_color("font_color")
	var t := create_tween()
	t.tween_property(status_label, "theme_override_colors/font_color", flash_color, 0.1)
	t.tween_property(status_label, "theme_override_colors/font_color", orig, 0.35)


func _get_area_manager() -> Node:
	if is_inside_tree() and get_tree().root.has_node("AreaManager"):
		return get_tree().root.get_node("AreaManager")
	return null


func _refresh_ui() -> void:
	var am = _get_area_manager()
	if not am or not area_list:
		return

	var all_areas: Array[AreaData] = AreaData.get_all_area_data()
	for data in all_areas:
		_update_or_create_card(data, am.is_unlocked(data.id))


func _update_or_create_card(data: AreaData, is_unlocked: bool) -> void:
	var card: PanelContainer
	if _area_cards.has(data.id):
		card = _area_cards[data.id]
	else:
		card = _create_card(data)
		_area_cards[data.id] = card
		area_list.add_child(card)

	var status_tag: Label = card.get_node("Content/Header/StatusTag")
	var action_btn: Button = card.get_node("Content/Header/ActionBtn")

	if is_unlocked:
		status_tag.text = "Unlocked"
		status_tag.add_theme_color_override("font_color", Color(0.25, 0.52, 0.22, 1))
		action_btn.text = "Explore"
		action_btn.disabled = false
	else:
		status_tag.text = "Locked (%dc)" % data.unlock_cost
		status_tag.add_theme_color_override("font_color", Color(0.68, 0.35, 0.22, 1))
		action_btn.text = "Unlock (%dc)" % data.unlock_cost
		action_btn.disabled = false


func _create_card(data: AreaData) -> PanelContainer:
	var container := PanelContainer.new()
	container.name = data.id.capitalize() + "Card"
	container.custom_minimum_size = Vector2(0, 56)

	var content := VBoxContainer.new()
	content.name = "Content"
	container.add_child(content)

	var header := HBoxContainer.new()
	header.name = "Header"
	content.add_child(header)

	var name_label := Label.new()
	name_label.text = data.area_name
	name_label.custom_minimum_size = Vector2(110, 0)
	name_label.add_theme_color_override("font_color", Color(0.3, 0.19, 0.11, 1))
	name_label.add_theme_font_size_override("font_size", 11)
	header.add_child(name_label)

	var status_tag := Label.new()
	status_tag.name = "StatusTag"
	status_tag.text = "Checking..."
	status_tag.custom_minimum_size = Vector2(95, 0)
	status_tag.add_theme_font_size_override("font_size", 9)
	header.add_child(status_tag)

	var action_btn := Button.new()
	action_btn.name = "ActionBtn"
	action_btn.text = "..."
	action_btn.custom_minimum_size = Vector2(85, 22)
	action_btn.add_theme_font_size_override("font_size", 9)
	action_btn.pressed.connect(func():
		_play_sfx("button_click")
		_on_action_pressed(data)
	)
	action_btn.mouse_entered.connect(func(): _play_sfx("button_hover"))
	header.add_child(action_btn)

	var desc_label := Label.new()
	desc_label.text = data.description
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.add_theme_color_override("font_color", Color(0.48, 0.38, 0.28, 1))
	desc_label.add_theme_font_size_override("font_size", 8)
	content.add_child(desc_label)

	return container


func _on_action_pressed(data: AreaData) -> void:
	var am = _get_area_manager()
	if not am:
		return

	if not am.is_unlocked(data.id):
		am.unlock_area(data.id)
	else:
		var current_path := ""
		if get_tree().current_scene:
			current_path = get_tree().current_scene.scene_file_path

		# Check if the player is currently in this area
		var is_current := false
		if data.id == "sunny_meadow" and (current_path.ends_with("Main.tscn") or current_path.ends_with("SunnyMeadow.tscn")):
			is_current = true
		elif current_path == data.scene_path:
			is_current = true

		if is_current:
			_set_status("You are currently in %s!" % data.area_name)
		else:
			if ResourceLoader.exists(data.scene_path):
				close()
				if get_tree().root.has_node("SceneManager"):
					get_tree().root.get_node("SceneManager").change_scene(data.scene_path)
				else:
					get_tree().change_scene_to_file(data.scene_path)
			else:
				_set_status("%s is unlocked! Exploration scene coming in the next milestone." % data.area_name)


func _set_status(msg: String) -> void:
	if status_label:
		status_label.text = msg


func _play_sfx(sfx_key: String) -> void:
	if is_inside_tree() and get_tree().root.has_node("AudioManager"):
		get_tree().root.get_node("AudioManager").play_sfx(sfx_key)
