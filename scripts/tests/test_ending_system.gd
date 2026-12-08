extends SceneTree

## Automated test suite for Little Bloom - Completion Condition & Ending System.
## Validates:
## 1. ObjectiveManager initialization and initial values.
## 2. Flower tracking (Bluebell & Lavender increment, Daisy/other general increment).
## 3. Selling/removing flowers does NOT decrease objective progress.
## 4. Woods unlock condition requirement (50c or AreaManager unlock).
## 5. Ready condition (3 Bluebells + 3 Lavender + Woods unlocked).
## 6. Cashier counter completion trigger & single-execution guard.
## 7. GameCompletedUI stats display & button callbacks.
## 8. Play Again full reset behavior across all managers.
## 9. Scene node integration (Main, FlowerShop, WhisperingWoods).

var passed_count := 0
var failed_count := 0


func _init() -> void:
	call_deferred("run_tests")


func assert_true(condition: bool, msg: String) -> void:
	if condition:
		passed_count += 1
		print("  [PASS] %s" % msg)
	else:
		failed_count += 1
		printerr("  [FAIL] %s" % msg)


func run_tests() -> void:
	print("==================================================")
	print("TEST SUITE: COMPLETION CONDITION & ENDING SYSTEM")
	print("==================================================")

	test_objective_manager_basics()
	test_flower_tracking_and_selling_persistence()
	test_completion_condition_logic()
	test_objective_ui_rendering()
	test_game_completed_ui_and_reset()
	test_scene_integrations()

	print("==================================================")
	print("RESULTS: %d Passed, %d Failed" % [passed_count, failed_count])
	print("==================================================")

	if failed_count == 0:
		print("ALL ENDING SYSTEM TESTS PASSED SUCCESSFULLY!")
	else:
		printerr("SOME TESTS FAILED! Check output above.")

	quit(0 if failed_count == 0 else 1)


func test_objective_manager_basics() -> void:
	print("\n--- 1. Testing ObjectiveManager Basics ---")
	var om: Node = root.get_node_or_null("ObjectiveManager")
	assert_true(om != null, "ObjectiveManager Autoload exists in root")
	if not om:
		return

	om.reset()
	assert_true(om.bluebells_collected == 0, "Initial bluebells_collected is 0")
	assert_true(om.lavender_collected == 0, "Initial lavender_collected is 0")
	assert_true(om.total_flowers_collected == 0, "Initial total_flowers_collected is 0")
	assert_true(om.is_collection_completed == false, "Initial is_collection_completed is false")
	assert_true(om.is_ready_to_complete() == false, "Initial is_ready_to_complete() is false")


func test_flower_tracking_and_selling_persistence() -> void:
	print("\n--- 2. Testing Flower Tracking & Selling Persistence ---")
	var om: Node = root.get_node_or_null("ObjectiveManager")
	var inv: Node = root.get_node_or_null("Inventory")
	var cm: Node = root.get_node_or_null("CoinManager")
	var am: Node = root.get_node_or_null("AreaManager")
	if not om or not inv or not cm or not am:
		printerr("Required managers missing!")
		return

	om.reset()
	inv.reset()
	cm.reset(0)
	am.reset()

	# Add Daisy (generic flower)
	inv.add_flower("Daisy", 2)
	assert_true(om.bluebells_collected == 0, "Daisy does not increase bluebells_collected")
	assert_true(om.lavender_collected == 0, "Daisy does not increase lavender_collected")
	assert_true(om.total_flowers_collected == 2, "Daisy increases total_flowers_collected to 2")

	# Add Bluebells
	inv.add_flower("Bluebell", 1)
	inv.add_flower("Bluebell", 2)
	assert_true(om.bluebells_collected == 3, "Bluebells collected tracked to 3")
	assert_true(inv.get_count("Bluebell") == 3, "Inventory contains 3 Bluebells")

	# Add Lavender
	inv.add_flower("Lavender", 4)
	assert_true(om.lavender_collected == 4, "Lavender collected tracked to 4")
	assert_true(inv.get_count("Lavender") == 4, "Inventory contains 4 Lavenders")

	# Now simulate selling all flowers (remove from inventory)
	inv.remove_flower("Bluebell", 3)
	inv.remove_flower("Lavender", 4)
	inv.remove_flower("Daisy", 2)
	cm.add_coins(3 * 12 + 4 * 15 + 2 * 5) # 36 + 60 + 10 = 106 coins

	assert_true(inv.get_count("Bluebell") == 0, "Inventory Bluebells removed after selling")
	assert_true(inv.get_count("Lavender") == 0, "Inventory Lavender removed after selling")
	assert_true(om.bluebells_collected == 3, "Bluebells progress remains 3 after selling (MUST NOT DECREASE)")
	assert_true(om.lavender_collected == 4, "Lavender progress remains 4 after selling (MUST NOT DECREASE)")
	assert_true(om.total_coins_earned == 106, "Total coins earned tracked correctly (106 coins)")


