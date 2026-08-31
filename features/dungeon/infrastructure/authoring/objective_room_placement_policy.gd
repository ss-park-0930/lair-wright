class_name ObjectiveRoomPlacementPolicy
extends RefCounted


func can_place(
	document: DungeonMapGraphDocument,
	marker_position: Vector2i,
	ignored_marker_id: StringName = &""
) -> bool:
	if document == null or not DungeonObjectiveRoomFootprint.is_inside_map(
		marker_position,
		document.grid_size
	):
		return false
	var objective_rect := DungeonObjectiveRoomFootprint.get_subcell_rect(
		marker_position
	)
	if _overlaps_dedicated_facility_zone(document, objective_rect):
		return false
	for node in document.nodes:
		if node.id == ignored_marker_id:
			continue
		var occupied_rect := _get_occupied_subcell_rect(node)
		if (
			occupied_rect.size != Vector2i.ZERO
			and objective_rect.intersects(occupied_rect)
		):
			return false
	return true


func _get_occupied_subcell_rect(
	node: DungeonMapGraphNodeDocument
) -> Rect2i:
	if node.kind == DungeonMapGraphNodeKind.Value.ROOM:
		return RoomFootprint.get_subcell_rect(
			RoomFootprint.resolve_anchor_subcell(
				node.grid_position,
				node.room_subcell_position
			),
			node.room_capacity
		)
	if DungeonObjectiveRoomFootprint.is_objective_kind(node.kind):
		return DungeonObjectiveRoomFootprint.get_subcell_rect(node.grid_position)
	if node.kind == DungeonMapGraphNodeKind.Value.FACILITY:
		return Rect2i(
			node.grid_position * RoomFootprint.SUBCELLS_PER_MAP_CELL,
			Vector2i.ONE * RoomFootprint.SUBCELLS_PER_MAP_CELL
		)
	return Rect2i()


func _overlaps_dedicated_facility_zone(
	document: DungeonMapGraphDocument,
	objective_rect: Rect2i
) -> bool:
	var zone := document.dedicated_facility_zone
	if zone.size.x <= 0 or zone.size.y <= 0:
		return false
	return objective_rect.intersects(Rect2i(
		zone.position * RoomFootprint.SUBCELLS_PER_MAP_CELL,
		zone.size * RoomFootprint.SUBCELLS_PER_MAP_CELL
	))
