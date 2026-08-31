class_name EntranceBoundaryPolicy
extends RefCounted


## Entrances are authored only on the outermost map cells.
static func is_on_boundary(position: Vector2i, map_size: Vector2i) -> bool:
	if map_size.x <= 0 or map_size.y <= 0:
		return false
	return position.x >= 0 and position.y >= 0 \
		and position.x < map_size.x and position.y < map_size.y \
		and (position.x == 0 or position.y == 0 \
			or position.x == map_size.x - 1 or position.y == map_size.y - 1)


## Resolves the cardinal map edge that opens to the exterior. At a corner,
## prefer the edge most directly opposite the entrance's inward connection.
static func get_outward_direction(
	position: Vector2i,
	map_size: Vector2i,
	connection_direction: int
) -> int:
	if not is_on_boundary(position, map_size):
		return 0
	var outward_candidates := PackedInt32Array()
	if position.y == 0:
		outward_candidates.append(PathDirection.Value.NORTH)
	if position.x == map_size.x - 1:
		outward_candidates.append(PathDirection.Value.EAST)
	if position.y == map_size.y - 1:
		outward_candidates.append(PathDirection.Value.SOUTH)
	if position.x == 0:
		outward_candidates.append(PathDirection.Value.WEST)
	if outward_candidates.size() == 1 or not PathDirection.is_valid(connection_direction):
		return outward_candidates[0]
	var inward := Vector2(PathDirection.get_offset(connection_direction)).normalized()
	var best_direction := outward_candidates[0]
	var best_alignment := -INF
	for candidate in outward_candidates:
		var outward := Vector2(PathDirection.get_offset(candidate))
		var alignment := outward.dot(-inward)
		if alignment > best_alignment:
			best_alignment = alignment
			best_direction = candidate
	return best_direction
