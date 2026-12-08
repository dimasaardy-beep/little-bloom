extends SceneTree

## Automated test suite for Audio & Polish Milestone.
## Validates AudioManager, BGM non-stacking, SFX pool playback, volume controls,
## visual animations, and feedback across all scenes.

const AUDIO_MANAGER_SCRIPT = preload("res://scripts/autoload/audio_manager.gd")
const SCENE_MANAGER_SCRIPT = preload("res://scripts/autoload/scene_manager.gd")
const INVENTORY_SCRIPT = preload("res://scripts/autoload/inventory.gd")
const COIN_MANAGER_SCRIPT = preload("res://scripts/autoload/coin_manager.gd")
const AREA_MANAGER_SCRIPT = preload("res://scripts/autoload/area_manager.gd")

var passed_count := 0
var failed_count := 0
var _log_file: FileAccess


func _init() -> void:
	_log_file = FileAccess.open("res://test_audio_output.txt", FileAccess.WRITE)
	call_deferred("run_all_tests")


func log_msg(msg: String) -> void:
	print(msg)
	if _log_file:
		_log_file.store_line(msg)
		_log_file.flush()


func assert_true(condition: bool, test_name: String) -> void:
	if condition:
		log_msg("[PASS] %s" % test_name)
		passed_count += 1
	else:
		log_msg("[FAIL] %s" % test_name)
		printerr("[FAIL] %s" % test_name)
		failed_count += 1


func wait_process(frames: int) -> void:
	for i in range(frames):
		await process_frame


func wait_physics(frames: int) -> void:
	for i in range(frames):
		await physics_frame


func run_all_tests() -> void:
	log_msg("==================================================")
	log_msg("RUNNING AUDIO & POLISH VALIDATION SUITE")
	log_msg("==================================================")

	# Ensure autoloads are initialized
	var am = root.get_node_or_null("AudioManager")
	var is_am_autoload = am != null
	if not am:
		am = AUDIO_MANAGER_SCRIPT.new()
		am.name = "AudioManager"
		root.add_child(am)
		await wait_process(3)

	var cm = root.get_node_or_null("CoinManager")
	var is_cm_autoload = cm != null
	if not cm:
		cm = COIN_MANAGER_SCRIPT.new()
		cm.name = "CoinManager"
		root.add_child(cm)

	var inv = root.get_node_or_null("Inventory")
	var is_inv_autoload = inv != null
	if not inv:
		inv = INVENTORY_SCRIPT.new()
		inv.name = "Inventory"
		root.add_child(inv)

	var sm = root.get_node_or_null("SceneManager")
	var is_sm_autoload = sm != null
	if not sm:
		sm = SCENE_MANAGER_SCRIPT.new()
		sm.name = "SceneManager"
		root.add_child(sm)

	var area_mgr = root.get_node_or_null("AreaManager")
	var is_area_autoload = area_mgr != null
	if not area_mgr:
		area_mgr = AREA_MANAGER_SCRIPT.new()
		area_mgr.name = "AreaManager"
		root.add_child(area_mgr)

	await wait_process(5)

	# Run test groups
	test_sfx_streams(am)
	test_bgm_streams(am)
	test_bgm_transitions_and_non_stacking(am)
	test_volume_controls(am)
	test_sfx_playback(am)
	test_scene_manager_transitions(sm, am)
	test_visual_feedback_and_animations(inv, cm)

	# Cleanup if added locally
	if not is_am_autoload:
		am.queue_free()
	if not is_cm_autoload:
		cm.queue_free()
	if not is_inv_autoload:
		inv.queue_free()
	if not is_sm_autoload:
		sm.queue_free()
	if not is_area_autoload:
		area_mgr.queue_free()

	log_msg("==================================================")
	log_msg("RESULTS: %d PASSED, %d FAILED" % [passed_count, failed_count])
	log_msg("==================================================")

	if failed_count == 0:
		log_msg("ALL AUDIO & POLISH TESTS PASSED SUCCESSFULLY!")
		quit(0)
	else:
		printerr("SOME AUDIO & POLISH TESTS FAILED!")
		quit(1)


func test_sfx_streams(am) -> void:
	log_msg("\n--- Test Group 1: SFX Streams Verification ---")
	var required_sfx := [
		"collect_flower",
		"open_inventory",
		"close_inventory",
		"open_shop",
		"close_shop",
		"sell_flower",
		"coin_gain",
		"unlock_area",
		"door",
		"button_click",
		"button_hover"
	]

	for sfx_name in required_sfx:
		var stream = am.get_sfx_stream(sfx_name)
		assert_true(stream != null, "SFX stream '%s' is loaded and valid" % sfx_name)


func test_bgm_streams(am) -> void:
	log_msg("\n--- Test Group 2: BGM Streams Verification ---")
	var required_bgm := ["sunny_meadow", "whispering_woods", "flower_shop"]

	for bgm_name in required_bgm:
		var stream = am.get_music_stream(bgm_name)
		assert_true(stream != null, "BGM stream '%s' is loaded and valid" % bgm_name)