func test_completion_condition_logic() -> void:
	print("\n--- 3. Testing Completion Condition Logic ---")
	var om: Node = root.get_node_or_null("ObjectiveManager")
	var am: Node = root.get_node_or_null("AreaManager")
	if not om or not am:
		return

	om.reset()
	am.reset()

	# Case A: Neither flowers nor area ready
	assert_true(om.is_ready_to_complete() == false, "Not ready with 0 flowers and locked woods")
	assert_true(om.complete_collection() == false, "complete_collection() fails when not ready")

	# Case B: Woods unlocked but flowers not ready
	am.unlock_area("whispering_woods") # note: unlock cost waived if manually set or coins added
	# If unlock_area failed due to cost, force unlock for logic test:
	if not am.is_unlocked("whispering_woods"):
		root.get_node("CoinManager").add_coins(100)
		am.unlock_area("whispering_woods")
	assert_true(am.is_unlocked("whispering_woods"), "Whispering Woods is unlocked")
	assert_true(om.is_ready_to_complete() == false, "Not ready when flowers < 3")

	# Case C: 3 Bluebells collected, 2 Lavender collected (almost ready)
	om.record_flower_collected("Bluebell", 3)
	om.record_flower_collected("Lavender", 2)
	assert_true(om.is_ready_to_complete() == false, "Not ready when lavender is 2/3")

	# Case D: 3 Lavender collected -> ALL CONDITIONS SATISFIED!
	om.record_flower_collected("Lavender", 1)
	assert_true(om.bluebells_collected >= 3, "Bluebells >= 3 (actual: %d)" % om.bluebells_collected)
	assert_true(om.lavender_collected >= 3, "Lavender >= 3 (actual: %d)" % om.lavender_collected)
	assert_true(om.is_ready_to_complete() == true, "is_ready_to_complete() is TRUE when all conditions met")

	# Trigger completion
	var success: bool = om.complete_collection()
	assert_true(success == true, "complete_collection() succeeds")
	assert_true(om.is_collection_completed == true, "is_collection_completed is true")

	# Prevent duplicate completion
	var second_attempt: bool = om.complete_collection()
	assert_true(second_attempt == false, "Second complete_collection() fails (anti-duplicate trigger)")
	assert_true(om.is_ready_to_complete() == false, "is_ready_to_complete() returns false once already completed")


func test_objective_ui_rendering() -> void:
	print("\n--- 4. Testing Objective UI Rendering ---")
	var om: Node = root.get_node_or_null("ObjectiveManager")
	var am: Node = root.get_node_or_null("AreaManager")
	if not om or not am:
		return

	om.reset()
	am.reset()

	var ui_scene: PackedScene = load("res://scenes/ui/ObjectiveUI.tscn")
	assert_true(ui_scene != null, "ObjectiveUI.tscn loads cleanly")
	var ui = ui_scene.instantiate()
	root.add_child(ui)

	var bb_label: Label = ui.get_node("Panel/BluebellProgress")
	var lv_label: Label = ui.get_node("Panel/LavenderProgress")
	var woods_label: Label = ui.get_node("Panel/WoodsStatus")
	var hint_label: Label = ui.get_node("Panel/HintLabel")

	assert_true(bb_label != null and bb_label.text.contains("0/3"), "UI shows Bluebell: 0/3 initially")
	assert_true(lv_label != null and lv_label.text.contains("0/3"), "UI shows Lavender: 0/3 initially")
	assert_true(woods_label != null and woods_label.text.contains("Locked"), "UI shows Woods: Locked initially")

	# Update progress
	om.record_flower_collected("Bluebell", 3)
	om.record_flower_collected("Lavender", 3)
	assert_true(bb_label.text.contains("3/3"), "UI updates to Bluebell: 3/3")
	assert_true(lv_label.text.contains("3/3"), "UI updates to Lavender: 3/3")

	root.get_node("CoinManager").add_coins(100)
	am.unlock_area("whispering_woods")
	assert_true(woods_label.text.contains("Unlocked"), "UI shows Woods: Unlocked after unlocking")
	assert_true(hint_label.text.contains("Return to Flower Shop"), "UI hint prompts return to Flower Shop counter")

	ui.queue_free()


