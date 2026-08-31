class_name RoomPlacementClearancePolicy
extends RefCounted

const MINIMUM_CLEARANCE_IN_SUBCELLS := 1.0

var _path_piece_catalog: PathPieceCatalog
var _room_path_connection_policy: RoomPathConnectionPolicy


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_path_piece_catalog = path_piece_catalog
	_room_path_connection_policy = RoomPathConnectionPolicy.new(path_piece_catalog)


func can_place(
	document: DungeonMapGraphDocument,
	room_anchor: Vector2i,
	room_capacity: int,
	ignored_room_id: StringName = &""
) -> bool:
	if not RoomFootprint.is_inside_map(room_anchor, room_capacity, document.grid_size):
		return false
	var room_rect := Rect2(RoomFootprint.get_subcell_rect(room_anchor, room_capacity))
	if _overlaps_dedicated_facility_zone(document, room_rect):
		return false
	var current_room := document.get_node_by_id(ignored_room_id) \
		if not ignored_room_id.is_empty() else null
	for node in document.nodes:
		if DungeonMapGraphNodeKind.is_room_node(node.kind) \
			and RoomFootprint.is_valid_capacity(node.room_capacity):
			if node.id == ignored_room_id:
				continue
			var existing_anchor := RoomFootprint.resolve_anchor_subcell(
				node.grid_position,
				node.room_subcell_position
			)
			var existing_rect := Rect2(
				RoomFootprint.get_subcell_rect(existing_anchor, node.room_capacity)
			)
			if _get_rect_distance(room_rect, existing_rect) < MINIMUM_CLEARANCE_IN_SUBCELLS:
				return false
		elif DungeonMapGraphNodeKind.is_path_node(node.kind):
			var definition := _path_piece_catalog.get_definition(node.path_piece_id)
			if definition == null or definition.is_blocker():
				continue
			var path_center := Vector2(
				node.grid_position * RoomFootprint.SUBCELLS_PER_MAP_CELL
			) + Vector2.ONE
			for direction in definition.get_connections():
				var path_end := path_center + Vector2(PathDirection.get_offset(direction))
				if _get_segment_rect_distance(path_center, path_end, room_rect) \
					< MINIMUM_CLEARANCE_IN_SUBCELLS \
					and not _is_connected_room_segment(current_room, node, path_end):
					return false
	return true


func _is_connected_room_segment(
	room: DungeonMapGraphNodeDocument,
	path_node: DungeonMapGraphNodeDocument,
	path_end: Vector2
) -> bool:
	if room == null:
		return false
	for connection in room.room_entrance_connections:
		if connection.path_node_id != path_node.id:
			continue
		if _room_path_connection_policy.get_authored_port_point(
			room,
			connection
		).is_equal_approx(path_end) or _room_path_connection_policy.get_authored_connection_point(
			room,
			connection
		).is_equal_approx(path_end):
			return true
	return false


func _overlaps_dedicated_facility_zone(
	document: DungeonMapGraphDocument,
	room_rect: Rect2
) -> bool:
	var zone := document.dedicated_facility_zone
	if zone.size.x <= 0 or zone.size.y <= 0:
		return false
	var zone_rect := Rect2(
		Vector2(zone.position * RoomFootprint.SUBCELLS_PER_MAP_CELL),
		Vector2(zone.size * RoomFootprint.SUBCELLS_PER_MAP_CELL)
	)
	return room_rect.intersects(zone_rect)


func are_all_rooms_clear(document: DungeonMapGraphDocument) -> bool:
	for room in document.nodes:
		if not DungeonMapGraphNodeKind.is_room_node(room.kind) \
			or not RoomFootprint.is_valid_capacity(room.room_capacity):
			continue
		var room_anchor := RoomFootprint.resolve_anchor_subcell(
			room.grid_position,
			room.room_subcell_position
		)
		if not can_place(document, room_anchor, room.room_capacity, room.id):
			return false
	return true


func _get_rect_distance(first: Rect2, second: Rect2) -> float:
	var horizontal_gap := maxf(
		maxf(first.position.x - second.end.x, second.position.x - first.end.x),
		0.0
	)
	var vertical_gap := maxf(
		maxf(first.position.y - second.end.y, second.position.y - first.end.y),
		0.0
	)
	return Vector2(horizontal_gap, vertical_gap).length()


func _get_segment_rect_distance(start: Vector2, end: Vector2, rect: Rect2) -> float:
	if _segment_intersects_rect(start, end, rect):
		return 0.0
	var corners := _get_rect_corners(rect)
	var result := minf(_point_rect_distance(start, rect), _point_rect_distance(end, rect))
	for index in range(corners.size()):
		result = minf(
			result,
			_segment_distance(start, end, corners[index], corners[(index + 1) % corners.size()])
		)
	return result


func _point_rect_distance(point: Vector2, rect: Rect2) -> float:
	var horizontal_gap := maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), 0.0)
	var vertical_gap := maxf(maxf(rect.position.y - point.y, point.y - rect.end.y), 0.0)
	return Vector2(horizontal_gap, vertical_gap).length()


func _segment_distance(
	first_start: Vector2,
	first_end: Vector2,
	second_start: Vector2,
	second_end: Vector2
) -> float:
	if _segments_intersect(first_start, first_end, second_start, second_end):
		return 0.0
	return minf(
		minf(
			_get_point_segment_distance(first_start, second_start, second_end),
			_get_point_segment_distance(first_end, second_start, second_end)
		),
		minf(
			_get_point_segment_distance(second_start, first_start, first_end),
			_get_point_segment_distance(second_end, first_start, first_end)
		)
	)


func _get_point_segment_distance(point: Vector2, start: Vector2, end: Vector2) -> float:
	var segment := end - start
	if segment.is_zero_approx():
		return point.distance_to(start)
	var amount := clampf((point - start).dot(segment) / segment.length_squared(), 0.0, 1.0)
	return point.distance_to(start + segment * amount)


func _segment_intersects_rect(start: Vector2, end: Vector2, rect: Rect2) -> bool:
	if rect.has_point(start) or rect.has_point(end):
		return true
	var corners := _get_rect_corners(rect)
	for index in range(corners.size()):
		if _segments_intersect(start, end, corners[index], corners[(index + 1) % corners.size()]):
			return true
	return false


func _get_rect_corners(rect: Rect2) -> Array[Vector2]:
	return [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	]


func _segments_intersect(
	first_start: Vector2,
	first_end: Vector2,
	second_start: Vector2,
	second_end: Vector2
) -> bool:
	var first_delta := first_end - first_start
	var second_delta := second_end - second_start
	var denominator := first_delta.cross(second_delta)
	var offset := second_start - first_start
	if is_zero_approx(denominator):
		if not is_zero_approx(offset.cross(first_delta)):
			return false
		var first_length_squared := first_delta.length_squared()
		if is_zero_approx(first_length_squared):
			return first_start.is_equal_approx(second_start)
		var first_amount := offset.dot(first_delta) / first_length_squared
		var second_amount := (second_end - first_start).dot(first_delta) / first_length_squared
		return maxf(minf(first_amount, second_amount), 0.0) \
			<= minf(maxf(first_amount, second_amount), 1.0)
	var first_amount := offset.cross(second_delta) / denominator
	var second_amount := offset.cross(first_delta) / denominator
	return first_amount >= 0.0 and first_amount <= 1.0 \
		and second_amount >= 0.0 and second_amount <= 1.0
