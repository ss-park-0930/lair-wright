class_name DungeonObjectiveRoomFootprint
extends RefCounted

## Hero-guard and nest objectives occupy the same square footprint as a
## three-unit authored room while retaining their terminal graph semantics.
const CAPACITY := 3


static func is_objective_kind(kind: DungeonMapGraphNodeKind.Value) -> bool:
	return kind in [
		DungeonMapGraphNodeKind.Value.HERO_GUARD,
		DungeonMapGraphNodeKind.Value.NEST,
	]


static func get_anchor_subcell(marker_position: Vector2i) -> Vector2i:
	var side := RoomFootprint.get_side_in_subcells(CAPACITY)
	var marker_center := (
		marker_position * RoomFootprint.SUBCELLS_PER_MAP_CELL
		+ Vector2i.ONE
	)
	return marker_center - Vector2i.ONE * (side / 2)


static func get_subcell_rect(marker_position: Vector2i) -> Rect2i:
	return RoomFootprint.get_subcell_rect(
		get_anchor_subcell(marker_position),
		CAPACITY
	)


static func get_map_rect(marker_position: Vector2i) -> Rect2:
	var subcell_rect := get_subcell_rect(marker_position)
	return Rect2(
		Vector2(subcell_rect.position) / float(RoomFootprint.SUBCELLS_PER_MAP_CELL),
		Vector2(subcell_rect.size) / float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
	)


static func is_inside_map(
	marker_position: Vector2i,
	map_size: Vector2i
) -> bool:
	return RoomFootprint.is_inside_map(
		get_anchor_subcell(marker_position),
		CAPACITY,
		map_size
	)
