extends SceneTree

## Automated test suite for Little Bloom Coin System & HUD.
## Can be executed headlessly: godot -s res://scripts/tests/test_coin_system.gd

const COIN_MANAGER_SCRIPT = preload("res://scripts/autoload/coin_manager.gd")
const COIN_HUD_SCENE = preload("res://scenes/ui/CoinHUD.tscn")

var passed_count := 0
var failed_count := 0


func log_msg(msg: String) -> void:
	print(msg)


func _init() -> void:
	_initialize()


func _initialize() -> void:
	log_msg("========================================")
	log_msg("RUNNING LITTLE BLOOM COIN SYSTEM TESTS")
	log_msg("========================================")

	var manager = root.get_node_or_null("CoinManager")
	var is_autoload = manager != null
	if not manager:
		manager = COIN_MANAGER_SCRIPT.new()
		manager.name = "CoinManager"
		root.add_child(manager)

	# Run tests
	test_initial_state(manager)
	test_add_coins(manager)
	test_remove_coins(manager)
	test_negative_protection(manager)
	test_coin_hud(manager)
	test_scene_persistence(manager)

	if not is_autoload:
		manager.queue_free()
	else:
		manager.reset(0)

	log_msg("========================================")
	log_msg("RESULTS: %d PASSED, %d FAILED" % [passed_count, failed_count])
	log_msg("========================================")

	if failed_count == 0:
		log_msg("ALL TESTS PASSED SUCCESSFULLY!")
		quit(0)
	else:
		printerr("SOME TESTS FAILED!")
		quit(1)


func assert_true(condition: bool, test_name: String) -> void:
	if condition:
		log_msg("[PASS] %s" % test_name)
		passed_count += 1
	else:
		log_msg("[FAIL] %s" % test_name)
		printerr("[FAIL] %s" % test_name)
		failed_count += 1


func test_initial_state(cm) -> void:
	log_msg("\n--- Test 1: Initial State & Reset ---")
	cm.reset(0)
	assert_true(cm.get_coins() == 0, "Initial coins balance is 0")
	assert_true(cm.coins == 0, "Property getter .coins returns 0")
	cm.reset(50)
	assert_true(cm.get_coins() == 50, "Reset with initial amount sets 50")
	cm.reset(0)


func test_add_coins(cm) -> void:
	log_msg("\n--- Test 2: Add Coins ---")
	cm.reset(0)
	var signal_data := {
		"received": false,
		"delta": 0,
		"total": 0,
	}
	var callable = func(new_bal: int, change: int):
		signal_data["received"] = true
		signal_data["delta"] = change
		signal_data["total"] = new_bal

	cm.coins_changed.connect(callable)

	var new_bal = cm.add_coins(25)
	assert_true(new_bal == 25, "add_coins(25) returns 25")
	assert_true(cm.get_coins() == 25, "get_coins() is 25")
	assert_true(signal_data["received"], "coins_changed signal was emitted")
	assert_true(signal_data["delta"] == 25 and signal_data["total"] == 25, "coins_changed emitted correct delta 25 and total 25")

	# Test adding invalid amounts
	signal_data["received"] = false
	cm.add_coins(-10)
	assert_true(cm.get_coins() == 25, "Adding negative coins does not change balance")
	assert_true(not signal_data["received"], "Adding negative coins emits no signal")

	cm.add_coins(0)
	assert_true(cm.get_coins() == 25, "Adding zero coins does not change balance")

	cm.coins_changed.disconnect(callable)


func test_remove_coins(cm) -> void:
	log_msg("\n--- Test 3: Remove & Spend Coins ---")
	cm.reset(100)

	assert_true(cm.can_afford(50), "can_afford(50) is true when balance is 100")
	assert_true(cm.can_afford(100), "can_afford(100) is true when balance is 100")
	assert_true(not cm.can_afford(101), "can_afford(101) is false when balance is 100")

	var success = cm.remove_coins(30)
	assert_true(success, "remove_coins(30) succeeded")
	assert_true(cm.get_coins() == 70, "Balance is now 70")

	var spend_success = cm.spend_coins(20)
	assert_true(spend_success, "spend_coins(20) alias succeeded")
	assert_true(cm.get_coins() == 50, "Balance is now 50")


func test_negative_protection(cm) -> void:
	log_msg("\n--- Test 4: Negative Balance Protection ---")
	cm.reset(10)

	var fail_result = cm.remove_coins(20)
	assert_true(not fail_result, "remove_coins(20) returns false when balance is 10")
	assert_true(cm.get_coins() == 10, "Balance remains 10 and cannot go negative")

	var invalid_result = cm.remove_coins(-5)
	assert_true(not invalid_result, "remove_coins(-5) returns false")
	assert_true(cm.get_coins() == 10, "Balance untouched by negative deduction")

	cm.set_coins(-99)
	assert_true(cm.get_coins() == 0, "set_coins(-99) clamped to 0")


func test_coin_hud(cm) -> void:
	log_msg("\n--- Test 5: Coin HUD UI ---")
	cm.reset(42)

	var hud = COIN_HUD_SCENE.instantiate()
	root.add_child(hud)

	log_msg("DEBUG: coin_label=%s, text='%s', int=%d" % [hud.coin_label, hud.coin_label.text if hud.coin_label else "NULL", hud.get_displayed_coins()])

	assert_true(hud.get_displayed_coins() == 42, "HUD initially displays 42")

	cm.add_coins(18)
	log_msg("DEBUG after add: text='%s', int=%d" % [hud.coin_label.text if hud.coin_label else "NULL", hud.get_displayed_coins()])
	assert_true(hud.get_displayed_coins() == 60, "HUD updates to 60 on add_coins")

	cm.remove_coins(15)
	log_msg("DEBUG after remove: text='%s', int=%d" % [hud.coin_label.text if hud.coin_label else "NULL", hud.get_displayed_coins()])
	assert_true(hud.get_displayed_coins() == 45, "HUD updates to 45 on remove_coins")

	hud.queue_free()


func test_scene_persistence(cm) -> void:
	log_msg("\n--- Test 6: Persistence Across Scene Changes ---")
	cm.reset(88)

	# Simulate active Scene 1
	var scene1 = Node2D.new()
	scene1.name = "Scene1_SunnyMeadow"
	root.add_child(scene1)
	assert_true(cm.get_coins() == 88, "Coins available in Scene 1")

	# Simulate scene change (unload Scene 1, load Scene 2)
	root.remove_child(scene1)
	scene1.free()

	var scene2 = Node2D.new()
	scene2.name = "Scene2_FlowerShop"
	root.add_child(scene2)
	assert_true(cm.get_coins() == 88, "Coins persisted across scene transition into Scene 2")

	root.remove_child(scene2)
	scene2.free()
