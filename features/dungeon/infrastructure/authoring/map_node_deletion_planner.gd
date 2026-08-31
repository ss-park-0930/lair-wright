class_name MapNodeDeletionPlanner
extends RefCounted

var _path_piece_auto_connector: PathPieceAutoConnector
var _path_marker_connection_policy: PathMarkerConnectionPolicy
var _room_path_bridge_policy: RoomPathBridgePolicy


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_path_piece_auto_connector = PathPieceAutoConnector.new(path_piece_catalog)
	_path_marker_connection_policy = PathMarkerConnectionPolicy.new(path_piece_catalog)
	_room_path_bridge_policy = RoomPathBridgePolicy.new(path_piece_catalog)


## Returns a copy containing the exact map state produced by deleting one authored node.
func create_document(
	document: DungeonMapGraphDocument,
	node_id: StringName
) -> DungeonMapGraphDocument:
	if document == null or node_id.is_empty():
		return null
	var preview := document.duplicate_document()
	var target := preview.get_node_by_id(node_id)
	if target == null:
		return null
	var removed_node := target.duplicate_document()
	if DungeonMapGraphNodeKind.is_path_marker(target.kind):
		_path_marker_connection_policy.disconnect_for_marker_removal(preview, target)
	if DungeonMapGraphNodeKind.is_path_node(target.kind):
		_detach_room_connections(preview, target.id)
	preview.remove_node(target)
	if DungeonMapGraphNodeKind.is_path_marker(removed_node.kind):
		return preview
	if DungeonMapGraphNodeKind.is_path_node(removed_node.kind):
		_path_piece_auto_connector.disconnect_removed_piece(preview, removed_node)
	if DungeonMapGraphNodeKind.is_room_node(removed_node.kind):
		_remove_room_passage_suppressions(preview, removed_node.id)
	_room_path_bridge_policy.connect_rooms_to_paths(preview)
	return preview


func _detach_room_connections(
	document: DungeonMapGraphDocument,
	path_node_id: StringName
) -> void:
	for room in document.nodes:
		if not DungeonMapGraphNodeKind.is_room_node(room.kind):
			continue
		for index in range(room.room_entrance_connections.size() - 1, -1, -1):
			if room.room_entrance_connections[index].path_node_id == path_node_id:
				room.room_entrance_connections.remove_at(index)


func _remove_room_passage_suppressions(
	document: DungeonMapGraphDocument,
	room_id: StringName
) -> void:
	for index in range(document.room_passage_suppressions.size() - 1, -1, -1):
		var suppression := document.room_passage_suppressions[index]
		if suppression.first_room_id == room_id or suppression.second_room_id == room_id:
			document.room_passage_suppressions.remove_at(index)
