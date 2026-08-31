class_name DungeonExcavationGeometry
extends RefCounted

var _map_size_in_cells: Vector2i
var _segments: Array[DungeonExcavationSegment] = []
var _boundary_openings: Array[DungeonExcavationSegment] = []
var _rooms: Array[Rect2] = []


func _init(map_size_in_cells: Vector2i = Vector2i.ZERO) -> void:
	_map_size_in_cells = map_size_in_cells


func add_segment(start: Vector2, end: Vector2, width_in_cells: float) -> void:
	if start.is_equal_approx(end):
		return
	_segments.append(DungeonExcavationSegment.new(start, end, width_in_cells))


## Adds an excavation segment whose clipped map-edge pixels identify a portal.
func add_boundary_opening(start: Vector2, end: Vector2, width_in_cells: float) -> void:
	if start.is_equal_approx(end):
		return
	_boundary_openings.append(DungeonExcavationSegment.new(start, end, width_in_cells))


func add_room(room_rect_in_cells: Rect2) -> void:
	if room_rect_in_cells.size.x <= 0.0 or room_rect_in_cells.size.y <= 0.0:
		return
	_rooms.append(room_rect_in_cells)


func get_map_size_in_cells() -> Vector2i:
	return _map_size_in_cells


func get_segments() -> Array[DungeonExcavationSegment]:
	return _segments.duplicate()


func get_boundary_openings() -> Array[DungeonExcavationSegment]:
	return _boundary_openings.duplicate()


func get_rooms() -> Array[Rect2]:
	return _rooms.duplicate()
