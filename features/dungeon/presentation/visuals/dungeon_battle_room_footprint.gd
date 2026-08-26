class_name DungeonBattleRoomFootprint
extends RefCounted

## One-unit rooms share their logical one-cell footprint with a full-width
## corridor. Battle presentation expands only their excavation silhouette so
## room identity remains readable without changing authored or combat positions.
const MINIMUM_VISUAL_SIDE_IN_CELLS := 1.5


static func create_visual_rect(
	logical_rect: Rect2,
	map_size_in_cells: Vector2i
) -> Rect2:
	if logical_rect.size.x <= 0.0 or logical_rect.size.y <= 0.0:
		return Rect2()
	var map_size := Vector2(map_size_in_cells)
	var visual_size := Vector2(
		minf(map_size.x, maxf(logical_rect.size.x, MINIMUM_VISUAL_SIDE_IN_CELLS)),
		minf(map_size.y, maxf(logical_rect.size.y, MINIMUM_VISUAL_SIDE_IN_CELLS))
	)
	var visual_position := logical_rect.get_center() - visual_size * 0.5
	visual_position.x = clampf(
		visual_position.x,
		0.0,
		maxf(0.0, map_size.x - visual_size.x)
	)
	visual_position.y = clampf(
		visual_position.y,
		0.0,
		maxf(0.0, map_size.y - visual_size.y)
	)
	return Rect2(visual_position, visual_size)
