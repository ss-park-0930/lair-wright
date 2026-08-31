class_name RoomFootprint
extends RefCounted

const SUBCELLS_PER_MAP_CELL := 2
const UNSET_SUBCELL_POSITION := Vector2i(-1, -1)


static func is_valid_capacity(capacity: int) -> bool:
	return capacity in PackedInt32Array([1, 3, 5])


static func get_side_in_subcells(capacity: int) -> int:
	match capacity:
		1:
			return 2
		3:
			return 4
		5:
			return 6
	assert(false, "room capacity is invalid")
	return 0


static func get_map_side_in_cells(capacity: int) -> float:
	return float(get_side_in_subcells(capacity)) / float(SUBCELLS_PER_MAP_CELL)


static func resolve_anchor_subcell(
	grid_position: Vector2i,
	stored_subcell_position: Vector2i
) -> Vector2i:
	if stored_subcell_position.x >= 0 and stored_subcell_position.y >= 0:
		return stored_subcell_position
	return grid_position * SUBCELLS_PER_MAP_CELL


static func is_inside_map(
	anchor_subcell: Vector2i,
	capacity: int,
	grid_size: Vector2i
) -> bool:
	var side := get_side_in_subcells(capacity)
	var subgrid_size := grid_size * SUBCELLS_PER_MAP_CELL
	return anchor_subcell.x >= 0 and anchor_subcell.y >= 0 \
		and anchor_subcell.x + side <= subgrid_size.x \
		and anchor_subcell.y + side <= subgrid_size.y


static func get_subcell_rect(anchor_subcell: Vector2i, capacity: int) -> Rect2i:
	var side := get_side_in_subcells(capacity)
	return Rect2i(anchor_subcell, Vector2i(side, side))


static func overlaps(
	first_anchor_subcell: Vector2i,
	first_capacity: int,
	second_anchor_subcell: Vector2i,
	second_capacity: int
) -> bool:
	var first_rect := get_subcell_rect(first_anchor_subcell, first_capacity)
	var second_rect := get_subcell_rect(second_anchor_subcell, second_capacity)
	return first_rect.position.x < second_rect.end.x \
		and second_rect.position.x < first_rect.end.x \
		and first_rect.position.y < second_rect.end.y \
		and second_rect.position.y < first_rect.end.y
