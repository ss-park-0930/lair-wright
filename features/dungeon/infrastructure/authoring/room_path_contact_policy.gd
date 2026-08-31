class_name RoomPathContactPolicy
extends RefCounted

var _room_path_connection_policy: RoomPathConnectionPolicy
var _room_passage_limit_policy: RoomPassageLimitPolicy


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_room_path_connection_policy = RoomPathConnectionPolicy.new(path_piece_catalog)
	_room_passage_limit_policy = RoomPassageLimitPolicy.new(path_piece_catalog)


## Reconciles a changed path with every geometrically touched room port.
func reconcile_path_room_contacts(
	document: DungeonMapGraphDocument,
	path_node: DungeonMapGraphNodeDocument,
	previous_path_piece_id: StringName = &""
) -> void:
	if document == null or path_node == null \
		or not DungeonMapGraphNodeKind.is_path_node(path_node.kind):
		return
	for room in document.nodes:
		if not DungeonMapGraphNodeKind.is_room_node(room.kind) \
			or not RoomFootprint.is_valid_capacity(room.room_capacity):
			continue
		for index in range(room.room_entrance_connections.size() - 1, -1, -1):
			var existing := room.room_entrance_connections[index]
			var room_facing_arm_was_removed := not previous_path_piece_id.is_empty() \
				and _room_path_connection_policy.has_room_facing_arm_for_piece(
					previous_path_piece_id,
					existing.port_direction
				) \
				and not _room_path_connection_policy.has_room_facing_arm(
					path_node,
					existing.port_direction
				)
			if existing.path_node_id == path_node.id \
				and (room_facing_arm_was_removed \
					or not _room_path_connection_policy.is_connection_valid(
						document,
						room,
						existing
					)):
				room.room_entrance_connections.remove_at(index)
		for direction in PathDirection.get_all_values():
			if not _room_path_connection_policy.has_room_facing_arm(path_node, direction):
				continue
			if not _room_passage_limit_policy.can_add_passage(
				document,
				room,
				direction
			):
				continue
			if not _room_path_connection_policy.can_connect(
				document,
				room,
				direction,
				path_node
			):
				continue
			var connection := RoomEntranceConnectionDocument.new()
			connection.port_direction = direction
			connection.path_node_id = path_node.id
			room.room_entrance_connections.append(connection)
