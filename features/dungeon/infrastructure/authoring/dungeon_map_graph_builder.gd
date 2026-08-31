class_name DungeonMapGraphBuilder
extends RefCounted

const ENTRANCE_BOUNDARY_POLICY := preload(
	"res://features/dungeon/infrastructure/authoring/entrance_boundary_policy.gd"
)

const ERROR_MAP_ID_REQUIRED := &"graph_map_id_required"
const ERROR_DISPLAY_NAME_KEY_REQUIRED := &"graph_display_name_key_required"
const ERROR_NODE_ID_REQUIRED := &"graph_node_id_required"
const ERROR_NODE_ID_DUPLICATED := &"graph_node_id_duplicated"
const ERROR_NODE_POSITION_DUPLICATED := &"graph_node_position_duplicated"
const ERROR_PATH_PIECE_UNKNOWN := &"graph_path_piece_unknown"
const ERROR_ROOM_CAPACITY_INVALID := &"graph_room_capacity_invalid"
const ERROR_ROOM_FOOTPRINT_OUT_OF_BOUNDS := &"graph_room_footprint_out_of_bounds"
const ERROR_ROOM_FOOTPRINT_OVERLAPPED := &"graph_room_footprint_overlapped"
const ERROR_ROOM_CLEARANCE_INVALID := &"graph_room_clearance_invalid"
const ERROR_ROOM_ENTRANCE_REQUIRED := &"graph_room_entrance_required"
const ERROR_ROOM_ENTRANCE_INVALID := &"graph_room_entrance_invalid"
const ERROR_ROOM_ENTRANCE_PORT_DUPLICATED := &"graph_room_entrance_port_duplicated"
const ERROR_ROOM_PASSAGE_LIMIT_EXCEEDED := &"graph_room_passage_limit_exceeded"
const ERROR_FACILITY_OVERLAPS_PATH := &"graph_facility_overlaps_path"
const ERROR_DEDICATED_FACILITY_ZONE_OUT_OF_BOUNDS := &"graph_dedicated_facility_zone_out_of_bounds"
const ERROR_PATH_MARKER_DIRECTION_INVALID := &"graph_path_marker_direction_invalid"
const ERROR_PATH_MARKER_DISCONNECTED := &"graph_path_marker_disconnected"
const ERROR_ENTRANCE_BOUNDARY_REQUIRED := &"graph_entrance_boundary_required"
const ERROR_ENTRANCE_REQUIRED := &"graph_entrance_required"
const ERROR_HERO_GUARD_REQUIRED := &"graph_hero_guard_required"
const ERROR_NEST_REQUIRED := &"graph_nest_required"
const ERROR_HERO_GUARD_DUPLICATED := &"graph_hero_guard_duplicated"
const ERROR_NEST_DUPLICATED := &"graph_nest_duplicated"
const ERROR_TILE_BUFF_POSITION_OUT_OF_BOUNDS := &"graph_tile_buff_position_out_of_bounds"
const ERROR_TILE_BUFF_POSITION_DUPLICATED := &"graph_tile_buff_position_duplicated"
const ERROR_TILE_BUFF_SET_EMPTY := &"graph_tile_buff_set_empty"
const ERROR_TILE_BUFF_ID_INVALID := &"graph_tile_buff_id_invalid"
const ERROR_TILE_BUFF_TYPE_INVALID := &"graph_tile_buff_type_invalid"
const ERROR_TILE_BUFF_DUPLICATED := &"graph_tile_buff_duplicated"
const ERROR_TILE_BUFF_PALETTE_ID_INVALID := &"graph_tile_buff_palette_id_invalid"
const ERROR_TILE_BUFF_PALETTE_ID_DUPLICATED := &"graph_tile_buff_palette_id_duplicated"
const DIAGONAL_TRAVEL_COST := 1.41421356237
const ROOM_ENTRANCE_TRAVEL_COST := 0.5
const FACILITY_CONTACT_TRAVEL_COST := 0.5

