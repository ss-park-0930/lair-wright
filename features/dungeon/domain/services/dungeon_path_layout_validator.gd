class_name DungeonPathLayoutValidator
extends RefCounted

const ERROR_PLACEMENT_OUT_OF_BOUNDS := &"path_placement_out_of_bounds"
const ERROR_PLACEMENT_DUPLICATED := &"path_placement_duplicated"
const ERROR_ENDPOINT_INVALID := &"path_endpoint_invalid"
const ERROR_CONNECTION_DANGLING := &"path_connection_dangling"
const ERROR_ENTRANCE_DISCONNECTED := &"path_entrance_disconnected"
const ERROR_HERO_GUARD_UNREACHABLE := &"path_hero_guard_unreachable"
const ERROR_NEST_BYPASSES_HERO := &"path_nest_bypasses_hero"


func validate(layout: DungeonPathLayoutState) -> DungeonPathLayoutValidationResult:
	var structural_result := validate_structure(layout)
	if layout == null:
		return structural_result
	var errors := structural_result.get_errors()
	var invalid_positions := structural_result.get_invalid_positions()
	_validate_required_paths(layout, layout.get_placements(), errors, invalid_positions)
	return DungeonPathLayoutValidationResult.new(errors, invalid_positions)


## Validates path-piece geometry without assuming that rooms cannot bridge path components.
func validate_structure(layout: DungeonPathLayoutState) -> DungeonPathLayoutValidationResult:
	var errors: Array[StringName] = []
	var invalid_positions: Array[Vector2i] = []
	if layout == null:
		errors.append(ERROR_ENDPOINT_INVALID)
		return DungeonPathLayoutValidationResult.new(errors, invalid_positions)

	var placements := layout.get_placements()
	_validate_placements(layout, placements, errors, invalid_positions)
	_validate_endpoints(layout, errors, invalid_positions)
	_validate_connections(layout, placements, errors, invalid_positions)
	return DungeonPathLayoutValidationResult.new(errors, invalid_positions)


func _validate_placements(
	layout: DungeonPathLayoutState,
	placements: Array[PathPiecePlacementState],
	errors: Array[StringName],
	invalid_positions: Array[Vector2i]
) -> void:
	var occupied: Array[Vector2i] = []
	for placement in placements:
		var position := placement.get_grid_position()
		if not _is_in_grid(position, layout.get_grid_size()):
			_append_error(errors, ERROR_PLACEMENT_OUT_OF_BOUNDS)
			_append_position(invalid_positions, position)
		if position in occupied:
			_append_error(errors, ERROR_PLACEMENT_DUPLICATED)
			_append_position(invalid_positions, position)
		occupied.append(position)


func _validate_endpoints(
	layout: DungeonPathLayoutState,
	errors: Array[StringName],
	invalid_positions: Array[Vector2i]
) -> void:
	var endpoints := layout.get_entrance_positions()
	endpoints.append(layout.get_hero_guard_position())
	endpoints.append(layout.get_nest_position())
	for position in endpoints:
		var placement := layout.get_placement_at(position)
		if placement == null or placement.get_definition().is_blocker():
			_append_error(errors, ERROR_ENDPOINT_INVALID)
			_append_position(invalid_positions, position)


func _validate_connections(
	layout: DungeonPathLayoutState,
	placements: Array[PathPiecePlacementState],
	errors: Array[StringName],
	invalid_positions: Array[Vector2i]
) -> void:
	for placement in placements:
		var definition := placement.get_definition()
		if definition.is_blocker():
			continue
		var position := placement.get_grid_position()
		for direction in definition.get_connections():
			var neighbor_position := position + PathDirection.get_offset(direction)
			var neighbor := layout.get_placement_at(neighbor_position)
			if neighbor != null and neighbor.get_definition().has_connection(PathDirection.get_opposite(direction)):
				continue
			if layout.is_terminal_port_allowed(position, direction):
				continue
			if _is_external_endpoint_connection(layout, position, neighbor_position):
				continue
			_append_error(errors, ERROR_CONNECTION_DANGLING)
			_append_position(invalid_positions, position)
			_append_position(invalid_positions, neighbor_position)


func _validate_required_paths(
	layout: DungeonPathLayoutState,
	placements: Array[PathPiecePlacementState],
	errors: Array[StringName],
	invalid_positions: Array[Vector2i]
) -> void:
	var guard := layout.get_hero_guard_position()
	var nest := layout.get_nest_position()
	for entrance in layout.get_entrance_positions():
		if not _has_path(entrance, nest, Vector2i(-1, -1), placements):
			_append_error(errors, ERROR_ENTRANCE_DISCONNECTED)
			_append_position(invalid_positions, entrance)
		if not _has_path(entrance, guard, Vector2i(-1, -1), placements):
			_append_error(errors, ERROR_HERO_GUARD_UNREACHABLE)
			_append_position(invalid_positions, guard)
		if _has_path(entrance, nest, guard, placements):
			_append_error(errors, ERROR_NEST_BYPASSES_HERO)
			_append_position(invalid_positions, guard)


func _has_path(
	start: Vector2i,
	target: Vector2i,
	excluded: Vector2i,
	placements: Array[PathPiecePlacementState]
) -> bool:
	if start == excluded or target == excluded:
		return false
	var start_index := _find_placement_index(start, placements)
	var target_index := _find_placement_index(target, placements)
	if start_index < 0 or target_index < 0:
		return false
	var visited := PackedByteArray()
	visited.resize(placements.size())
	var queue := PackedInt32Array([start_index])
	visited[start_index] = 1
	var cursor := 0
	while cursor < queue.size():
		var current_index := queue[cursor]
		cursor += 1
		if current_index == target_index:
			return true
		var current := placements[current_index]
		if current.get_definition().is_blocker():
			continue
		for direction in current.get_definition().get_connections():
			var neighbor_position := current.get_grid_position() + PathDirection.get_offset(direction)
			if neighbor_position == excluded:
				continue
			var neighbor_index := _find_placement_index(neighbor_position, placements)
			if neighbor_index < 0 or visited[neighbor_index] == 1:
				continue
			var neighbor := placements[neighbor_index]
			if neighbor.get_definition().has_connection(PathDirection.get_opposite(direction)):
				visited[neighbor_index] = 1
				queue.append(neighbor_index)
	return false


func _find_placement_index(position: Vector2i, placements: Array[PathPiecePlacementState]) -> int:
	for index in range(placements.size()):
		if placements[index].get_grid_position() == position:
			return index
	return -1


func _is_external_endpoint_connection(
	layout: DungeonPathLayoutState,
	position: Vector2i,
	neighbor_position: Vector2i
) -> bool:
	if _is_in_grid(neighbor_position, layout.get_grid_size()):
		return false
	return position in layout.get_entrance_positions() or position == layout.get_nest_position()


func _is_in_grid(position: Vector2i, grid_size: Vector2i) -> bool:
	return position.x >= 0 and position.y >= 0 \
		and position.x < grid_size.x and position.y < grid_size.y


func _append_error(errors: Array[StringName], error_code: StringName) -> void:
	if error_code not in errors:
		errors.append(error_code)


func _append_position(positions: Array[Vector2i], position: Vector2i) -> void:
	if position not in positions:
		positions.append(position)
