class_name RoomAdjacencyPolicy
extends RefCounted

const MAXIMUM_PASSAGE_DISTANCE_IN_SUBCELLS := 2.0
const DISTANCE_EPSILON := 0.001

var _room_path_connection_policy: RoomPathConnectionPolicy
var _room_path_bridge_policy: RoomPathBridgePolicy


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_room_path_connection_policy = RoomPathConnectionPolicy.new(path_piece_catalog)
	_room_path_bridge_policy = RoomPathBridgePolicy.new(path_piece_catalog)


func get_connections(document: DungeonMapGraphDocument) -> Array[RoomAdjacencyConnection]:
	var result: Array[RoomAdjacencyConnection] = []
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


func has_connection_at(
	document: DungeonMapGraphDocument,
	room_id: StringName,
	port_direction: int
) -> bool:
	for connection in get_connections(document):
		if connection.first_room_id == room_id \
			and connection.first_port_direction == port_direction:
			return true
		if connection.second_room_id == room_id \
			and connection.second_port_direction == port_direction:
			return true
	return false


func get_connected_directions(
	document: DungeonMapGraphDocument,
	room_id: StringName
) -> PackedInt32Array:
	var result := PackedInt32Array()
	for connection in get_connections(document):
		if connection.first_room_id == room_id:
			result.append(connection.first_port_direction)
		elif connection.second_room_id == room_id:
			result.append(connection.second_port_direction)
	return result


func _find_connection(
	document: DungeonMapGraphDocument,
	first: DungeonMapGraphNodeDocument,
	second: DungeonMapGraphNodeDocument
) -> RoomAdjacencyConnection:
	if _room_path_bridge_policy.has_connection_between_rooms(document, first.id, second.id):
		return null
	var best_connection: RoomAdjacencyConnection = null
	var best_distance := INF
	var best_alignment := -INF
	for first_direction in PathDirection.get_all_values():
		var first_port := _room_path_connection_policy.get_port_point(
			first,
			first_direction
		)
		var first_outward := Vector2(PathDirection.get_offset(first_direction)).normalized()
		for second_direction in PathDirection.get_all_values():
			var second_port := _room_path_connection_policy.get_port_point(
				second,
				second_direction
			)
			var passage_delta := second_port - first_port
			var passage_distance := passage_delta.length()
			if passage_distance <= DISTANCE_EPSILON \
				or passage_distance > MAXIMUM_PASSAGE_DISTANCE_IN_SUBCELLS + DISTANCE_EPSILON:
				continue
			var second_outward := Vector2(
				PathDirection.get_offset(second_direction)
			).normalized()
			if passage_delta.dot(first_outward) <= DISTANCE_EPSILON \
				or (-passage_delta).dot(second_outward) <= DISTANCE_EPSILON:
				continue
			var passage_direction := passage_delta.normalized()
			var alignment := passage_direction.dot(first_outward) \
				+ (-passage_direction).dot(second_outward)
			if passage_distance > best_distance + DISTANCE_EPSILON \
				or (absf(passage_distance - best_distance) <= DISTANCE_EPSILON \
					and alignment <= best_alignment + DISTANCE_EPSILON):
				continue
			best_distance = passage_distance
			best_alignment = alignment
			best_connection = RoomAdjacencyConnection.new(
				first.id,
				first_direction,
				second.id,
				second_direction
			)
	return best_connection


func _is_suppressed(
	document: DungeonMapGraphDocument,
	connection: RoomAdjacencyConnection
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
