extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_test_new_game_entry")

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS|%s" % label)
	else:
		push_error("FAIL|%s" % label)
		failures += 1

func _test_new_game_entry() -> void:
	var menu := (load("res://UI/game_start_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	menu._on_create_pressed()
	await process_frame

	var main_scene := root.get_node_or_null("MainScene")
	_check(main_scene != null, "New game opens the unified gameplay scene")
	var time_system := root.get_node("TimeSystem")
	var expected_time: float = (
		(time_system.initial_day * time_system.MINUTES_PER_DAY)
		+ (time_system.initial_hour * time_system.MINUTES_PER_HOUR)
		+ time_system.initial_minute
	) * time_system.GAME_MINUTE_DURATION
	_check(
		absf(time_system.time - expected_time) < time_system.GAME_MINUTE_DURATION,
		"New game resets the clock to its configured start"
	)
	_check(root.get_node_or_null("GameStartMenu") == null, "Start menu closes after entering gameplay")
	quit(1 if failures > 0 else 0)
