class_name RoomPlacementPlanner
extends RefCounted

const ROOM_INTERIOR_EPSILON := 0.001

var _path_piece_catalog: PathPieceCatalog
var _path_piece_auto_connector: PathPieceAutoConnector
var _clearance_policy: RoomPlacementClearancePolicy
var _connection_policy: RoomPathConnectionPolicy
var _adjacency_policy: RoomAdjacencyPolicy
var _passage_limit_policy: RoomPassageLimitPolicy


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_path_piece_catalog = path_piece_catalog
	_path_piece_auto_connector = PathPieceAutoConnector.new(path_piece_catalog)
	_clearance_policy = RoomPlacementClearancePolicy.new(path_piece_catalog)
	_connection_policy = RoomPathConnectionPolicy.new(path_piece_catalog)
	_adjacency_policy = RoomAdjacencyPolicy.new(path_piece_catalog)
	_passage_limit_policy = RoomPassageLimitPolicy.new(path_piece_catalog)


## Returns a placement preview that replaces covered path centers with explicit room passages.
func create_document(
	document: DungeonMapGraphDocument,
	grid_position: Vector2i,
	room_anchor: Vector2i,
	room_capacity: int,
	room_id: StringName,
	room_kind: DungeonMapGraphNodeKind.Value = DungeonMapGraphNodeKind.Value.ROOM
) -> DungeonMapGraphDocument:
	if document == null or room_id.is_empty() \
		or not DungeonMapGraphNodeKind.is_room_node(room_kind) \
		or not RoomFootprint.is_inside_map(room_anchor, room_capacity, document.grid_size):
		return null
	var preview := document.duplicate_document()
	var room_rect := Rect2(RoomFootprint.get_subcell_rect(room_anchor, room_capacity))
	if not _has_valid_path_alignment(document, room_rect, room_capacity):
		return null
	var room := DungeonMapGraphNodeDocument.new()
	room.id = room_id
	room.grid_position = grid_position
	room.kind = room_kind
	room.room_capacity = room_capacity
	room.room_subcell_position = room_anchor
	var removed_paths: Array[DungeonMapGraphNodeDocument] = []
	var removed_path_ids: Array[StringName] = []
	for node in preview.nodes:
		if not DungeonMapGraphNodeKind.is_path_node(node.kind) \
			or not _should_remove_path_for_room(node, room_rect, room_capacity):
			continue
		var connected_marker := _find_connected_marker(preview, node)
		if connected_marker != null:
			if not _preserve_marker_connector(preview, node, room, connected_marker):
				return null
			continue
		removed_paths.append(node.duplicate_document())
		removed_path_ids.append(node.id)
	for node in preview.nodes:
		if DungeonMapGraphNodeKind.is_path_node(node.kind):
			continue
		var node_center := Vector2(
			node.grid_position * RoomFootprint.SUBCELLS_PER_MAP_CELL
		) + Vector2.ONE
		if room_rect.has_point(node_center):
			return null

	var candidate_path_ids: Array[StringName] = []
	for removed_path in removed_paths:
		var definition := _path_piece_catalog.get_definition(removed_path.path_piece_id)
		if definition == null:
			continue
		for direction in definition.get_connections():
			var target := preview.get_path_node_at(
				removed_path.grid_position + PathDirection.get_offset(direction)
			)
			if target != null and target.id not in removed_path_ids \
				and target.id not in candidate_path_ids:
				candidate_path_ids.append(target.id)

	for removed_path in removed_paths:
		var preview_path := preview.get_node_by_id(removed_path.id)
		if preview_path != null:
			preview.remove_node(preview_path)
	for removed_path in removed_paths:
		_path_piece_auto_connector.disconnect_removed_piece(preview, removed_path)

	preview.nodes.append(room)

	for candidate_path_id in candidate_path_ids:
		var target_path := preview.get_node_by_id(candidate_path_id)
		var boundary_connection := _create_boundary_connection(
			preview,
			room,
			target_path,
			removed_paths
		)
		if boundary_connection != null:
			room.room_entrance_connections.append(boundary_connection)
			continue
		var standard_connection_created := false
		for port_direction in PathDirection.get_all_values():
			if _room_has_port(room, port_direction) \
				or not _was_connected_to_removed_path(
					target_path,
					PathDirection.get_opposite(port_direction),
					removed_paths
				) \
				or not _connection_policy.can_connect(
				preview,
				room,
				port_direction,
				target_path
			):
				continue
			var connection := RoomEntranceConnectionDocument.new()
			connection.port_direction = port_direction
			connection.path_node_id = candidate_path_id
			room.room_entrance_connections.append(connection)
			standard_connection_created = true
			break
		if standard_connection_created:
			continue
	if not _clearance_policy.can_place(preview, room_anchor, room_capacity, room.id):
		return null
	if not _reconcile_room_connections(preview):
		return null
	if not _passage_limit_policy.is_within_limit(preview, room):
		return null
	return preview


