class_name DungeonPathLayoutState
extends RefCounted

var _grid_size: Vector2i
var _placements: Array[PathPiecePlacementState]
var _entrance_positions: Array[Vector2i]
var _hero_guard_position: Vector2i
var _nest_position: Vector2i
var _allowed_terminal_ports: Array[Vector3i]


func _init(
	grid_size: Vector2i,
	placements: Array[PathPiecePlacementState],
	entrance_positions: Array[Vector2i],
	hero_guard_position: Vector2i,
	nest_position: Vector2i,
	allowed_terminal_ports: Array[Vector3i] = []
) -> void:
	assert(grid_size.x > 1 and grid_size.y > 1, "path layout grid must be at least 2 by 2")
	assert(not entrance_positions.is_empty(), "path layout requires an entrance")
	_grid_size = grid_size
	_placements = placements.duplicate()
	_entrance_positions = entrance_positions.duplicate()
	_hero_guard_position = hero_guard_position
	_nest_position = nest_position
	_allowed_terminal_ports = allowed_terminal_ports.duplicate()


func get_grid_size() -> Vector2i:
	return _grid_size


func get_placements() -> Array[PathPiecePlacementState]:
	return _placements.duplicate()


func get_entrance_positions() -> Array[Vector2i]:
	return _entrance_positions.duplicate()


func get_hero_guard_position() -> Vector2i:
	return _hero_guard_position


func get_nest_position() -> Vector2i:
	return _nest_position


func is_terminal_port_allowed(grid_position: Vector2i, direction: int) -> bool:
	return Vector3i(grid_position.x, grid_position.y, direction) in _allowed_terminal_ports


func get_placement_at(grid_position: Vector2i) -> PathPiecePlacementState:
	for placement in _placements:
		if placement.get_grid_position() == grid_position:
			return placement
	return null


func replace_piece(grid_position: Vector2i, definition: PathPieceDefinition) -> void:
	var placement := get_placement_at(grid_position)
	assert(placement != null, "path piece placement does not exist")
	placement.replace_definition(definition)
