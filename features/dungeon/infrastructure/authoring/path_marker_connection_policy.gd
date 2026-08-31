class_name PathMarkerConnectionPolicy
extends RefCounted

var _path_piece_catalog: PathPieceCatalog


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_path_piece_catalog = path_piece_catalog


func is_marker_connected(
	document: DungeonMapGraphDocument,
	marker: DungeonMapGraphNodeDocument
) -> bool:
	if not _is_marker_node(marker) \
		or not PathDirection.is_valid(marker.marker_connection_direction):
		return false
	var path_node := document.get_path_node_at(get_connected_path_position(marker))
	var definition := _get_path_definition(path_node)
	return definition != null and definition.has_connection(
		PathDirection.get_opposite(marker.marker_connection_direction)
	)


func get_connected_path_position(marker: DungeonMapGraphNodeDocument) -> Vector2i:
	if marker == null or not PathDirection.is_valid(marker.marker_connection_direction):
		return Vector2i(-1, -1)
	return marker.grid_position + PathDirection.get_offset(marker.marker_connection_direction)


func get_terminal_port(marker: DungeonMapGraphNodeDocument) -> Vector3i:
	var path_position := get_connected_path_position(marker)
	if path_position == Vector2i(-1, -1):
		return Vector3i(-1, -1, 0)
	return Vector3i(
		path_position.x,
		path_position.y,
		PathDirection.get_opposite(marker.marker_connection_direction)
	)


func can_connect_direction(
	document: DungeonMapGraphDocument,
	marker: DungeonMapGraphNodeDocument,
	direction: int
) -> bool:
	if document == null or marker == null \
		or not _is_marker_node(marker) \
		or not PathDirection.is_valid(direction):
		return false
	var path_node := document.get_path_node_at(
		marker.grid_position + PathDirection.get_offset(direction)
	)
	return _get_path_definition(path_node) != null


func connect_to_existing_path(
	document: DungeonMapGraphDocument,
	marker: DungeonMapGraphNodeDocument
) -> void:
	if not _is_marker_node(marker) \
		or not PathDirection.is_valid(marker.marker_connection_direction):
		return
	var path_node := document.get_path_node_at(get_connected_path_position(marker))
	var definition := _get_path_definition(path_node)
	if definition == null:
		return
	_set_path_mask(
		path_node,
		definition.get_connection_mask() \
			| PathDirection.get_opposite(marker.marker_connection_direction)
	)


func connect_markers_to_added_path(
	document: DungeonMapGraphDocument,
	path_position: Vector2i
) -> void:
	for marker in document.nodes:
		if _is_marker_node(marker) \
			and get_connected_path_position(marker) == path_position:
			connect_to_existing_path(document, marker)


## Removes only the path arm owned by an off-path terminal marker.
## A marker placed over a path is an overlay, so removing it must preserve that path.
func disconnect_for_marker_removal(
	document: DungeonMapGraphDocument,
	marker: DungeonMapGraphNodeDocument
) -> void:
	if is_marker_over_path(document, marker):
		return
	disconnect_from_path(document, marker)


func is_marker_over_path(
	document: DungeonMapGraphDocument,
	marker: DungeonMapGraphNodeDocument
) -> bool:
	return document != null and marker != null \
		and _is_marker_node(marker) \
		and document.get_path_node_at(marker.grid_position) != null


func disconnect_from_path(
	document: DungeonMapGraphDocument,
	marker: DungeonMapGraphNodeDocument
) -> void:
	if not _is_marker_node(marker) \
		or not PathDirection.is_valid(marker.marker_connection_direction):
		return
	var path_node := document.get_path_node_at(get_connected_path_position(marker))
	var definition := _get_path_definition(path_node)
	if definition == null:
		return
	var next_mask := definition.get_connection_mask() \
		& ~PathDirection.get_opposite(marker.marker_connection_direction)
	if next_mask == 0:
		document.remove_node(path_node)
		return
	_set_path_mask(path_node, next_mask)


func _get_path_definition(node: DungeonMapGraphNodeDocument) -> PathPieceDefinition:
	if node == null or not DungeonMapGraphNodeKind.is_path_node(node.kind):
		return null
	return _path_piece_catalog.get_definition(node.path_piece_id)


func _is_marker_node(node: DungeonMapGraphNodeDocument) -> bool:
	return node != null \
		and DungeonMapGraphNodeKind.is_path_marker(node.kind) \
		and not (
			DungeonMapGraphNodeKind.is_objective_room(node.kind) \
			and RoomFootprint.is_valid_capacity(node.room_capacity)
		)


func _set_path_mask(node: DungeonMapGraphNodeDocument, connection_mask: int) -> void:
	var definition := _path_piece_catalog.get_definition_by_connection_mask(connection_mask)
	assert(definition != null, "path-marker connection mask is missing from the catalog")
	node.path_piece_id = definition.get_id()
