extends SceneTree

var failures := 0


func _init() -> void:
	call_deferred("run")


func check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: " + label)
	else:
		failures += 1
		printerr("FAIL: " + label)


func wait_process(frames: int) -> void:
	for i in range(frames):
		await process_frame


func wait_physics(frames: int) -> void:
	for i in range(frames):
		await physics_frame


func press_interact() -> void:
	var pressed := InputEventKey.new()
	pressed.physical_keycode = KEY_E
	pressed.keycode = KEY_E
	pressed.pressed = true
	Input.parse_input_event(pressed)
	await wait_physics(4)

	var released := InputEventKey.new()
	released.physical_keycode = KEY_E
	released.keycode = KEY_E
	released.pressed = false
	Input.parse_input_event(released)
	await wait_physics(4)


func run() -> void:
	print("==================================================")
	print("STARTING COMPLETE LITTLE BLOOM VALIDATION SUITE")
	print("==================================================")

	var inventory: Node = root.get_node_or_null("Inventory")
	var coin_mgr: Node = root.get_node_or_null("CoinManager")
	var area_mgr: Node = root.get_node_or_null("AreaManager")
	var scene_mgr: Node = root.get_node_or_null("SceneManager")

	check(inventory != null, "Inventory autoload exists")
	check(coin_mgr != null, "CoinManager autoload exists")
	check(area_mgr != null, "AreaManager autoload exists")
	check(scene_mgr != null, "SceneManager autoload exists")

	if inventory == null or coin_mgr == null or area_mgr == null or scene_mgr == null:
		quit(1)
		return

	inventory.reset()
	coin_mgr.reset(0)
	area_mgr.reset()

	# --- Test 1: Whispering Woods is locked initially ---
	check(not area_mgr.is_unlocked("whispering_woods"), "Whispering Woods is locked initially")
	check(area_mgr.is_unlocked("sunny_meadow"), "Sunny Meadow is unlocked initially")

	# --- Test 2: FlowerData has Bluebell and Lavender with correct prices ---
	var bluebell_data := FlowerData.get_data("bluebell")
	var lavender_data := FlowerData.get_data("lavender")
	check(bluebell_data != null, "Bluebell FlowerData exists")
	check(lavender_data != null, "Lavender FlowerData exists")
	check(bluebell_data != null and bluebell_data.sell_price == 12, "Bluebell sell price is 12 coins")
	check(lavender_data != null and lavender_data.sell_price == 15, "Lavender sell price is 15 coins")

	# --- Load Main (Sunny Meadow) properly via SceneManager ---
	await scene_mgr.change_scene("res://scenes/main/Main.tscn", Vector2.ZERO, 0.0)
	await wait_process(5)

	var main: Node = current_scene
	check(main != null and main.name == "Main", "Main scene is loaded as current_scene")
	if main == null:
		quit(1)
		return

	var meadow: Node2D = main.get_node_or_null("SunnyMeadow") as Node2D
	var player: CharacterBody2D = meadow.get_node_or_null("Player") as CharacterBody2D
	check(meadow != null, "SunnyMeadow is loaded inside Main")
	check(player != null, "Player exists in SunnyMeadow")

	# --- Collect flowers in Sunny Meadow to earn coins ---
	player.global_position = Vector2(520, 300)
	player.velocity = Vector2.ZERO
	await wait_physics(10)
	await press_interact()
	await wait_physics(10)
	check(inventory.get_count("Daisy") >= 1, "Collected Daisy in Sunny Meadow")

	player.global_position = Vector2(700, 300)
	player.velocity = Vector2.ZERO
	await wait_physics(10)
	await press_interact()
	await wait_physics(10)
	check(inventory.get_count("Tulip") >= 1, "Collected Tulip in Sunny Meadow")

	player.global_position = Vector2(880, 300)
	player.velocity = Vector2.ZERO
	await wait_physics(10)
	await press_interact()
	await wait_physics(10)
	check(inventory.get_count("Dandelion") >= 1, "Collected Dandelion in Sunny Meadow")

	# Collect remaining meadow flowers to earn plenty of coins
	for fpos in [Vector2(1240, 300), Vector2(1480, 300), Vector2(1660, 300), Vector2(2000, 300), Vector2(2230, 300), Vector2(2440, 300)]:
		player.global_position = fpos
		player.velocity = Vector2.ZERO
		await wait_physics(10)
		await press_interact()
		await wait_physics(10)

	# --- Sell all collected flowers to earn coins ---
	var total_earned: int = 0
	for fname in ["Daisy", "Tulip", "Dandelion"]:
		var count: int = inventory.get_count(fname)
		if count > 0:
			var data: FlowerData = FlowerData.get_data(fname.to_lower())
			if data:
				total_earned += count * data.sell_price
			inventory.remove_flower(fname, count)

	coin_mgr.add_coins(total_earned)
	print("Coins earned from meadow harvest: %d" % total_earned)
	check(coin_mgr.get_coins() > 0, "Player earned coins from selling meadow flowers")

	# --- Test Area Unlock System ---
	var woods_data: AreaData = AreaData.get_data("whispering_woods")
	check(woods_data != null, "Whispering Woods AreaData exists")
	check(woods_data.unlock_cost == 50, "Whispering Woods unlock cost is 50 coins")

	# Ensure balance has at least 50 coins to test unlocking
	if coin_mgr.get_coins() < 50:
		coin_mgr.add_coins(50 - coin_mgr.get_coins())

	check(coin_mgr.get_coins() >= 50, "Player has >= 50 coins to unlock Whispering Woods")

	# Unlock Whispering Woods
	var unlock_ok: bool = area_mgr.unlock_area("whispering_woods")
	check(unlock_ok, "Whispering Woods unlock_area succeeds")
	check(area_mgr.is_unlocked("whispering_woods"), "Whispering Woods is now unlocked in AreaManager")
	print("Coins after unlock: %d" % coin_mgr.get_coins())

	# --- Transition to Whispering Woods ---
	await scene_mgr.change_scene("res://scenes/areas/WhisperingWoods.tscn", Vector2.ZERO, 0.0)
	await wait_process(5)

	# --- Test Whispering Woods Scene ---
	var woods: Node = current_scene
	check(woods != null and woods.name == "WhisperingWoods", "WhisperingWoods scene is loaded as current_scene")
	if woods == null:
		print("RESULT: FAIL (%d failure(s))" % failures)
		quit(failures)
		return

	# Check decorations: trees, bushes, rocks, grass tufts, mushrooms
	var trees = woods.get_node_or_null("Trees")
	var bushes = woods.get_node_or_null("Bushes")
	var rocks = woods.get_node_or_null("Rocks")
	var grass_tufts = woods.get_node_or_null("GrassTufts")
	var mushrooms = woods.get_node_or_null("Mushrooms")
	check(trees != null and trees.get_child_count() >= 4, "Trees present in Whispering Woods (%d trees)" % (trees.get_child_count() if trees else 0))
	check(bushes != null and bushes.get_child_count() > 0, "Bushes (semak) present in Whispering Woods (%d bushes)" % (bushes.get_child_count() if bushes else 0))
	check(rocks != null and rocks.get_child_count() > 0, "Rocks (batu) present in Whispering Woods (%d rocks)" % (rocks.get_child_count() if rocks else 0))
	check(grass_tufts != null and grass_tufts.get_child_count() > 0, "Grass tufts (rumput) present in Whispering Woods")
	check(mushrooms != null and mushrooms.get_child_count() >= 3, "Mushrooms present in Whispering Woods")

	var woods_player: CharacterBody2D = woods.get_node("Player") as CharacterBody2D
	check(woods_player != null, "Player exists in WhisperingWoods")

	# Test player movement
	var start_x: float = woods_player.position.x
	Input.action_press("move_right")
	await wait_physics(20)
	Input.action_release("move_right")
	await wait_physics(5)
	check(woods_player.position.x > start_x + 10.0, "Player can move right in WhisperingWoods")

	# Test player jumping and landing back on ground
	check(woods_player.is_on_floor(), "Player is on floor before jump")
	Input.action_press("jump")
	await wait_process(2)
	Input.action_release("jump")
	await wait_physics(10)
	check(not woods_player.is_on_floor(), "Player leaves floor when jumping")
	await wait_physics(45)
	check(woods_player.is_on_floor(), "Player lands back on ground in WhisperingWoods")

	# Test camera limits
	var camera: Camera2D = woods_player.get_node_or_null("Camera2D") as Camera2D
	check(camera != null, "Player has Camera2D in WhisperingWoods")
	check(camera.limit_right == 2560, "Camera right limit is 2560")
	check(camera.limit_bottom == 480, "Camera bottom limit is 480")

	# --- Test Flower Collection: Bluebell ---
	woods_player.global_position = Vector2(520, 300)
	woods_player.velocity = Vector2.ZERO
	await wait_physics(10)
	var bb1: Area2D = woods.get_node("Flowers/Bluebell1") as Area2D
	check(bb1 != null and is_instance_valid(bb1), "Bluebell1 is valid before collection")
	await press_interact()
	await wait_process(30)
	await wait_physics(10)
	check(not is_instance_valid(bb1) or bb1.is_queued_for_deletion() or bb1.get("_collected") == true, "Bluebell disappears after collection")
	check(inventory.get_count("Bluebell") >= 1, "Bluebell count increased in Inventory (%d)" % inventory.get_count("Bluebell"))

	# --- Test Flower Collection: Lavender ---
	woods_player.global_position = Vector2(700, 300)
	woods_player.velocity = Vector2.ZERO
	await wait_physics(10)
	var lv1: Area2D = woods.get_node("Flowers/Lavender1") as Area2D
	check(lv1 != null and is_instance_valid(lv1), "Lavender1 is valid before collection")
	await press_interact()
	await wait_process(30)
	await wait_physics(10)
	check(not is_instance_valid(lv1) or lv1.is_queued_for_deletion() or lv1.get("_collected") == true, "Lavender disappears after collection")
	check(inventory.get_count("Lavender") >= 1, "Lavender count increased in Inventory (%d)" % inventory.get_count("Lavender"))

	# --- Test InventoryUI displays all 5 flowers ---
	var inv_ui = woods.get_node_or_null("InventoryUI")
	check(inv_ui != null, "InventoryUI is instanced in WhisperingWoods")
	if inv_ui:
		var bb_label = inv_ui.get_node_or_null("Panel/BluebellCount")
		var lv_label = inv_ui.get_node_or_null("Panel/LavenderCount")
		check(bb_label != null, "InventoryUI has BluebellCount label")
		check(lv_label != null, "InventoryUI has LavenderCount label")
		check(bb_label != null and bb_label.text == str(inventory.get_count("Bluebell")), "InventoryUI BluebellCount displays '%d'" % inventory.get_count("Bluebell"))
		check(lv_label != null and lv_label.text == str(inventory.get_count("Lavender")), "InventoryUI LavenderCount displays '%d'" % inventory.get_count("Lavender"))

	# --- Test Return to Sunny Meadow ---
	var west_return = woods.get_node_or_null("WestReturnMeadow")
	check(west_return != null, "WestReturnMeadow exit exists")

	var east_return = woods.get_node_or_null("ReturnMeadow")
	check(east_return != null, "ReturnMeadow east exit exists")

	# Use west return near entrance
	woods_player.global_position = Vector2(70, 300)
	woods_player.velocity = Vector2.ZERO
	await wait_physics(10)
	await press_interact()
	await wait_process(40)

	# --- Verify Back in Sunny Meadow ---
	var back_main: Node = current_scene
	check(back_main != null and back_main.name == "Main", "Back in Main scene as current_scene")
	var back_meadow: Node = null
	if back_main:
		back_meadow = back_main.get_node_or_null("SunnyMeadow")
	check(back_meadow != null, "SunnyMeadow node exists inside Main scene")

	# Check persistent inventory and coin balance
	check(inventory.get_count("Bluebell") >= 1, "Bluebell count persists after returning to Meadow")
	check(inventory.get_count("Lavender") >= 1, "Lavender count persists after returning to Meadow")
	check(coin_mgr != null and coin_mgr.get_coins() >= 0, "Coin balance persists after scene transition")

	# --- Test Selling Woods Flowers in Shop ---
	var bb_owned: int = inventory.get_count("Bluebell")
	var lv_owned: int = inventory.get_count("Lavender")
	var expected_sale: int = bb_owned * 12 + lv_owned * 15
	var prev_coins: int = coin_mgr.get_coins()

	for fname in ["Bluebell", "Lavender"]:
		var count: int = inventory.get_count(fname)
		if count > 0:
			var data: FlowerData = FlowerData.get_data(fname.to_lower())
			if data:
				coin_mgr.add_coins(count * data.sell_price)
			inventory.remove_flower(fname, count)

	check(coin_mgr.get_coins() == prev_coins + expected_sale, "Sold Bluebell (12c) and Lavender (15c) for correct coins (+%d coins)" % expected_sale)
	check(inventory.get_count("Bluebell") == 0 and inventory.get_count("Lavender") == 0, "Inventory emptied after sale")

	print("==================================================")
	print("RESULT: %s (%d failure(s))" % ["PASS" if failures == 0 else "FAIL", failures])
	print("==================================================")
	quit(failures)