func _reconcile_room_connections(document: DungeonMapGraphDocument) -> bool:
	for room in document.nodes:
		if not DungeonMapGraphNodeKind.is_room_node(room.kind):
			continue
		var adjacent_directions := _adjacency_policy.get_connected_directions(
			document,
			room.id
		)
		var used_directions := PackedInt32Array()
		for index in range(room.room_entrance_connections.size() - 1, -1, -1):
			var connection := room.room_entrance_connections[index]
			if connection.port_direction in adjacent_directions:
				room.room_entrance_connections.remove_at(index)
				continue
			if connection.port_direction in used_directions \
				or not _connection_policy.is_connection_valid(document, room, connection):
				return false
			used_directions.append(connection.port_direction)
	return true


func _has_valid_path_alignment(
	document: DungeonMapGraphDocument,
	room_rect: Rect2,
	room_capacity: int
) -> bool:
	if room_capacity == 1:
		return _has_valid_one_room_path_alignment(document, room_rect)
	return true


func _has_valid_one_room_path_alignment(
	document: DungeonMapGraphDocument,
	room_rect: Rect2
) -> bool:
	var has_path_contact := false
	var room_center := room_rect.get_center()
	var room_interior := room_rect.grow(-ROOM_INTERIOR_EPSILON)
	for path_node in document.nodes:
		if not DungeonMapGraphNodeKind.is_path_node(path_node.kind):
			continue
		var definition := _path_piece_catalog.get_definition(path_node.path_piece_id)
		if definition == null or definition.is_blocker():
			continue
		var path_center := _connection_policy.get_path_center(path_node)
		for direction in definition.get_connections():
			var path_end := path_center + Vector2(PathDirection.get_offset(direction))
			if _segment_touches_closed_rect(path_center, path_end, room_rect):
				has_path_contact = true
			var midpoint := path_center.lerp(path_end, 0.5)
			if _closed_rect_contains_point(room_rect, midpoint) \
				and not room_interior.has_point(midpoint) \
				and _get_point_segment_distance(room_center, path_center, path_end) \
					> ROOM_INTERIOR_EPSILON:
				return false
	if not has_path_contact:
		return true
	var center_directions := PackedInt32Array()
	for direction in PathDirection.get_all_values():
		var sample_point := room_center \
			+ Vector2(PathDirection.get_offset(direction)).normalized() * 0.5
		if _document_path_contains_point(document, sample_point):
			center_directions.append(direction)
	return center_directions.size() >= 2


func _document_path_contains_point(
	document: DungeonMapGraphDocument,
	point: Vector2
) -> bool:
	for path_node in document.nodes:
		if not DungeonMapGraphNodeKind.is_path_node(path_node.kind):
			continue
		var definition := _path_piece_catalog.get_definition(path_node.path_piece_id)
		if definition == null or definition.is_blocker():
			continue
		var path_center := _connection_policy.get_path_center(path_node)
		for direction in definition.get_connections():
			var path_end := path_center + Vector2(PathDirection.get_offset(direction))
			if _get_point_segment_distance(point, path_center, path_end) \
				<= ROOM_INTERIOR_EPSILON:
				return true
	return false


func _segment_touches_closed_rect(start: Vector2, end: Vector2, rect: Rect2) -> bool:
	return _closed_rect_contains_point(rect, start) \
		or _closed_rect_contains_point(rect, end) \
		or _closed_rect_contains_point(rect, start.lerp(end, 0.5))


func _get_point_segment_distance(point: Vector2, start: Vector2, end: Vector2) -> float:
	var segment := end - start
	if segment.is_zero_approx():
		return point.distance_to(start)
	var amount := clampf((point - start).dot(segment) / segment.length_squared(), 0.0, 1.0)
	return point.distance_to(start + segment * amount)


func _closed_rect_contains_point(rect: Rect2, point: Vector2) -> bool:
	return point.x >= rect.position.x - ROOM_INTERIOR_EPSILON \
		and point.x <= rect.end.x + ROOM_INTERIOR_EPSILON \
		and point.y >= rect.position.y - ROOM_INTERIOR_EPSILON \
		and point.y <= rect.end.y + ROOM_INTERIOR_EPSILON


