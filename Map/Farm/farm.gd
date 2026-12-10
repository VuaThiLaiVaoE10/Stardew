extends Node2D
class_name Farm

const RESOURCE_LAYERS := {
	"Trees": {"size": Vector2(50, 100), "offset": Vector2(0, -41)},
	"Rocks": {"size": Vector2(17, 17), "offset": Vector2.ZERO},
	"InteractiveGrass": {"size": Vector2(25, 31), "offset": Vector2.ZERO},
}
const BLOCKING_LAYERS := ["Fence", "Buildings", "WaterSoil", "HoeSoil", "Hill"]

@export var bg_music1:AudioStream

func _ready() -> void:
	_relocate_overlapping_resources()
	AudioManager.play_music(bg_music1)

func _relocate_overlapping_resources() -> void:
	var ground := get_node_or_null("Ground") as TileMapLayer
	var map_size := get_node_or_null("MapSize") as Marker2D
	if ground == null or map_size == null:
		push_error("Farm resource spacing requires Ground and MapSize.")
		return

	var tile_size := Vector2(ground.tile_set.tile_size)
	var max_cell := Vector2i(map_size.position / tile_size)
	var blockers: Dictionary = {}
	for layer_name in BLOCKING_LAYERS:
		var layer := get_node_or_null(layer_name) as TileMapLayer
		if layer == null:
			continue
		for cell in layer.get_used_cells():
			_reserve_resource_rect(_cell_rect(layer, cell, tile_size), blockers, tile_size)

	for path in [
		"SpawnPos/MyHouse", "SpawnPos/Town",
		"ChangeAreas/ToHouse", "ChangeAreas/ToTown",
		"Boxes/Box", "Boxes/Box2",
	]:
		var marker := get_node_or_null(path) as Node2D
		if marker != null:
			var radius := 48.0 if path.begins_with("ChangeAreas") else 40.0
			_reserve_resource_rect(
				Rect2(marker.global_position - Vector2.ONE * radius, Vector2.ONE * radius * 2.0),
				blockers,
				tile_size
			)

	var occupied: Dictionary = {}
	for layer_name in RESOURCE_LAYERS:
		var layer := get_node_or_null(layer_name) as TileMapLayer
		if layer == null:
			continue
		var footprint: Dictionary = RESOURCE_LAYERS[layer_name]
		var entries: Array[Dictionary] = []
		for cell in layer.get_used_cells():
			entries.append({
				"cell": cell,
				"source": layer.get_cell_source_id(cell),
				"atlas": layer.get_cell_atlas_coords(cell),
				"alternative": layer.get_cell_alternative_tile(cell),
			})

		var placements: Array[Dictionary] = []
		for entry in entries:
			var destination := _find_clear_resource_cell(
				layer,
				entry["cell"],
				footprint,
				occupied,
				blockers,
				ground,
				max_cell,
				tile_size
			)
			if destination.x < 0:
				push_error("Could not place %s resource marker from cell %s without overlap." % [layer_name, entry["cell"]])
				return
			var rect := _resource_rect(layer, destination, footprint, tile_size)
			_reserve_resource_rect(rect, occupied, tile_size)
			placements.append({
				"cell": destination,
				"source": entry["source"],
				"atlas": entry["atlas"],
				"alternative": entry["alternative"],
			})

		layer.clear()
		for placement in placements:
			layer.set_cell(
				placement["cell"],
				placement["source"],
				placement["atlas"],
				placement["alternative"]
			)

func _find_clear_resource_cell(
	layer: TileMapLayer,
	origin: Vector2i,
	footprint: Dictionary,
	occupied: Dictionary,
	blockers: Dictionary,
	ground: TileMapLayer,
	max_cell: Vector2i,
	tile_size: Vector2
) -> Vector2i:
	var max_radius := max_cell.x + max_cell.y
	for radius in range(max_radius + 1):
		for dx in range(-radius, radius + 1):
			var dy := radius - absi(dx)
			var y_offsets := [0] if dy == 0 else [-dy, dy]
			for y_offset in y_offsets:
				var cell := origin + Vector2i(dx, y_offset)
				if cell.x < 0 or cell.y < 0 or cell.x >= max_cell.x or cell.y >= max_cell.y:
					continue
				if ground.get_cell_source_id(cell) == -1:
					continue
				var rect := _resource_rect(layer, cell, footprint, tile_size)
				if not _rect_fits_map(rect, map_size_rect(max_cell, tile_size)):
					continue
				if _rect_hits_occupied(rect, blockers, tile_size) or _rect_hits_occupied(rect, occupied, tile_size):
					continue
				return cell
	return Vector2i(-1, -1)

func _resource_rect(layer: TileMapLayer, cell: Vector2i, footprint: Dictionary, tile_size: Vector2) -> Rect2:
	var offset: Vector2 = footprint["offset"]
	var size: Vector2 = footprint["size"]
	var center: Vector2 = layer.to_global(layer.map_to_local(cell)) + offset
	return Rect2(center - size / 2.0, size)

func _cell_rect(layer: TileMapLayer, cell: Vector2i, tile_size: Vector2) -> Rect2:
	var center := layer.to_global(layer.map_to_local(cell))
	return Rect2(center - tile_size / 2.0, tile_size)

func _rect_fits_map(rect: Rect2, bounds: Rect2) -> bool:
	return rect.position.x >= bounds.position.x \
		and rect.position.y >= bounds.position.y \
		and rect.end.x <= bounds.end.x \
		and rect.end.y <= bounds.end.y

func _rect_hits_occupied(rect: Rect2, occupied: Dictionary, tile_size: Vector2) -> bool:
	var min_cell := Vector2i(floori(rect.position.x / tile_size.x), floori(rect.position.y / tile_size.y))
	var max_cell := Vector2i(floori((rect.end.x - 0.001) / tile_size.x), floori((rect.end.y - 0.001) / tile_size.y))
	for x in range(min_cell.x, max_cell.x + 1):
		for y in range(min_cell.y, max_cell.y + 1):
			var bucket: Array = occupied.get(Vector2i(x, y), [])
			for other in bucket:
				if rect.intersects(other, true):
					return true
	return false

func _reserve_resource_rect(rect: Rect2, occupied: Dictionary, tile_size: Vector2) -> void:
	var min_cell := Vector2i(floori(rect.position.x / tile_size.x), floori(rect.position.y / tile_size.y))
	var max_cell := Vector2i(floori((rect.end.x - 0.001) / tile_size.x), floori((rect.end.y - 0.001) / tile_size.y))
	for x in range(min_cell.x, max_cell.x + 1):
		for y in range(min_cell.y, max_cell.y + 1):
			var cell := Vector2i(x, y)
			if not occupied.has(cell):
				occupied[cell] = []
			occupied[cell].append(rect)

func map_size_rect(max_cell: Vector2i, tile_size: Vector2) -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(max_cell) * tile_size)