func test_game_completed_ui_and_reset() -> void:
	print("\n--- 5. Testing Game Completed UI & Reset ---")
	var om: Node = root.get_node_or_null("ObjectiveManager")
	var inv: Node = root.get_node_or_null("Inventory")
	var cm: Node = root.get_node_or_null("CoinManager")
	var am: Node = root.get_node_or_null("AreaManager")

	var comp_scene: PackedScene = load("res://scenes/ui/GameCompletedUI.tscn")
	assert_true(comp_scene != null, "GameCompletedUI.tscn loads cleanly")
	var comp_ui = comp_scene.instantiate()
	root.add_child(comp_ui)

	assert_true(comp_ui.visible == false, "GameCompletedUI starts hidden")

	var stats := {
		"bluebells": 3,
		"lavender": 3,
		"total_flowers": 10,
		"total_coins": 150,
		"is_completed": true,
	}
	comp_ui.open(stats)
	assert_true(comp_ui.visible == true, "GameCompletedUI opens and becomes visible")

	var stats_label: Label = comp_ui.get_node("Panel/StatsLabel")
	assert_true(stats_label != null, "StatsLabel exists on ending screen")
	assert_true(stats_label.text.contains("Bluebells Gathered: 3"), "Stats display shows 3 Bluebells")
	assert_true(stats_label.text.contains("Lavender Gathered: 3"), "Stats display shows 3 Lavender")
	assert_true(stats_label.text.contains("Total Coins Earned: 150"), "Stats display shows 150 Coins")

	# Test Play Again button reset
	comp_ui._on_play_again_pressed()
	assert_true(comp_ui.visible == false, "GameCompletedUI hides after Play Again")
	assert_true(om.bluebells_collected == 0, "ObjectiveManager reset to 0 after Play Again")
	assert_true(om.is_collection_completed == false, "ObjectiveManager completed state reset after Play Again")
	assert_true(inv.get_count("Bluebell") == 0, "Inventory reset after Play Again")
	assert_true(cm.get_coins() == 0, "CoinManager reset after Play Again")
	assert_true(am.is_unlocked("whispering_woods") == false, "AreaManager reset (Woods locked) after Play Again")

	comp_ui.queue_free()


func test_scene_integrations() -> void:
	print("\n--- 6. Testing Scene Integrations ---")
	var main_scene: PackedScene = load("res://scenes/main/Main.tscn")
	assert_true(main_scene != null, "Main.tscn loads cleanly")
	var main_instance = main_scene.instantiate()
	assert_true(main_instance.has_node("ObjectiveUI"), "Main.tscn contains ObjectiveUI")
	assert_true(main_instance.has_node("GameCompletedUI"), "Main.tscn contains GameCompletedUI")
	main_instance.queue_free()

	var shop_scene: PackedScene = load("res://scenes/shop/FlowerShop.tscn")
	assert_true(shop_scene != null, "FlowerShop.tscn loads cleanly")
	var shop_instance = shop_scene.instantiate()
	assert_true(shop_instance.has_node("ObjectiveUI"), "FlowerShop.tscn contains ObjectiveUI")
	assert_true(shop_instance.has_node("GameCompletedUI"), "FlowerShop.tscn contains GameCompletedUI")
	var counter = shop_instance.get_node_or_null("CashierCounter/CounterTrigger")
	assert_true(counter != null, "FlowerShop has CounterTrigger Area2D")
	if counter:
		assert_true(counter.get("game_completed_ui") != null, "CounterTrigger is linked to GameCompletedUI")
	shop_instance.queue_free()

	var woods_scene: PackedScene = load("res://scenes/areas/WhisperingWoods.tscn")
	assert_true(woods_scene != null, "WhisperingWoods.tscn loads cleanly")
	var woods_instance = woods_scene.instantiate()
	assert_true(woods_instance.has_node("ObjectiveUI"), "WhisperingWoods.tscn contains ObjectiveUI")
	assert_true(woods_instance.has_node("GameCompletedUI"), "WhisperingWoods.tscn contains GameCompletedUI")
	woods_instance.queue_free()