func _path_enters_room_interior(
	path_node: DungeonMapGraphNodeDocument,
	room_rect: Rect2
) -> bool:
	var definition := _path_piece_catalog.get_definition(path_node.path_piece_id)
	if definition == null or definition.is_blocker():
		return false
	var interior := room_rect.grow(-ROOM_INTERIOR_EPSILON)
	var center := _connection_policy.get_path_center(path_node)
	if interior.has_point(center):
		return true
	for direction in definition.get_connections():
		var segment_end := center + Vector2(PathDirection.get_offset(direction))
		if interior.has_point(segment_end) \
			or interior.has_point(center.lerp(segment_end, 0.5)):
			return true
	return false


func _should_remove_path_for_room(
	path_node: DungeonMapGraphNodeDocument,
	room_rect: Rect2,
	room_capacity: int
) -> bool:
	if room_capacity == 1:
		return _path_enters_room_interior(path_node, room_rect)
	var path_center := _connection_policy.get_path_center(path_node)
	return _closed_rect_contains_point(room_rect, path_center)


func _room_has_port(room: DungeonMapGraphNodeDocument, port_direction: int) -> bool:
	for connection in room.room_entrance_connections:
		if connection.port_direction == port_direction:
			return true
	return false


func _create_boundary_connection(
	document: DungeonMapGraphDocument,
	room: DungeonMapGraphNodeDocument,
	path_node: DungeonMapGraphNodeDocument,
	removed_paths: Array[DungeonMapGraphNodeDocument]
) -> RoomEntranceConnectionDocument:
	if path_node == null or not DungeonMapGraphNodeKind.is_path_node(path_node.kind):
		return null
	var room_rect := Rect2(RoomFootprint.get_subcell_rect(
		RoomFootprint.resolve_anchor_subcell(
			room.grid_position,
			room.room_subcell_position
		),
		room.room_capacity
	))
	var path_center := _connection_policy.get_path_center(path_node)
	if room_rect.grow(-ROOM_INTERIOR_EPSILON).has_point(path_center):
		return null
	for path_direction in PathDirection.get_all_values():
		var room_direction := PathDirection.get_opposite(path_direction)
		if not _was_connected_to_removed_path(
			path_node,
			path_direction,
			removed_paths
		) or _room_has_port(room, room_direction):
			continue
		var port_point := _get_aligned_room_port(
			room_rect,
			path_center,
			path_direction
		)
		if port_point.x < 0.0:
			continue
		var connection_point := port_point \
			+ Vector2(PathDirection.get_offset(room_direction))
		var original_piece_id := path_node.path_piece_id
		if not _ensure_path_reaches_point(
			path_node,
			path_direction,
			connection_point
		):
			continue
		var connection := RoomEntranceConnectionDocument.new()
		connection.port_direction = room_direction
		connection.path_node_id = path_node.id
		connection.port_subcell_position = Vector2i(port_point.round())
		if _connection_policy.is_connection_valid(document, room, connection):
			return connection
		path_node.path_piece_id = original_piece_id
	return null


func _was_connected_to_removed_path(
	path_node: DungeonMapGraphNodeDocument,
	path_direction: int,
	removed_paths: Array[DungeonMapGraphNodeDocument]
) -> bool:
	if path_node == null or not PathDirection.is_valid(path_direction):
		return false
	var removed_position := path_node.grid_position \
		+ PathDirection.get_offset(path_direction)
	for removed_path in removed_paths:
		if removed_path.grid_position != removed_position:
			continue
		var removed_definition := _path_piece_catalog.get_definition(
			removed_path.path_piece_id
		)
		if removed_definition != null and removed_definition.has_connection(
			PathDirection.get_opposite(path_direction)
		):
			return true
	return false