var _path_piece_catalog: PathPieceCatalog
var _facility_path_connection_policy: FacilityPathConnectionPolicy
var _path_marker_connection_policy: PathMarkerConnectionPolicy
var _room_placement_clearance_policy: RoomPlacementClearancePolicy
var _room_path_connection_policy: RoomPathConnectionPolicy
var _room_adjacency_policy: RoomAdjacencyPolicy
var _room_passage_limit_policy: RoomPassageLimitPolicy


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_path_piece_catalog = path_piece_catalog
	_facility_path_connection_policy = FacilityPathConnectionPolicy.new(path_piece_catalog)
	_path_marker_connection_policy = PathMarkerConnectionPolicy.new(path_piece_catalog)
	_room_placement_clearance_policy = RoomPlacementClearancePolicy.new(path_piece_catalog)
	_room_path_connection_policy = RoomPathConnectionPolicy.new(path_piece_catalog)
	_room_adjacency_policy = RoomAdjacencyPolicy.new(path_piece_catalog)
	_room_passage_limit_policy = RoomPassageLimitPolicy.new(path_piece_catalog)


## Edges are always derived from reciprocal ports, never edited independently.
func rebuild_edges(document: DungeonMapGraphDocument) -> void:
	document.edges.clear()
	for from_index in range(document.nodes.size()):
		var from_node := document.nodes[from_index]
		if not _is_traversable(from_node):
			continue
		var from_piece := _path_piece_catalog.get_definition(from_node.path_piece_id)
		if from_piece == null or from_piece.is_blocker():
			continue
		for direction in from_piece.get_connections():
			var neighbor_position := from_node.grid_position + PathDirection.get_offset(direction)
			var to_index := _find_path_node_index_at(document, neighbor_position)
			if to_index <= from_index:
				continue
			var to_node := document.nodes[to_index]
			if not _is_traversable(to_node):
				continue
			var to_piece := _path_piece_catalog.get_definition(to_node.path_piece_id)
			if to_piece == null or not to_piece.has_connection(PathDirection.get_opposite(direction)):
				continue
			var edge := DungeonMapGraphEdgeDocument.new()
			edge.from_node_id = from_node.id
			edge.to_node_id = to_node.id
			edge.travel_cost = DIAGONAL_TRAVEL_COST if _is_diagonal(direction) else 1.0
			document.edges.append(edge)
	_rebuild_room_path_edges(document)
	_rebuild_room_adjacency_edges(document)
	_rebuild_facility_path_edges(document)


