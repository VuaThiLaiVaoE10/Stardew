extends Node
## Autoload
## 从save_component获取需要存档的数据
## 然后用save_data封装数据，最后用此脚本写到硬盘中

const SAVE_PATH := "user://abc.tres"

var level_states: Dictionary = {}

func has_save(save_path: String = SAVE_PATH) -> bool:
	return ResourceLoader.exists(save_path)

func _get_save_components() -> Array[SaveComponent]:
	var save_components: Array[SaveComponent] = []
	for node in get_tree().get_nodes_in_group("SaveComponents"):
		if node is SaveComponent:
			save_components.append(node)
	return save_components

func _capture_current_level() -> Array[PackedScene]:
	var current_level: Node2D = SceneManager.get_current_level()
	var nodes: Array[PackedScene] = []
	if current_level == null:
		return nodes
	for save_component in _get_save_components():
		nodes.append_array(save_component.get_save_data())
	level_states[current_level.name] = nodes
	return nodes

func cache_current_level() -> void:
	_capture_current_level()

func restore_level(level_name: String) -> void:
	if not level_states.has(level_name):
		return
	var saved_nodes: Array[PackedScene] = []
	var stored_nodes: Variant = level_states[level_name]
	if stored_nodes is Array:
		for node in stored_nodes:
			if node is PackedScene:
				saved_nodes.append(node)
	for save_component in _get_save_components():
		save_component.set_save_data(saved_nodes)

func _save(save_path: String = SAVE_PATH) -> bool:
	var player := get_tree().get_first_node_in_group("Player") as Player
	if player == null:
		push_error("Cannot save: no player is loaded.")
		return false

	var save_data := SaveData.new()
	save_data.nodes = _capture_current_level()
	save_data.level_states = level_states.duplicate(true)

	save_data.player_inventory = player.bag_system
	save_data.game_time = TimeSystem.time
	save_data.player_position = player.global_position
	var current_level: Node2D = SceneManager.get_current_level()
	if current_level != null:
		save_data.current_level = current_level.name
	save_data.has_game_state = true
	var save_error := ResourceSaver.save(save_data, save_path)
	if save_error != OK:
		push_error("Could not save game to %s: %s" % [save_path, error_string(save_error)])
		return false
	return true

func _load(save_path: String = SAVE_PATH) -> bool:
	if not has_save(save_path):
		push_warning("No saved game exists at %s." % save_path)
		return false

	var save_data := ResourceLoader.load(save_path) as SaveData
	if save_data == null:
		push_error("Could not load saved game at %s." % save_path)
		return false
	level_states = save_data.level_states.duplicate(true)
	var saved_level := save_data.current_level
	if level_states.is_empty() and not save_data.nodes.is_empty():
		level_states[saved_level] = save_data.nodes

	var player := get_tree().get_first_node_in_group("Player") as Player
	if player == null:
		push_error("Cannot load saved game: no player is loaded.")
		return false

	if save_data.has_game_state and saved_level != "Farm":
		if not SceneManager.level_scenes.has(saved_level):
			push_error("Cannot load saved game: unknown level '%s'." % saved_level)
			return false
		await SceneManager.change_level(saved_level, "", false)
	else:
		restore_level(saved_level)

	if save_data.player_inventory != null:
		player.bag_system.items_size = save_data.player_inventory.items_size
		player.bag_system.items.clear()
		player.bag_system.items.append_array(save_data.player_inventory.items)
		player.bag_system.items.resize(player.bag_system.items_size)
		player.bag_system.item_changed.emit()
	if save_data.has_game_state:
		TimeSystem.time = save_data.game_time
		TimeSystem.current_minute = -1
		TimeSystem.current_day = -1
		TimeSystem.recalculate_time()
		player.global_position = save_data.player_position
	return true