func test_bgm_transitions_and_non_stacking(am) -> void:
	log_msg("\n--- Test Group 3: Music Playback & Non-Stacking Guarantee ---")
	am.stop_music(0.0)
	assert_true(am.get_current_track() == "", "Music is stopped")

	# Play Sunny Meadow BGM
	am.play_music("sunny_meadow", 0.1)
	await wait_process(8)
	assert_true(am.get_current_track() == "sunny_meadow", "Current track is 'sunny_meadow'")
	assert_true(am._active_music_player.playing, "Active music player is playing")

	# Call play_music with the SAME track again -> must NOT stack or change active player
	var active_before = am._active_music_player
	am.play_music("sunny_meadow", 0.1)
	await wait_process(5)
	assert_true(am.get_current_track() == "sunny_meadow", "Track remains 'sunny_meadow' on re-invocation")
	assert_true(am._active_music_player == active_before, "Active player did not change (non-stacking guarantee passed)")

	# Switch track to Whispering Woods
	am.play_music("whispering_woods", 0.1)
	await wait_process(8)
	assert_true(am.get_current_track() == "whispering_woods", "Current track smoothly switched to 'whispering_woods'")
	assert_true(am._active_music_player.playing, "Active music player is playing 'whispering_woods'")

	# Switch track to Flower Shop
	am.play_music("flower_shop", 0.1)
	await wait_process(8)
	assert_true(am.get_current_track() == "flower_shop", "Current track smoothly switched to 'flower_shop'")

	am.stop_music(0.0)
	assert_true(am.get_current_track() == "", "Music stopped cleanly")


func test_volume_controls(am) -> void:
	log_msg("\n--- Test Group 4: Volume & Mute Controls ---")
	am.music_volume = 0.65
	assert_true(is_equal_approx(am.music_volume, 0.65), "Music volume set to 0.65")

	am.sfx_volume = 0.75
	assert_true(is_equal_approx(am.sfx_volume, 0.75), "SFX volume set to 0.75")

	# Clamping test
	am.music_volume = 1.5
	assert_true(is_equal_approx(am.music_volume, 1.0), "Music volume clamped to max 1.0")

	am.sfx_volume = -0.5
	assert_true(is_equal_approx(am.sfx_volume, 0.0), "SFX volume clamped to min 0.0")

	# Mute test
	am.is_muted = true
	assert_true(am.is_muted, "Audio is muted")
	am.is_muted = false
	assert_true(not am.is_muted, "Audio unmuted")

	# Reset to default
	am.music_volume = 0.8
	am.sfx_volume = 0.9


func test_sfx_playback(am) -> void:
	log_msg("\n--- Test Group 5: SFX Pool Playback ---")
	assert_true(am._sfx_players.size() == 8, "SFX pool has 8 dedicated players")

	# Play multiple SFX in rapid succession
	am.play_sfx("collect_flower")
	am.play_sfx("coin_gain")
	am.play_sfx("button_click")
	await wait_process(2)

	var any_playing := false
	for p in am._sfx_players:
		if p.playing:
			any_playing = true
			break
	assert_true(any_playing, "SFX player from pool is actively playing sounds")


func test_scene_manager_transitions(sm, am) -> void:
	log_msg("\n--- Test Group 6: SceneManager Transition Overlay ---")
	assert_true(sm._overlay_layer != null, "SceneManager has transition CanvasLayer")
	assert_true(sm._overlay_rect != null, "SceneManager has ColorRect transition fade")
	assert_true(sm._overlay_rect.color.a == 0.0, "Transition overlay is fully transparent by default")


func test_visual_feedback_and_animations(inv, cm) -> void:
	log_msg("\n--- Test Group 7: Visual Feedback & UI Polish ---")
	# Test CoinHUD pop animation
	var hud_scene = preload("res://scenes/ui/CoinHUD.tscn")
	var hud = hud_scene.instantiate()
	root.add_child(hud)
	await wait_process(2)

	cm.reset(10)
	cm.add_coins(15) # Should trigger pop animation
	await wait_process(2)
	assert_true(hud.badge != null, "CoinHUD badge is present")
	assert_true(hud.get_displayed_coins() == 25, "CoinHUD updated displayed coins to 25")

	hud.queue_free()

	# Test InventoryUI open/close animations
	var inv_scene = preload("res://scenes/ui/InventoryUI.tscn")
	var inv_ui = inv_scene.instantiate()
	root.add_child(inv_ui)
	await wait_process(2)

	inv_ui.open()
	assert_true(inv_ui.is_open(), "InventoryUI opened")
	inv_ui.close()
	assert_true(not inv_ui.is_open(), "InventoryUI closed")

	inv_ui.queue_free()