func validate(document: DungeonMapGraphDocument) -> DungeonMapGraphValidationResult:
	rebuild_edges(document)
	var errors: Array[StringName] = []
	var invalid_positions: Array[Vector2i] = []
	if document.map_id.is_empty():
		_append_error(errors, ERROR_MAP_ID_REQUIRED)
	if document.display_name_key.is_empty():
		_append_error(errors, ERROR_DISPLAY_NAME_KEY_REQUIRED)
	_validate_nodes(document, errors, invalid_positions)
	_validate_tile_buff_palette(document, errors)
	_validate_tile_buffs(document, errors, invalid_positions)
	_validate_dedicated_facility_zone(document, errors)

	var placements: Array[PathPiecePlacementState] = []
	var entrance_positions: Array[Vector2i] = []
	var hero_guard_position := Vector2i(-1, -1)
	var nest_position := Vector2i(-1, -1)
	var hero_guard: DungeonMapGraphNodeDocument = null
	var nest: DungeonMapGraphNodeDocument = null
	var hero_guard_count := 0
	var nest_count := 0
	for node in document.nodes:
		match node.kind:
			DungeonMapGraphNodeKind.Value.ENTRANCE:
				entrance_positions.append(
					_path_marker_connection_policy.get_connected_path_position(node)
				)
			DungeonMapGraphNodeKind.Value.HERO_GUARD:
				hero_guard = node
				hero_guard_position = _get_first_reachable_path_position(document, node) \
					if _is_valid_room(node) \
					else _path_marker_connection_policy.get_connected_path_position(node)
				hero_guard_count += 1
			DungeonMapGraphNodeKind.Value.NEST:
				nest = node
				nest_position = _get_first_reachable_path_position(document, node) \
					if _is_valid_room(node) \
					else _path_marker_connection_policy.get_connected_path_position(node)
				nest_count += 1
		if not _is_traversable(node):
			continue
		var definition := _path_piece_catalog.get_definition(node.path_piece_id)
		if definition == null:
			continue
		placements.append(PathPiecePlacementState.new(node.grid_position, definition, true))

	if entrance_positions.is_empty():
		_append_error(errors, ERROR_ENTRANCE_REQUIRED)
	if hero_guard == null:
		_append_error(errors, ERROR_HERO_GUARD_REQUIRED)
	if nest == null:
		_append_error(errors, ERROR_NEST_REQUIRED)
	if hero_guard_count > 1:
		_append_error(errors, ERROR_HERO_GUARD_DUPLICATED)
	if nest_count > 1:
		_append_error(errors, ERROR_NEST_DUPLICATED)
	if entrance_positions.is_empty() or hero_guard == null or nest == null:
		return DungeonMapGraphValidationResult.new(errors, invalid_positions)

	var layout := DungeonPathLayoutState.new(
		document.grid_size,
		placements,
		entrance_positions,
		hero_guard_position,
		nest_position,
		_collect_allowed_terminal_ports(document)
	)
	var path_validation := DungeonPathLayoutValidator.new().validate_structure(layout)
	for error in path_validation.get_errors():
		_append_error(errors, error)
	for position in path_validation.get_invalid_positions():
		_append_position(invalid_positions, position)
	_validate_required_graph_paths(
		document,
		entrance_positions,
		hero_guard,
		nest,
		errors,
		invalid_positions
	)
	return DungeonMapGraphValidationResult.new(errors, invalid_positions)


func _validate_tile_buffs(
	document: DungeonMapGraphDocument,
	errors: Array[StringName],
	invalid_positions: Array[Vector2i]
) -> void:
	var positions: Array[Vector2i] = []
	for tile_buff_set in document.tile_buff_sets:
		var position := tile_buff_set.grid_position
		if position.x < 0 or position.y < 0 \
			or position.x >= document.grid_size.x \
			or position.y >= document.grid_size.y:
			_append_error(errors, ERROR_TILE_BUFF_POSITION_OUT_OF_BOUNDS)
			_append_position(invalid_positions, position)
		if position in positions:
			_append_error(errors, ERROR_TILE_BUFF_POSITION_DUPLICATED)
			_append_position(invalid_positions, position)
		else:
			positions.append(position)
		if tile_buff_set.is_empty():
			_append_error(errors, ERROR_TILE_BUFF_SET_EMPTY)
			_append_position(invalid_positions, position)
		for buff_index in range(tile_buff_set.buffs.size()):
			var buff := tile_buff_set.buffs[buff_index]
			if buff.buff_id.is_empty():
				_append_error(errors, ERROR_TILE_BUFF_ID_INVALID)
				_append_position(invalid_positions, position)
			if not DungeonMapTileBuffType.is_valid(buff.buff_type):
				_append_error(errors, ERROR_TILE_BUFF_TYPE_INVALID)
				_append_position(invalid_positions, position)
			for previous_index in range(buff_index):
				var previous_buff := tile_buff_set.buffs[previous_index]
				if previous_buff.buff_id == buff.buff_id \
					and previous_buff.buff_type == buff.buff_type:
					_append_error(errors, ERROR_TILE_BUFF_DUPLICATED)
					_append_position(invalid_positions, position)
					break


