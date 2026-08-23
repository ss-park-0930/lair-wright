class_name RoomPlacementPlanner
extends RefCounted

const ROOM_INTERIOR_EPSILON := 0.001

var _path_piece_catalog: PathPieceCatalog
var _path_piece_auto_connector: PathPieceAutoConnector
var _clearance_policy: RoomPlacementClearancePolicy
var _connection_policy: RoomPathConnectionPolicy
var _adjacency_policy: RoomAdjacencyPolicy


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_path_piece_catalog = path_piece_catalog
	_path_piece_auto_connector = PathPieceAutoConnector.new(path_piece_catalog)
	_clearance_policy = RoomPlacementClearancePolicy.new(path_piece_catalog)
	_connection_policy = RoomPathConnectionPolicy.new(path_piece_catalog)
	_adjacency_policy = RoomAdjacencyPolicy.new(path_piece_catalog)


## Returns a placement preview that replaces covered path centers with explicit room passages.
func create_document(
	document: DungeonMapGraphDocument,
	grid_position: Vector2i,
	room_anchor: Vector2i,
	room_capacity: int,
	room_id: StringName
) -> DungeonMapGraphDocument:
	if document == null or room_id.is_empty() \
		or not RoomFootprint.is_inside_map(room_anchor, room_capacity, document.grid_size):
		return null
	var preview := document.duplicate_document()
	var room_rect := Rect2(RoomFootprint.get_subcell_rect(room_anchor, room_capacity))
	var removed_paths: Array[DungeonMapGraphNodeDocument] = []
	var removed_path_ids: Array[StringName] = []
	for node in preview.nodes:
		if not DungeonMapGraphNodeKind.is_path_node(node.kind) \
			or not _path_enters_room_interior(node, room_rect):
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

	var room := DungeonMapGraphNodeDocument.new()
	room.id = room_id
	room.grid_position = grid_position
	room.kind = DungeonMapGraphNodeKind.Value.ROOM
	room.room_capacity = room_capacity
	room.room_subcell_position = room_anchor
	preview.nodes.append(room)

	for candidate_path_id in candidate_path_ids:
		var target_path := preview.get_node_by_id(candidate_path_id)
		for port_direction in PathDirection.get_all_values():
			if _room_has_port(room, port_direction) \
				or not _ensure_path_reaches_connection_point(
					target_path,
					room,
					port_direction
				):
				continue
			if not _connection_policy.can_connect(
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
			break
	if not _clearance_policy.can_place(preview, room_anchor, room_capacity, room.id):
		return null
	if not _reconcile_room_connections(preview):
		return null
	return preview


func _reconcile_room_connections(document: DungeonMapGraphDocument) -> bool:
	for room in document.nodes:
		if room.kind != DungeonMapGraphNodeKind.Value.ROOM:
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


func _ensure_path_reaches_connection_point(
	path_node: DungeonMapGraphNodeDocument,
	room: DungeonMapGraphNodeDocument,
	port_direction: int
) -> bool:
	if path_node == null or not DungeonMapGraphNodeKind.is_path_node(path_node.kind):
		return false
	var center := _connection_policy.get_path_center(path_node)
	var connection_point := _connection_policy.get_connection_point(room, port_direction)
	if center.is_equal_approx(connection_point):
		return true
	var required_direction := 0
	for direction in PathDirection.get_all_values():
		if (center + Vector2(PathDirection.get_offset(direction))).is_equal_approx(
			connection_point
		):
			required_direction = direction
			break
	if not PathDirection.is_valid(required_direction):
		return false
	var definition := _path_piece_catalog.get_definition(path_node.path_piece_id)
	if definition == null:
		return false
	var next_definition := _path_piece_catalog.get_definition_by_connection_mask(
		definition.get_connection_mask() | required_direction
	)
	if next_definition == null:
		return false
	path_node.path_piece_id = next_definition.get_id()
	return true


func _room_has_port(room: DungeonMapGraphNodeDocument, port_direction: int) -> bool:
	for connection in room.room_entrance_connections:
		if connection.port_direction == port_direction:
			return true
	return false
