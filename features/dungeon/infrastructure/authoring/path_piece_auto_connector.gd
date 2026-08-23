class_name PathPieceAutoConnector
extends RefCounted

var _path_piece_catalog: PathPieceCatalog
var _path_marker_connection_policy: PathMarkerConnectionPolicy


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_path_piece_catalog = path_piece_catalog
	_path_marker_connection_policy = PathMarkerConnectionPolicy.new(path_piece_catalog)


func connect_added_piece(
	document: DungeonMapGraphDocument,
	grid_position: Vector2i
) -> void:
	var source := document.get_path_node_at(grid_position)
	var source_definition := _get_definition(source)
	if source_definition == null:
		return
	for direction in source_definition.get_connections():
		var neighbor_position := grid_position + PathDirection.get_offset(direction)
		var neighbor := document.get_path_node_at(neighbor_position)
		var neighbor_definition := _get_definition(neighbor)
		if neighbor_definition == null:
			continue
		var required_direction := PathDirection.get_opposite(direction)
		var next_mask := neighbor_definition.get_connection_mask() | required_direction
		_set_connection_mask(neighbor, next_mask)
	_path_marker_connection_policy.connect_markers_to_added_path(document, grid_position)


func disconnect_removed_piece(
	document: DungeonMapGraphDocument,
	removed_node: DungeonMapGraphNodeDocument
) -> void:
	var removed_definition := _get_definition(removed_node)
	if removed_definition == null:
		return
	for direction in removed_definition.get_connections():
		var neighbor_position := removed_node.grid_position + PathDirection.get_offset(direction)
		var neighbor := document.get_path_node_at(neighbor_position)
		var neighbor_definition := _get_definition(neighbor)
		if neighbor_definition == null:
			continue
		var removed_direction := PathDirection.get_opposite(direction)
		var next_mask := neighbor_definition.get_connection_mask() & ~removed_direction
		if next_mask == 0:
			if neighbor.kind == DungeonMapGraphNodeKind.Value.PATH:
				document.remove_node(neighbor)
			continue
		_set_connection_mask(neighbor, next_mask)


func _get_definition(node: DungeonMapGraphNodeDocument) -> PathPieceDefinition:
	if node == null or not DungeonMapGraphNodeKind.is_path_node(node.kind):
		return null
	return _path_piece_catalog.get_definition(node.path_piece_id)


func _set_connection_mask(node: DungeonMapGraphNodeDocument, connection_mask: int) -> void:
	var definition := _path_piece_catalog.get_definition_by_connection_mask(connection_mask)
	assert(definition != null, "auto-connected path mask is missing from the catalog")
	node.path_piece_id = definition.get_id()
