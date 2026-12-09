extends SceneTree

const MAP_WIDTH := 173
const MAP_HEIGHT := 103
const MAP_SIZE := Vector2(2768, 1648)
const RESOURCE_COUNTS := {
	"Trees": 31,
	"Rocks": 34,
	"InteractiveGrass": 429,
}

var failures := 0

func _initialize() -> void:
	call_deferred("_audit_farm")

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS|%s" % label)
	else:
		push_error("FAIL|%s" % label)
		failures += 1

func _is_clear(space: PhysicsDirectSpaceState2D, shape: Shape2D, collision_mask: int, point: Vector2, excluded_bodies: Array[RID]) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0, point)
	query.collision_mask = collision_mask
	query.exclude = excluded_bodies
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return space.intersect_shape(query, 8).is_empty()

func _path_is_clear(space: PhysicsDirectSpaceState2D, shape: Shape2D, collision_mask: int, start: Vector2, end: Vector2, excluded_bodies: Array[RID]) -> bool:
	var steps := int(ceil(start.distance_to(end) / 8.0))
	for step in range(steps + 1):
		var point := start.lerp(end, float(step) / maxf(steps, 1))
		if not _is_clear(space, shape, collision_mask, point, excluded_bodies):
			return false
	return true

func _audit_farm() -> void:
	var main_scene := (load("res://Main/MainScene.tscn") as PackedScene).instantiate() as Node2D
	root.add_child(main_scene)
	root.get_node("SceneManager").level_changed.emit()
	await process_frame
	await physics_frame

	var farm := main_scene.get_node("Levels/Farm") as Node2D
	var map_size := farm.get_node("MapSize") as Marker2D
	_check(map_size.position == MAP_SIZE, "MapSize matches 173x103 tile bounds")

	var resource_counts := {}
	var resource_cells: Array[Vector2] = []
	var cells_in_bounds := true
	for node in farm.get_children():
		if not node is TileMapLayer:
			continue
		var layer := node as TileMapLayer
		for cell in layer.get_used_cells():
			if cell.x < 0 or cell.x >= MAP_WIDTH or cell.y < 0 or cell.y >= MAP_HEIGHT:
				cells_in_bounds = false
			if layer.name not in RESOURCE_COUNTS:
				continue
			var source := layer.tile_set.get_source(layer.get_cell_source_id(cell))
			if source is TileSetScenesCollectionSource:
				resource_counts[layer.name] = resource_counts.get(layer.name, 0) + 1
				resource_cells.append(layer.to_global(layer.map_to_local(cell)))
	_check(cells_in_bounds, "All tilemap cells stay inside the resized map")
	_check(resource_counts == RESOURCE_COUNTS, "All 31 trees, 34 rocks, and 429 grass resource markers are retained")

	var player := main_scene.get_node("Player") as CharacterBody2D
	var camera := player.get_node("PlayerCamera") as Camera2D
	_check(camera.limit_right == MAP_SIZE.x and camera.limit_bottom == MAP_SIZE.y, "Camera limits match resized farm")
	var player_shape := player.get_node("CollisionShape2D").shape as Shape2D
	var physics_space := player.get_world_2d().direct_space_state
	var excluded_bodies: Array[RID] = [player.get_rid()]

	var inaccessible_resources: Array[Vector2] = []
	for resource_position in resource_cells:
		var has_clear_approach := false
		for distance in [16.0, 24.0, 32.0]:
			for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				if _is_clear(
					physics_space,
					player_shape,
					player.collision_mask,
					resource_position + direction * distance,
					excluded_bodies
				):
					has_clear_approach = true
					break
			if has_clear_approach:
				break
		if not has_clear_approach:
			inaccessible_resources.append(resource_position)
	_check(
		inaccessible_resources.is_empty(),
		"All resource markers have walkable approaches (%d inaccessible)" % inaccessible_resources.size()
	)

	var town_area := farm.get_node("ChangeAreas/ToTown") as Area2D
	var town_shape := town_area.get_node("CollisionShape2D") as CollisionShape2D
	var house_area := farm.get_node("ChangeAreas/ToHouse") as Area2D
	var house_shape := house_area.get_node("CollisionShape2D") as CollisionShape2D
	var house_spawn := (farm.get_node("SpawnPos/MyHouse") as Marker2D).global_position
	var town_spawn := (farm.get_node("SpawnPos/Town") as Marker2D).global_position
	var house_exit := house_area.global_position + house_shape.position
	var town_exit := town_area.global_position + town_shape.position
	_check(
		house_exit.x >= 0 and house_exit.x < MAP_SIZE.x and house_exit.y >= 0 and house_exit.y < MAP_SIZE.y,
		"House exit stays inside the resized farm"
	)
	_check(
		town_exit.x >= 0 and town_exit.x + (town_shape.shape as RectangleShape2D).size.x / 2 <= MAP_SIZE.x,
		"Town exit stays inside the resized farm"
	)
	_check(_path_is_clear(physics_space, player_shape, player.collision_mask, player.global_position, house_exit, excluded_bodies), "Player start to house exit is walkable")
	_check(_path_is_clear(physics_space, player_shape, player.collision_mask, house_spawn, house_exit, excluded_bodies), "House spawn to exit is walkable")
	_check(_path_is_clear(physics_space, player_shape, player.collision_mask, town_spawn, town_exit, excluded_bodies), "Town spawn to exit is walkable")

	quit(1 if failures > 0 else 0)