func _validate_tile_buff_palette(
	document: DungeonMapGraphDocument,
	errors: Array[StringName]
) -> void:
	var visited_ids: Array[StringName] = []
	for buff_id in document.tile_buff_palette_ids:
		if buff_id.is_empty():
			_append_error(errors, ERROR_TILE_BUFF_PALETTE_ID_INVALID)
		elif buff_id in visited_ids:
			_append_error(errors, ERROR_TILE_BUFF_PALETTE_ID_DUPLICATED)
		else:
			visited_ids.append(buff_id)


func _validate_dedicated_facility_zone(
	document: DungeonMapGraphDocument,
	errors: Array[StringName]
) -> void:
	var zone := document.dedicated_facility_zone
	if zone.size == Vector2i.ZERO:
		return
	var zone_end := zone.position + zone.size
	if zone.size.x <= 0 or zone.size.y <= 0 \
		or zone.position.x < 0 or zone.position.y < 0 \
		or zone_end.x > document.grid_size.x or zone_end.y > document.grid_size.y:
		_append_error(errors, ERROR_DEDICATED_FACILITY_ZONE_OUT_OF_BOUNDS)


func _validate_required_graph_paths(
	document: DungeonMapGraphDocument,
	entrance_positions: Array[Vector2i],
	hero_guard: DungeonMapGraphNodeDocument,
	nest: DungeonMapGraphNodeDocument,
	errors: Array[StringName],
	invalid_positions: Array[Vector2i]
) -> void:
	if hero_guard == null or nest == null:
		return
	for entrance_position in entrance_positions:
		var entrance := document.get_path_node_at(entrance_position)
		if entrance == null:
			continue
		var hero_target_id := hero_guard.id
		var nest_target_id := nest.id
		var excluded_hero_id := hero_guard.id
		if not _is_valid_room(hero_guard):
			var hero_path := document.get_path_node_at(
				_path_marker_connection_policy.get_connected_path_position(hero_guard)
			)
			if hero_path == null:
				continue
			hero_target_id = hero_path.id
			excluded_hero_id = hero_path.id
		if not _is_valid_room(nest):
			var nest_path := document.get_path_node_at(
				_path_marker_connection_policy.get_connected_path_position(nest)
			)
			if nest_path == null:
				continue
			nest_target_id = nest_path.id
		if not _has_graph_path(document, entrance.id, nest_target_id, &""):
			_append_error(errors, DungeonPathLayoutValidator.ERROR_ENTRANCE_DISCONNECTED)
			_append_position(invalid_positions, entrance_position)
		if not _has_graph_path(document, entrance.id, hero_target_id, &""):
			_append_error(errors, DungeonPathLayoutValidator.ERROR_HERO_GUARD_UNREACHABLE)
			_append_position(invalid_positions, hero_guard.grid_position)
		if _has_graph_path(document, entrance.id, nest_target_id, excluded_hero_id):
			_append_error(errors, DungeonPathLayoutValidator.ERROR_NEST_BYPASSES_HERO)
			_append_position(invalid_positions, hero_guard.grid_position)


func _has_graph_path(
	document: DungeonMapGraphDocument,
	start_node_id: StringName,
	target_node_id: StringName,
	excluded_node_id: StringName
) -> bool:
	if start_node_id == excluded_node_id or target_node_id == excluded_node_id:
		return false
	var visited: Array[StringName] = [start_node_id]
	var queue: Array[StringName] = [start_node_id]
	var cursor := 0
	while cursor < queue.size():
		var current_node_id := queue[cursor]
		cursor += 1
		if current_node_id == target_node_id:
			return true
		for edge in document.edges:
			var neighbor_id: StringName = &""
			if edge.from_node_id == current_node_id:
				neighbor_id = edge.to_node_id
			elif edge.to_node_id == current_node_id:
				neighbor_id = edge.from_node_id
			if neighbor_id.is_empty() or neighbor_id == excluded_node_id \
				or neighbor_id in visited or not _is_route_node(document, neighbor_id):
				continue
			visited.append(neighbor_id)
			queue.append(neighbor_id)
	return false


