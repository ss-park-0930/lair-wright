class_name RoomPathConnectionPolicy
extends RefCounted

const POINT_EPSILON := 0.001

var _path_piece_catalog: PathPieceCatalog


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_path_piece_catalog = path_piece_catalog


func get_port_point(room: DungeonMapGraphNodeDocument, direction: int) -> Vector2:
	if room == null or not DungeonMapGraphNodeKind.is_room_node(room.kind) \
		or not RoomFootprint.is_valid_capacity(room.room_capacity) \
		or not PathDirection.is_valid(direction):
		return Vector2(-1.0, -1.0)
	var anchor := RoomFootprint.resolve_anchor_subcell(
		room.grid_position,
		room.room_subcell_position
	)
	var side := float(RoomFootprint.get_side_in_subcells(room.room_capacity))
	var room_rect := Rect2(Vector2(anchor), Vector2.ONE * side)
	return room_rect.get_center() \
		+ Vector2(PathDirection.get_offset(direction)) * side * 0.5


func get_path_center(path_node: DungeonMapGraphNodeDocument) -> Vector2:
	if path_node == null or not DungeonMapGraphNodeKind.is_path_node(path_node.kind):
		return Vector2(-1.0, -1.0)
	return Vector2(path_node.grid_position * RoomFootprint.SUBCELLS_PER_MAP_CELL) \
		+ Vector2.ONE


func get_connection_point(
	room: DungeonMapGraphNodeDocument,
	port_direction: int
) -> Vector2:
	return get_port_point(room, port_direction) \
		+ Vector2(PathDirection.get_offset(port_direction))


func get_authored_port_point(
	room: DungeonMapGraphNodeDocument,
	connection: RoomEntranceConnectionDocument
) -> Vector2:
	if connection != null and connection.port_subcell_position.x >= 0 \
		and connection.port_subcell_position.y >= 0:
		return Vector2(connection.port_subcell_position)
	return get_port_point(room, connection.port_direction) if connection != null \
		else Vector2(-1.0, -1.0)


func get_authored_connection_point(
	room: DungeonMapGraphNodeDocument,
	connection: RoomEntranceConnectionDocument
) -> Vector2:
	if connection == null:
		return Vector2(-1.0, -1.0)
	return get_authored_port_point(room, connection) \
		+ Vector2(PathDirection.get_offset(connection.port_direction))


func can_connect(
	document: DungeonMapGraphDocument,
	room: DungeonMapGraphNodeDocument,
	port_direction: int,
	path_node: DungeonMapGraphNodeDocument
) -> bool:
	if room == null or path_node == null or not PathDirection.is_valid(port_direction) \
		or not DungeonMapGraphNodeKind.is_room_node(room.kind) \
		or not RoomFootprint.is_valid_capacity(room.room_capacity) \
		or not DungeonMapGraphNodeKind.is_path_node(path_node.kind):
		return false
	for connection in room.room_entrance_connections:
		if connection.port_direction == port_direction:
			return false
	return document.get_node_by_id(path_node.id) == path_node \
		and _path_contains_point(
			path_node,
			get_connection_point(room, port_direction)
		)


func is_connection_valid(
	document: DungeonMapGraphDocument,
	room: DungeonMapGraphNodeDocument,
	connection: RoomEntranceConnectionDocument
) -> bool:
	if connection == null or not PathDirection.is_valid(connection.port_direction):
		return false
	var path_node := document.get_node_by_id(connection.path_node_id)
	if path_node == null or not DungeonMapGraphNodeKind.is_path_node(path_node.kind):
		return false
	return _path_contains_point(path_node, get_authored_connection_point(room, connection)) \
		or _path_contains_point(path_node, get_authored_port_point(room, connection))


func get_terminal_port(
	document: DungeonMapGraphDocument,
	room: DungeonMapGraphNodeDocument,
	connection: RoomEntranceConnectionDocument
) -> Vector3i:
	if not is_connection_valid(document, room, connection):
		return Vector3i(-1, -1, 0)
	var path_node := document.get_node_by_id(connection.path_node_id)
	var center := get_path_center(path_node)
	var connection_point := get_authored_connection_point(room, connection)
	var port_point := get_authored_port_point(room, connection)
	for direction in PathDirection.get_all_values():
		var path_end := center + Vector2(PathDirection.get_offset(direction))
		if path_end.is_equal_approx(connection_point) \
			or path_end.is_equal_approx(port_point):
			return Vector3i(path_node.grid_position.x, path_node.grid_position.y, direction)
	return Vector3i(-1, -1, 0)


func get_direction_to_path(
	room: DungeonMapGraphNodeDocument,
	path_node: DungeonMapGraphNodeDocument
) -> int:
	if room == null or path_node == null \
		or not DungeonMapGraphNodeKind.is_room_node(room.kind) \
		or not RoomFootprint.is_valid_capacity(room.room_capacity) \
		or not DungeonMapGraphNodeKind.is_path_node(path_node.kind):
		return 0
	for direction in PathDirection.get_all_values():
		if _path_contains_point(path_node, get_connection_point(room, direction)):
			return direction
	return 0


func get_connectable_path_nodes(
	document: DungeonMapGraphDocument,
	room: DungeonMapGraphNodeDocument,
	port_direction: int
) -> Array[DungeonMapGraphNodeDocument]:
	var result: Array[DungeonMapGraphNodeDocument] = []
	if document == null or room == null or not PathDirection.is_valid(port_direction):
		return result
	var connection_point := get_connection_point(room, port_direction)
	for node in document.nodes:
		if DungeonMapGraphNodeKind.is_path_node(node.kind) \
			and _path_contains_point(node, connection_point):
			result.append(node)
	return result


func has_room_facing_arm(
	path_node: DungeonMapGraphNodeDocument,
	room_port_direction: int
) -> bool:
	return path_node != null and has_room_facing_arm_for_piece(
		path_node.path_piece_id,
		room_port_direction
	)


func has_room_facing_arm_for_piece(
	path_piece_id: StringName,
	room_port_direction: int
) -> bool:
	var definition := _path_piece_catalog.get_definition(path_piece_id)
	return definition != null and not definition.is_blocker() \
		and definition.has_connection(PathDirection.get_opposite(room_port_direction))


func _path_contains_point(
	path_node: DungeonMapGraphNodeDocument,
	point: Vector2
) -> bool:
	var definition := _path_piece_catalog.get_definition(path_node.path_piece_id)
	if definition == null or definition.is_blocker():
		return false
	var center := get_path_center(path_node)
	for direction in definition.get_connections():
		var segment_end := center + Vector2(PathDirection.get_offset(direction))
		if _get_point_segment_distance(point, center, segment_end) <= POINT_EPSILON:
			return true
	return false


func _get_point_segment_distance(point: Vector2, start: Vector2, end: Vector2) -> float:
	var segment := end - start
	if segment.is_zero_approx():
		return point.distance_to(start)
	var amount := clampf((point - start).dot(segment) / segment.length_squared(), 0.0, 1.0)
	return point.distance_to(start + segment * amount)
