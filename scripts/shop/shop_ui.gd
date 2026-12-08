extends CanvasLayer

## Selling Interface for Little Bloom Flower Shop.
## Connects with Inventory and CoinManager to sell collected flowers
## according to their sell prices defined in FlowerData.

signal shop_closed

@onready var panel: Panel = $Panel
@onready var status_label: Label = $Panel/StatusLabel
@onready var total_value_label: Label = $Panel/TotalValueLabel
@onready var empty_message: Label = $Panel/EmptyMessage
@onready var sell_all_button: Button = $Panel/SellAllButton
@onready var close_button: Button = $Panel/CloseButton
@onready var flower_list: VBoxContainer = $Panel/ScrollContainer/FlowerList

var _flower_rows: Dictionary = {}
var _is_selling := false
var _pop_tween: Tween


func _ready() -> void:
	hide()
	if close_button:
		close_button.pressed.connect(func():
			_play_sfx("button_click")
			close()
		)
		close_button.mouse_entered.connect(func(): _play_sfx("button_hover"))

	if sell_all_button:
		sell_all_button.pressed.connect(_on_sell_all_pressed)
		sell_all_button.mouse_entered.connect(func(): _play_sfx("button_hover"))

	if is_inside_tree() and get_tree().root.has_node("Inventory"):
		get_tree().root.get_node("Inventory").inventory_changed.connect(_on_inventory_changed)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return

	# Close with Escape or E
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE) or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	show()
	_play_sfx("open_shop")
	_animate_open()
	_refresh_ui()
	_set_status("Welcome to the Flower Shop! Here are today's rates:")


func close() -> void:
	if visible:
		_play_sfx("close_shop")
	hide()
	shop_closed.emit()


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


func _on_inventory_changed(_flowers: Dictionary) -> void:
	if visible:
		_refresh_ui()


func _get_inventory() -> Node:
	if is_inside_tree() and get_tree().root.has_node("Inventory"):
		return get_tree().root.get_node("Inventory")
	return null


func _get_coin_manager() -> Node:
	if is_inside_tree() and get_tree().root.has_node("CoinManager"):
		return get_tree().root.get_node("CoinManager")
	return null


func _refresh_ui() -> void:
	var inv = _get_inventory()
	if not inv or not flower_list:
		return

	var all_flowers: Array[FlowerData] = FlowerData.get_all_flower_data()
	var total_sale_value := 0
	var total_flowers_owned := 0

	for data in all_flowers:
		var fname: String = data.flower_name
		var count: int = inv.get_count(fname)
		var price: int = data.sell_price
		var subtotal: int = count * price
		total_sale_value += subtotal
		total_flowers_owned += count

		_update_or_create_row(data, count, subtotal)

	# Update total value display
	if total_value_label:
		total_value_label.text = "Total Value: %d Coins" % total_sale_value

	# Update empty state message & Sell All button
	if total_flowers_owned > 0:
		if empty_message:
			empty_message.hide()
		sell_all_button.text = "Sell All (+%d Coins)" % total_sale_value
		sell_all_button.disabled = false
	else:
		if empty_message:
			empty_message.show()
		sell_all_button.text = "Sell All (0 Coins)"
		sell_all_button.disabled = true


func _update_or_create_row(data: FlowerData, count: int, subtotal: int) -> void:
	var fname := data.flower_name
	var row: HBoxContainer

	if _flower_rows.has(fname):
		row = _flower_rows[fname]
	else:
		row = _create_row(data)
		_flower_rows[fname] = row
		flower_list.add_child(row)

	var count_label: Label = row.get_node("CountLabel")
	var subtotal_label: Label = row.get_node("SubtotalLabel")

	count_label.text = "x%d" % count
	subtotal_label.text = "%dc" % subtotal

	if count > 0:
		count_label.add_theme_color_override("font_color", Color(0.3, 0.5, 0.25, 1))
	else:
		count_label.add_theme_color_override("font_color", Color(0.55, 0.45, 0.38, 0.7))


func _create_row(data: FlowerData) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = data.flower_name + "Row"
	row.custom_minimum_size = Vector2(0, 22)

	# Flower name
	var name_label := Label.new()
	name_label.text = data.flower_name
	name_label.custom_minimum_size = Vector2(85, 0)
	name_label.add_theme_color_override("font_color", Color(0.3, 0.2, 0.12, 1))
	name_label.add_theme_font_size_override("font_size", 10)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)

	# Unit price
	var price_label := Label.new()
	price_label.text = "%d coins" % data.sell_price
	price_label.custom_minimum_size = Vector2(65, 0)
	price_label.add_theme_color_override("font_color", Color(0.5, 0.38, 0.22, 1))
	price_label.add_theme_font_size_override("font_size", 9)
	price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(price_label)

	# Owned count
	var count_label := Label.new()
	count_label.name = "CountLabel"
	count_label.text = "x0"
	count_label.custom_minimum_size = Vector2(45, 0)
	count_label.add_theme_color_override("font_color", Color(0.55, 0.45, 0.38, 0.7))
	count_label.add_theme_font_size_override("font_size", 9)
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(count_label)

	# Subtotal
	var subtotal_label := Label.new()
	subtotal_label.name = "SubtotalLabel"
	subtotal_label.text = "0c"
	subtotal_label.custom_minimum_size = Vector2(50, 0)
	subtotal_label.add_theme_color_override("font_color", Color(0.42, 0.28, 0.16, 1))
	subtotal_label.add_theme_font_size_override("font_size", 9)
	subtotal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	subtotal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(subtotal_label)

	return row


func _on_sell_all_pressed() -> void:
	if _is_selling:
		return
	_is_selling = true
	sell_all_button.disabled = true
	_play_sfx("button_click")

	var inv = _get_inventory()
	var cm = _get_coin_manager()
	if not inv or not cm:
		_is_selling = false
		return

	var all_flowers = FlowerData.get_all_flower_data()
	var total_earned := 0
	var total_sold := 0

	for data in all_flowers:
		var count: int = inv.get_count(data.flower_name)
		if count > 0:
			if inv.remove_flower(data.flower_name, count):
				total_earned += count * data.sell_price
				total_sold += count

	if total_earned > 0:
		cm.add_coins(total_earned)
		_play_sfx("sell_flower")
		_set_status("Sold %d flowers! Earned +%d coins." % [total_sold, total_earned])
		_pulse_label(status_label, Color(0.2, 0.55, 0.2, 1))
		_pulse_label(total_value_label, Color(0.9, 0.6, 0.1, 1))
	else:
		_set_status("Your flower basket is empty. No coins earned.")

	_refresh_ui()
	_is_selling = false


func _pulse_label(lbl: Label, flash_color: Color) -> void:
	if not lbl:
		return
	var orig_color := lbl.get_theme_color("font_color")
	var t := create_tween()
	t.tween_property(lbl, "theme_override_colors/font_color", flash_color, 0.1)
	t.tween_property(lbl, "theme_override_colors/font_color", orig_color, 0.3)


func _set_status(msg: String) -> void:
	if status_label:
		status_label.text = msg


func _play_sfx(sfx_key: String) -> void:
	if is_inside_tree() and get_tree().root.has_node("AudioManager"):
		get_tree().root.get_node("AudioManager").play_sfx(sfx_key)
