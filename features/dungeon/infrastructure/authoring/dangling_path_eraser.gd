class_name DanglingPathEraser
extends RefCounted

var _path_piece_catalog: PathPieceCatalog
var _facility_path_connection_policy: FacilityPathConnectionPolicy
var _path_marker_connection_policy: PathMarkerConnectionPolicy
var _room_path_connection_policy: RoomPathConnectionPolicy


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_path_piece_catalog = path_piece_catalog
	_facility_path_connection_policy = FacilityPathConnectionPolicy.new(path_piece_catalog)
	_path_marker_connection_policy = PathMarkerConnectionPolicy.new(path_piece_catalog)
	_room_path_connection_policy = RoomPathConnectionPolicy.new(path_piece_catalog)


func can_erase_at(document: DungeonMapGraphDocument, target_position: Vector2i) -> bool:
	return not _find_dangling_ports(document, target_position).is_empty()


func erase_at(document: DungeonMapGraphDocument, target_position: Vector2i) -> int:
	var dangling_ports := _find_dangling_ports(document, target_position)
	for port in dangling_ports:
		var source_position := Vector2i(port.x, port.y)
		var source := document.get_path_node_at(source_position)
		if source == null:
			continue
		var definition := _path_piece_catalog.get_definition(source.path_piece_id)
		if definition == null:
			continue
		var next_mask := definition.get_connection_mask() & ~port.z
		if next_mask == 0:
			document.remove_node(source)
			continue
		var next_definition := _path_piece_catalog.get_definition_by_connection_mask(next_mask)
		assert(next_definition != null, "erased path mask is missing from the catalog")
		source.path_piece_id = next_definition.get_id()
	return dangling_ports.size()


func create_preview_document(
	document: DungeonMapGraphDocument,
	target_position: Vector2i
) -> DungeonMapGraphDocument:
	if not can_erase_at(document, target_position):
		return null
	var preview := document.duplicate_document()
	erase_at(preview, target_position)
	return preview


func _find_dangling_ports(
	document: DungeonMapGraphDocument,
	target_position: Vector2i
) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	var allowed_terminal_ports := _collect_allowed_terminal_ports(document)
	for source in document.nodes:
		if not DungeonMapGraphNodeKind.is_path_node(source.kind):
			continue
		var definition := _path_piece_catalog.get_definition(source.path_piece_id)
		if definition == null:
			continue
		for direction in definition.get_connections():
			if source.grid_position + PathDirection.get_offset(direction) != target_position:
				continue
			var neighbor := document.get_path_node_at(target_position)
			var neighbor_definition := _path_piece_catalog.get_definition(neighbor.path_piece_id) \
				if neighbor != null else null
			if neighbor_definition != null \
				and neighbor_definition.has_connection(PathDirection.get_opposite(direction)):
				continue
			if Vector3i(source.grid_position.x, source.grid_position.y, direction) \
				in allowed_terminal_ports:
				continue
			result.append(Vector3i(source.grid_position.x, source.grid_position.y, direction))
	return result


func _collect_allowed_terminal_ports(document: DungeonMapGraphDocument) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for room in document.nodes:
		if not DungeonMapGraphNodeKind.is_room_node(room.kind):
			continue
		for connection in room.room_entrance_connections:
			var room_port := _room_path_connection_policy.get_terminal_port(
				document,
				room,
				connection
			)
			if room_port.z != 0 and room_port not in result:
				result.append(room_port)
	for facility in document.nodes:
		if facility.kind != DungeonMapGraphNodeKind.Value.FACILITY:
			continue
		result.append_array(_facility_path_connection_policy.get_connected_ports(
			document,
			facility.grid_position
		))
	for marker in document.nodes:
		if _path_marker_connection_policy.is_marker_connected(document, marker):
			result.append(_path_marker_connection_policy.get_terminal_port(marker))
	return result
