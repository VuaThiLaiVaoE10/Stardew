extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_test_save_round_trip")

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS|%s" % label)
	else:
		push_error("FAIL|%s" % label)
		failures += 1

func _test_save_round_trip() -> void:
	var save_path := "user://copilot_save_smoke_%d.tres" % Time.get_ticks_usec()
	var scene_manager := root.get_node("SceneManager")
	_check(scene_manager.load_main_scene(), "Main gameplay scene loads for save test")
	await process_frame

	var player: Node = root.get_node("MainScene/Player")
	var time_system := root.get_node("TimeSystem")
	var save_manager := root.get_node("SaveManager")
	var inventory: Variant = player.get("bag_system")
	var bag_ui: Node = root.get_node("MainScene/MainCanvasLayer/UIManager/BagUi")
	var farm_marker := Node2D.new()
	farm_marker.name = "SaveSmokeMarker"
	root.get_node("MainScene/Levels/Farm/Crops").add_child(farm_marker)
	await scene_manager.change_level("MyHouse", "", true)

	time_system.reset_time()
	player.global_position = Vector2(2200, 500)
	var saved_time: float = time_system.time
	var saved_position: Vector2 = player.global_position
	var save_succeeded: bool = save_manager._save(save_path)

	time_system.time += 1.0
	player.global_position = Vector2(300, 300)
	var load_succeeded: bool = await save_manager._load(save_path)
	_check(save_succeeded and load_succeeded, "Save data round-trips through SaveManager")
	_check(is_equal_approx(time_system.time, saved_time), "Saved game clock is restored")
	_check(player.global_position == saved_position, "Saved player position is restored")
	_check(player.get("bag_system") == inventory and bag_ui.get("bag_system") == inventory, "Loading preserves live inventory UI references")
	await scene_manager.change_level("Farm", "MyHouse", true)
	_check(
		root.get_node_or_null("MainScene/Levels/Farm/Crops/SaveSmokeMarker") != null,
		"Farm state persists across scene changes and save reload"
	)

	if FileAccess.file_exists(save_path):
		var remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		_check(remove_error == OK, "Temporary save file is removed")
	quit(1 if failures > 0 else 0)
