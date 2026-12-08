extends CanvasLayer

## Cozy top-left Coin HUD for Little Bloom.
## Displays the player's current coin balance with a pixel-art coin icon
## and automatically updates whenever CoinManager changes.

@onready var coin_label: Label = $Badge/CoinLabel
@onready var badge: Panel = $Badge

var _current_tween: Tween


func _ready() -> void:
	var mgr := _get_coin_manager()
	if mgr:
		mgr.coins_changed.connect(_on_coins_changed)
		_update_display(mgr.get_coins())
	else:
		_update_display(0)


func _get_coin_manager() -> Node:
	if is_inside_tree() and get_tree().root.has_node("CoinManager"):
		return get_tree().root.get_node("CoinManager")
	return null


func _get_badge() -> Panel:
	if not badge and has_node("Badge"):
		badge = get_node("Badge") as Panel
	return badge


func _get_label() -> Label:
	if not coin_label and has_node("Badge/CoinLabel"):
		coin_label = get_node("Badge/CoinLabel") as Label
	return coin_label


## Optional manual binding if running in test harnesses
func bind_manager(manager: Node) -> void:
	if manager:
		if not manager.coins_changed.is_connected(_on_coins_changed):
			manager.coins_changed.connect(_on_coins_changed)
		_update_display(manager.get_coins())


func _on_coins_changed(new_balance: int, change: int) -> void:
	_update_display(new_balance)
	_play_pop_animation()

	# Play cheerful coin chime when player gains coins
	if change > 0 and is_inside_tree() and get_tree().root.has_node("AudioManager"):
		get_tree().root.get_node("AudioManager").play_sfx("coin_gain")


func _update_display(amount: int) -> void:
	var lbl := _get_label()
	if lbl:
		lbl.text = str(amount)


func _play_pop_animation() -> void:
	var b := _get_badge()
	if not is_inside_tree() or not b:
		return

	if _current_tween and _current_tween.is_valid():
		_current_tween.kill()

	b.pivot_offset = b.size * 0.5
	_current_tween = create_tween().set_parallel(true)
	_current_tween.tween_property(b, "scale", Vector2(1.15, 1.15), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_current_tween.chain().tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Helper to query current displayed coin value
func get_displayed_coins() -> int:
	var lbl := _get_label()
	if lbl:
		return lbl.text.to_int()
	return 0