func _is_route_node(document: DungeonMapGraphDocument, node_id: StringName) -> bool:
	var node := document.get_node_by_id(node_id)
	return node != null and (
		DungeonMapGraphNodeKind.is_path_node(node.kind) \
		or DungeonMapGraphNodeKind.is_room_node(node.kind)
	)


func _validate_nodes(
	document: DungeonMapGraphDocument,
	errors: Array[StringName],
	invalid_positions: Array[Vector2i]
) -> void:
	var ids: Array[StringName] = []
	var path_positions: Array[Vector2i] = []
	var non_path_positions: Array[Vector2i] = []
	for node in document.nodes:
		if node.id.is_empty():
			_append_error(errors, ERROR_NODE_ID_REQUIRED)
			_append_position(invalid_positions, node.grid_position)
		if node.id in ids:
			_append_error(errors, ERROR_NODE_ID_DUPLICATED)
			_append_position(invalid_positions, node.grid_position)
		var position_layer := path_positions \
			if _is_traversable(node) else non_path_positions
		if node.grid_position in position_layer:
			_append_error(errors, ERROR_NODE_POSITION_DUPLICATED)
			_append_position(invalid_positions, node.grid_position)
		ids.append(node.id)
		position_layer.append(node.grid_position)
		if _is_traversable(node) and not _path_piece_catalog.has_definition(node.path_piece_id):
			_append_error(errors, ERROR_PATH_PIECE_UNKNOWN)
			_append_position(invalid_positions, node.grid_position)
		var requires_room_capacity := node.kind == DungeonMapGraphNodeKind.Value.ROOM \
			or (DungeonMapGraphNodeKind.is_objective_room(node.kind) \
				and node.room_capacity != 0)
		if requires_room_capacity and not RoomFootprint.is_valid_capacity(
			node.room_capacity
		):
			_append_error(errors, ERROR_ROOM_CAPACITY_INVALID)
			_append_position(invalid_positions, node.grid_position)
		elif DungeonMapGraphNodeKind.is_room_node(node.kind) \
			and RoomFootprint.is_valid_capacity(node.room_capacity):
			var room_anchor := RoomFootprint.resolve_anchor_subcell(
				node.grid_position,
				node.room_subcell_position
			)
			if not RoomFootprint.is_inside_map(room_anchor, node.room_capacity, document.grid_size):
				_append_error(errors, ERROR_ROOM_FOOTPRINT_OUT_OF_BOUNDS)
				_append_position(invalid_positions, node.grid_position)
	_validate_room_overlaps(document, errors, invalid_positions)
	_validate_room_clearance_and_entrances(document, errors, invalid_positions)
	_validate_facilities(document, errors, invalid_positions)
	_validate_path_markers(document, errors, invalid_positions)


func _validate_facilities(
	document: DungeonMapGraphDocument,
	errors: Array[StringName],
	invalid_positions: Array[Vector2i]
) -> void:
	for facility in document.nodes:
		if facility.kind != DungeonMapGraphNodeKind.Value.FACILITY:
			continue
		if document.get_path_node_at(facility.grid_position) != null:
			_append_error(errors, ERROR_FACILITY_OVERLAPS_PATH)
			_append_position(invalid_positions, facility.grid_position)


func _validate_path_markers(
	document: DungeonMapGraphDocument,
	errors: Array[StringName],
	invalid_positions: Array[Vector2i]
) -> void:
	for marker in document.nodes:
		if not DungeonMapGraphNodeKind.is_path_marker(marker.kind):
			continue
		if _is_valid_room(marker):
			continue
		if marker.kind == DungeonMapGraphNodeKind.Value.ENTRANCE \
			and not ENTRANCE_BOUNDARY_POLICY.is_on_boundary(
				marker.grid_position,
				document.grid_size
			):
			_append_error(errors, ERROR_ENTRANCE_BOUNDARY_REQUIRED)
			_append_position(invalid_positions, marker.grid_position)
		if not PathDirection.is_valid(marker.marker_connection_direction):
			_append_error(errors, ERROR_PATH_MARKER_DIRECTION_INVALID)
			_append_position(invalid_positions, marker.grid_position)
			continue
		if not _path_marker_connection_policy.is_marker_connected(document, marker):
			_append_error(errors, ERROR_PATH_MARKER_DISCONNECTED)
			_append_position(invalid_positions, marker.grid_position)


