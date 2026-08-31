class_name RoomPathBridgePolicy
extends RefCounted

const PASSAGE_LENGTH_IN_SUBCELLS := 2

var _room_path_connection_policy: RoomPathConnectionPolicy


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_room_path_connection_policy = RoomPathConnectionPolicy.new(path_piece_catalog)


func get_connections(document: DungeonMapGraphDocument) -> Array[RoomPathBridgeConnection]:
	var result: Array[RoomPathBridgeConnection] = []
	if document == null:
		return result
	for first_index in range(document.nodes.size()):
		var first := document.nodes[first_index]
		if not DungeonMapGraphNodeKind.is_room_node(first.kind) \
			or not RoomFootprint.is_valid_capacity(first.room_capacity):
			continue
		for second_index in range(first_index + 1, document.nodes.size()):
			var second := document.nodes[second_index]
			if not DungeonMapGraphNodeKind.is_room_node(second.kind) \
				or not RoomFootprint.is_valid_capacity(second.room_capacity):
				continue
			var connection := _find_connection(document, first, second)
			if connection != null and not _is_suppressed(document, connection):
				result.append(connection)
	return result


func find_by_room_port(
	document: DungeonMapGraphDocument,
	room_id: StringName,
	port_direction: int
) -> RoomPathBridgeConnection:
	for connection in get_connections(document):
		if connection.contains_port(room_id, port_direction):
			return connection
	return null


func has_connection_between(
	document: DungeonMapGraphDocument,
	first_room_id: StringName,
	first_port_direction: int,
	second_room_id: StringName,
	second_port_direction: int
) -> bool:
	for connection in get_connections(document):
		if (connection.first_room_id == first_room_id \
			and connection.first_port_direction == first_port_direction \
			and connection.second_room_id == second_room_id \
			and connection.second_port_direction == second_port_direction) \
			or (connection.first_room_id == second_room_id \
			and connection.first_port_direction == second_port_direction \
			and connection.second_room_id == first_room_id \
			and connection.second_port_direction == first_port_direction):
			return true
	return false


func has_connection_between_rooms(
	document: DungeonMapGraphDocument,
	first_room_id: StringName,
	second_room_id: StringName
) -> bool:
	for connection in get_connections(document):
		if (connection.first_room_id == first_room_id \
			and connection.second_room_id == second_room_id) \
			or (connection.first_room_id == second_room_id \
				and connection.second_room_id == first_room_id):
			return true
	return false


func connect_rooms_to_paths(document: DungeonMapGraphDocument) -> void:
	for bridge in get_connections(document):
		_connect_room_port(
			document.get_node_by_id(bridge.first_room_id),
			bridge.first_port_direction,
			bridge.path_node_id
		)
		_connect_room_port(
			document.get_node_by_id(bridge.second_room_id),
			bridge.second_port_direction,
			bridge.path_node_id
		)


func _find_connection(
	document: DungeonMapGraphDocument,
	first: DungeonMapGraphNodeDocument,
	second: DungeonMapGraphNodeDocument
) -> RoomPathBridgeConnection:
	for direction in PathDirection.get_all_values():
		var opposite := PathDirection.get_opposite(direction)
		var first_port := _room_path_connection_policy.get_port_point(first, direction)
		var second_port := _room_path_connection_policy.get_port_point(second, opposite)
		if not (
			first_port
			+ Vector2(PathDirection.get_offset(direction)) * PASSAGE_LENGTH_IN_SUBCELLS
		).is_equal_approx(second_port):
			continue
		var second_candidates := _room_path_connection_policy.get_connectable_path_nodes(
			document,
			second,
			opposite
		)
		for path_node in _room_path_connection_policy.get_connectable_path_nodes(
			document,
			first,
			direction
		):
			if path_node in second_candidates:
				return RoomPathBridgeConnection.new(
					first.id,
					direction,
					second.id,
					opposite,
					path_node.id
				)
	return null


func _connect_room_port(
	room: DungeonMapGraphNodeDocument,
	port_direction: int,
	path_node_id: StringName
) -> void:
	if room == null:
		return
	for connection in room.room_entrance_connections:
		if connection.port_direction == port_direction:
			connection.path_node_id = path_node_id
			return
	var connection := RoomEntranceConnectionDocument.new()
	connection.port_direction = port_direction
	connection.path_node_id = path_node_id
	room.room_entrance_connections.append(connection)


func _is_suppressed(
	document: DungeonMapGraphDocument,
	connection: RoomPathBridgeConnection
) -> bool:
	for suppression in document.room_passage_suppressions:
		if suppression.matches(
			connection.first_room_id,
			connection.first_port_direction,
			connection.second_room_id,
			connection.second_port_direction
		):
			return true
	return false