func _get_aligned_room_port(
	room_rect: Rect2,
	path_center: Vector2,
	path_direction: int
) -> Vector2:
	match path_direction:
		PathDirection.Value.NORTH:
			if path_center.x >= room_rect.position.x - ROOM_INTERIOR_EPSILON \
				and path_center.x <= room_rect.end.x + ROOM_INTERIOR_EPSILON:
				return Vector2(path_center.x, room_rect.end.y)
		PathDirection.Value.EAST:
			if path_center.y >= room_rect.position.y - ROOM_INTERIOR_EPSILON \
				and path_center.y <= room_rect.end.y + ROOM_INTERIOR_EPSILON:
				return Vector2(room_rect.position.x, path_center.y)
		PathDirection.Value.SOUTH:
			if path_center.x >= room_rect.position.x - ROOM_INTERIOR_EPSILON \
				and path_center.x <= room_rect.end.x + ROOM_INTERIOR_EPSILON:
				return Vector2(path_center.x, room_rect.position.y)
		PathDirection.Value.WEST:
			if path_center.y >= room_rect.position.y - ROOM_INTERIOR_EPSILON \
				and path_center.y <= room_rect.end.y + ROOM_INTERIOR_EPSILON:
				return Vector2(room_rect.end.x, path_center.y)
		PathDirection.Value.NORTH_EAST:
			return Vector2(room_rect.position.x, room_rect.end.y)
		PathDirection.Value.SOUTH_EAST:
			return room_rect.position
		PathDirection.Value.SOUTH_WEST:
			return Vector2(room_rect.end.x, room_rect.position.y)
		PathDirection.Value.NORTH_WEST:
			return room_rect.end
	return Vector2(-1.0, -1.0)


func _ensure_path_reaches_point(
	path_node: DungeonMapGraphNodeDocument,
	path_direction: int,
	connection_point: Vector2
) -> bool:
	var center := _connection_policy.get_path_center(path_node)
	if not center.is_equal_approx(connection_point) \
		and not (center + Vector2(PathDirection.get_offset(path_direction))).is_equal_approx(
			connection_point
		):
		return false
	var definition := _path_piece_catalog.get_definition(path_node.path_piece_id)
	if definition == null:
		return false
	var next_definition := _path_piece_catalog.get_definition_by_connection_mask(
		definition.get_connection_mask() | path_direction
	)
	if next_definition == null:
		return false
	path_node.path_piece_id = next_definition.get_id()
	return true


## Keeps the short path required by E/H/N and turns it into a hidden room-edge connector.
func _preserve_marker_connector(
	document: DungeonMapGraphDocument,
	path_node: DungeonMapGraphNodeDocument,
	room: DungeonMapGraphNodeDocument,
	marker: DungeonMapGraphNodeDocument
) -> bool:
	var marker_facing_direction := PathDirection.get_opposite(
		marker.marker_connection_direction
	)
	var definition := _path_piece_catalog.get_definition(path_node.path_piece_id)
	if definition == null:
		return false
	var connector_mask := marker_facing_direction
	var port_point := _connection_policy.get_port_point(room, marker_facing_direction)
	var connection_point := _connection_policy.get_connection_point(
		room,
		marker_facing_direction
	)
	var path_center := _connection_policy.get_path_center(path_node)
	for direction in definition.get_connections():
		var path_end := path_center + Vector2(PathDirection.get_offset(direction))
		if path_end.is_equal_approx(port_point) \
			or path_end.is_equal_approx(connection_point):
			connector_mask |= direction
	var endpoint_definition := _path_piece_catalog.get_definition_by_connection_mask(
		connector_mask
	)
	if endpoint_definition == null:
		return false
	var original_path_piece_id := path_node.path_piece_id
	path_node.path_piece_id = endpoint_definition.get_id()
	var connection := RoomEntranceConnectionDocument.new()
	connection.port_direction = marker_facing_direction
	connection.path_node_id = path_node.id
	connection.port_subcell_position = Vector2i(port_point.round())
	if not _connection_policy.is_connection_valid(document, room, connection):
		path_node.path_piece_id = original_path_piece_id
		return false
	room.room_entrance_connections.append(connection)
	return true


func _find_connected_marker(
	document: DungeonMapGraphDocument,
	path_node: DungeonMapGraphNodeDocument
) -> DungeonMapGraphNodeDocument:
	var definition := _path_piece_catalog.get_definition(path_node.path_piece_id)
	if definition == null:
		return null
	for marker in document.nodes:
		if not DungeonMapGraphNodeKind.is_path_marker(marker.kind) \
			or (DungeonMapGraphNodeKind.is_objective_room(marker.kind) \
				and RoomFootprint.is_valid_capacity(marker.room_capacity)) \
			or not PathDirection.is_valid(marker.marker_connection_direction) \
			or marker.grid_position \
				+ PathDirection.get_offset(marker.marker_connection_direction) \
				!= path_node.grid_position:
			continue
		var marker_facing_direction := PathDirection.get_opposite(
			marker.marker_connection_direction
		)
		if definition.has_connection(marker_facing_direction):
			return marker
	return null