func _validate_room_clearance_and_entrances(
	document: DungeonMapGraphDocument,
	errors: Array[StringName],
	invalid_positions: Array[Vector2i]
) -> void:
	for room in document.nodes:
		if not _is_valid_room(room):
			continue
		var room_anchor := RoomFootprint.resolve_anchor_subcell(
			room.grid_position,
			room.room_subcell_position
		)
		if not _room_placement_clearance_policy.can_place(
			document,
			room_anchor,
			room.room_capacity,
			room.id
		):
			_append_error(errors, ERROR_ROOM_CLEARANCE_INVALID)
			_append_position(invalid_positions, room.grid_position)
		var adjacency_directions := _room_adjacency_policy.get_connected_directions(
			document,
			room.id
		)
		if not _room_passage_limit_policy.is_within_limit(document, room):
			_append_error(errors, ERROR_ROOM_PASSAGE_LIMIT_EXCEEDED)
			_append_position(invalid_positions, room.grid_position)
		if room.room_entrance_connections.is_empty() and adjacency_directions.is_empty():
			_append_error(errors, ERROR_ROOM_ENTRANCE_REQUIRED)
			_append_position(invalid_positions, room.grid_position)
			continue
		var used_directions := adjacency_directions
		for connection in room.room_entrance_connections:
			if connection.port_direction in used_directions:
				_append_error(errors, ERROR_ROOM_ENTRANCE_PORT_DUPLICATED)
				_append_position(invalid_positions, room.grid_position)
			else:
				used_directions.append(connection.port_direction)
			if not _room_path_connection_policy.is_connection_valid(
				document,
				room,
				connection
			):
				_append_error(errors, ERROR_ROOM_ENTRANCE_INVALID)
				_append_position(invalid_positions, room.grid_position)


func _validate_room_overlaps(
	document: DungeonMapGraphDocument,
	errors: Array[StringName],
	invalid_positions: Array[Vector2i]
) -> void:
	for first_index in range(document.nodes.size()):
		var first := document.nodes[first_index]
		if not _is_valid_room(first):
			continue
		var first_anchor := RoomFootprint.resolve_anchor_subcell(
			first.grid_position,
			first.room_subcell_position
		)
		for second_index in range(first_index + 1, document.nodes.size()):
			var second := document.nodes[second_index]
			if not _is_valid_room(second):
				continue
			var second_anchor := RoomFootprint.resolve_anchor_subcell(
				second.grid_position,
				second.room_subcell_position
			)
			if not RoomFootprint.overlaps(
				first_anchor,
				first.room_capacity,
				second_anchor,
				second.room_capacity
			):
				continue
			_append_error(errors, ERROR_ROOM_FOOTPRINT_OVERLAPPED)
			_append_position(invalid_positions, first.grid_position)
			_append_position(invalid_positions, second.grid_position)


func _rebuild_room_path_edges(document: DungeonMapGraphDocument) -> void:
	for room in document.nodes:
		if not _is_valid_room(room):
			continue
		for connection in room.room_entrance_connections:
			if not _room_path_connection_policy.is_connection_valid(
				document,
				room,
				connection
			):
				continue
			var path_node := document.get_node_by_id(connection.path_node_id)
			var edge := DungeonMapGraphEdgeDocument.new()
			edge.from_node_id = room.id
			edge.to_node_id = path_node.id
			edge.travel_cost = ROOM_ENTRANCE_TRAVEL_COST
			document.edges.append(edge)


func _rebuild_room_adjacency_edges(document: DungeonMapGraphDocument) -> void:
	for connection in _room_adjacency_policy.get_connections(document):
		var edge := DungeonMapGraphEdgeDocument.new()
		edge.from_node_id = connection.first_room_id
		edge.to_node_id = connection.second_room_id
		edge.travel_cost = ROOM_ENTRANCE_TRAVEL_COST
		document.edges.append(edge)


func _rebuild_facility_path_edges(document: DungeonMapGraphDocument) -> void:
	for facility in document.nodes:
		if facility.kind != DungeonMapGraphNodeKind.Value.FACILITY:
			continue
		for port in _facility_path_connection_policy.get_connected_ports(
			document,
			facility.grid_position
		):
			var path_node := document.get_path_node_at(Vector2i(port.x, port.y))
			if path_node == null:
				continue
			var edge := DungeonMapGraphEdgeDocument.new()
			edge.from_node_id = facility.id
			edge.to_node_id = path_node.id
			edge.travel_cost = FACILITY_CONTACT_TRAVEL_COST
			document.edges.append(edge)


func _collect_allowed_terminal_ports(document: DungeonMapGraphDocument) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for room in document.nodes:
		if not _is_valid_room(room):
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
		for port in _facility_path_connection_policy.get_connected_ports(
			document,
			facility.grid_position
		):
			if port not in result:
				result.append(port)
	for marker in document.nodes:
		if _is_valid_room(marker):
			continue
		if not _path_marker_connection_policy.is_marker_connected(document, marker):
			continue
		var marker_port := _path_marker_connection_policy.get_terminal_port(marker)
		if marker_port not in result:
			result.append(marker_port)
	return result
func _is_valid_room(node: DungeonMapGraphNodeDocument) -> bool:
	return DungeonMapGraphNodeKind.is_room_node(node.kind) \
		and node.room_capacity in PackedInt32Array([1, 3, 5])


func _get_first_reachable_path_position(
	document: DungeonMapGraphDocument,
	room: DungeonMapGraphNodeDocument
) -> Vector2i:
	var visited: Array[StringName] = [room.id]
	var queue: Array[StringName] = [room.id]
	var cursor := 0
	while cursor < queue.size():
		var current_id := queue[cursor]
		cursor += 1
		var current := document.get_node_by_id(current_id)
		if current != null and DungeonMapGraphNodeKind.is_path_node(current.kind):
			return current.grid_position
		for edge in document.edges:
			var neighbor_id: StringName = &""
			if edge.from_node_id == current_id:
				neighbor_id = edge.to_node_id
			elif edge.to_node_id == current_id:
				neighbor_id = edge.from_node_id
			if neighbor_id.is_empty() or neighbor_id in visited:
				continue
			visited.append(neighbor_id)
			queue.append(neighbor_id)
	return Vector2i(-1, -1)


func _find_path_node_index_at(document: DungeonMapGraphDocument, grid_position: Vector2i) -> int:
	for index in range(document.nodes.size()):
		if document.nodes[index].grid_position == grid_position \
			and _is_traversable(document.nodes[index]):
			return index
	return -1


func _is_traversable(node: DungeonMapGraphNodeDocument) -> bool:
	return DungeonMapGraphNodeKind.is_path_node(node.kind)


func _is_diagonal(direction: int) -> bool:
	return direction in PackedInt32Array([
		PathDirection.Value.NORTH_EAST,
		PathDirection.Value.SOUTH_EAST,
		PathDirection.Value.SOUTH_WEST,
		PathDirection.Value.NORTH_WEST,
	])


func _append_error(errors: Array[StringName], error_code: StringName) -> void:
	if error_code not in errors:
		errors.append(error_code)


func _append_position(positions: Array[Vector2i], position: Vector2i) -> void:
	if position not in positions:
		positions.append(position)
