extends SceneTree

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("run_tests")


func run_tests() -> void:
	_test_graph_edges_are_derived_from_reciprocal_path_ports()
	_test_diagonal_edges_keep_diagonal_travel_cost()
	_test_diagonal_cross_variants_are_authored()
	_test_dangling_path_eraser_removes_one_arm()
	_test_invalid_graph_is_rejected()
	_test_invalid_room_capacity_is_rejected()
	_test_out_of_bounds_room_footprint_is_rejected()
	_test_room_path_contact_creates_graph_edge()
	_test_replacing_path_removes_room_facing_connection()
	_test_rooms_bridge_required_route_validation()
	_test_room_connected_path_ports_are_not_dangling()
	_test_room_passage_is_limited_to_half_cell()
	_test_facility_requires_a_dedicated_connected_cell()
	_test_room_overlap_rejects_area_but_allows_boundary_touch()
	_test_room_adjacency_uses_actual_passage_distance()
	_test_path_piece_auto_connection_is_symmetric()
	_test_graph_document_round_trip()
	await _test_editor_scene_opens_with_valid_default_map()

	if _failures.is_empty():
		print("MAP_EDITOR_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _test_graph_edges_are_derived_from_reciprocal_path_ports() -> void:
	var document := _create_straight_document()
	var builder := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new())
	builder.rebuild_edges(document)
	_expect(document.edges.size() == 4, "five connected nodes must produce four graph edges")
	_expect(builder.validate(document).is_valid(), "straight graph document must be valid")


func _test_diagonal_edges_keep_diagonal_travel_cost() -> void:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(5, 5)
	for index in range(3):
		var node := DungeonMapGraphNodeDocument.new()
		node.id = StringName("diagonal_%d" % index)
		node.grid_position = Vector2i(index + 1, index + 1)
		node.path_piece_id = PrototypePathPieceCatalog.DIAGONAL_NW_SE_ID
		node.kind = DungeonMapGraphNodeKind.Value.PATH
		document.nodes.append(node)
	_add_path_marker(
		document,
		&"diagonal_entrance",
		Vector2i.ZERO,
		DungeonMapGraphNodeKind.Value.ENTRANCE,
		PathDirection.Value.SOUTH_EAST
	)
	_add_path_marker(
		document,
		&"diagonal_hero",
		Vector2i.ONE,
		DungeonMapGraphNodeKind.Value.HERO_GUARD,
		PathDirection.Value.SOUTH_EAST
	)
	_add_path_marker(
		document,
		&"diagonal_nest",
		Vector2i(4, 4),
		DungeonMapGraphNodeKind.Value.NEST,
		PathDirection.Value.NORTH_WEST
	)
	var builder := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new())
	builder.rebuild_edges(document)
	_expect(document.edges.size() == 2, "three diagonal nodes must produce two edges")
	_expect(is_equal_approx(document.edges[0].travel_cost, sqrt(2.0)), "diagonal edge cost must be square root of two")
	_expect(builder.validate(document).is_valid(), "diagonal graph document must be valid")


func _test_diagonal_cross_variants_are_authored() -> void:
	var catalog := PrototypePathPieceCatalog.new()
	var expected_ids: Array[StringName] = [
		PrototypePathPieceCatalog.DIAGONAL_T_WITHOUT_NORTH_EAST_ID,
		PrototypePathPieceCatalog.DIAGONAL_T_WITHOUT_SOUTH_EAST_ID,
		PrototypePathPieceCatalog.DIAGONAL_T_WITHOUT_SOUTH_WEST_ID,
		PrototypePathPieceCatalog.DIAGONAL_T_WITHOUT_NORTH_WEST_ID,
		PrototypePathPieceCatalog.DIAGONAL_CORNER_NORTH_ID,
		PrototypePathPieceCatalog.DIAGONAL_CORNER_EAST_ID,
		PrototypePathPieceCatalog.DIAGONAL_CORNER_SOUTH_ID,
		PrototypePathPieceCatalog.DIAGONAL_CORNER_WEST_ID,
		PrototypePathPieceCatalog.DIAGONAL_JUNCTION_NORTH_ID,
		PrototypePathPieceCatalog.DIAGONAL_JUNCTION_EAST_ID,
		PrototypePathPieceCatalog.DIAGONAL_JUNCTION_SOUTH_ID,
		PrototypePathPieceCatalog.DIAGONAL_JUNCTION_WEST_ID,
	]
	var palette_ids: Array[StringName] = []
	for definition in catalog.get_palette_definitions():
		palette_ids.append(definition.get_id())
	for piece_id in expected_ids:
		_expect(piece_id in palette_ids, "diagonal cross variant is hidden from the node list: %s" % piece_id)
	var north_corner := catalog.get_definition(PrototypePathPieceCatalog.DIAGONAL_CORNER_NORTH_ID)
	_expect(
		north_corner != null and north_corner.get_connections() == PackedInt32Array([
			PathDirection.Value.NORTH_EAST,
			PathDirection.Value.NORTH_WEST,
		]),
		"upper diagonal corner does not contain exactly the two upper X arms"
	)
	var east_junction := catalog.get_definition(
		PrototypePathPieceCatalog.DIAGONAL_JUNCTION_EAST_ID
	)
	_expect(
		east_junction != null and east_junction.get_connections() == PackedInt32Array([
			PathDirection.Value.EAST,
			PathDirection.Value.SOUTH_WEST,
			PathDirection.Value.NORTH_WEST,
		]),
		">- junction does not contain the upper-left, lower-left, and right arms"
	)
	var endpoint_ids: Array[StringName] = [
		PrototypePathPieceCatalog.END_NORTH_ID,
		PrototypePathPieceCatalog.END_NORTH_EAST_ID,
		PrototypePathPieceCatalog.END_EAST_ID,
		PrototypePathPieceCatalog.END_SOUTH_EAST_ID,
		PrototypePathPieceCatalog.END_SOUTH_ID,
		PrototypePathPieceCatalog.END_SOUTH_WEST_ID,
		PrototypePathPieceCatalog.END_WEST_ID,
		PrototypePathPieceCatalog.END_NORTH_WEST_ID,
	]
	for endpoint_id in endpoint_ids:
		_expect(endpoint_id not in palette_ids, "endpoint path is still exposed in the node list: %s" % endpoint_id)


func _test_dangling_path_eraser_removes_one_arm() -> void:
	var catalog := PrototypePathPieceCatalog.new()
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(5, 4)
	var branch := DungeonMapGraphNodeDocument.new()
	branch.id = &"diagonal_branch"
	branch.grid_position = Vector2i(2, 1)
	branch.kind = DungeonMapGraphNodeKind.Value.PATH
	branch.path_piece_id = PrototypePathPieceCatalog.DIAGONAL_T_WITHOUT_SOUTH_EAST_ID
	document.nodes.append(branch)
	var eraser := DanglingPathEraser.new(catalog)
	var dangling_position := Vector2i(1, 2)
	_expect(eraser.can_erase_at(document, dangling_position), "eraser did not recognize a red dangling path cell")
	var preview := eraser.create_preview_document(document, dangling_position)
	_expect(preview != null, "eraser did not create a result preview")
	_expect(
		document.get_path_node_at(branch.grid_position).path_piece_id \
			== PrototypePathPieceCatalog.DIAGONAL_T_WITHOUT_SOUTH_EAST_ID,
		"eraser preview mutated the authored document"
	)
	_expect(
		preview != null and preview.get_path_node_at(branch.grid_position).path_piece_id \
			== PrototypePathPieceCatalog.DIAGONAL_CORNER_NORTH_ID,
		"erasing the lower-left arm did not preview an upper diagonal corner"
	)
	_expect(eraser.erase_at(document, dangling_position) == 1, "eraser did not remove exactly one dangling arm")
	_expect(
		document.get_path_node_at(branch.grid_position).path_piece_id \
			== PrototypePathPieceCatalog.DIAGONAL_CORNER_NORTH_ID,
		"eraser did not commit the previewed diagonal corner"
	)


func _test_invalid_graph_is_rejected() -> void:
	var document := _create_straight_document()
	document.nodes[2].path_piece_id = PrototypePathPieceCatalog.VERTICAL_ID
	var builder := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new())
	builder.rebuild_edges(document)
	var result := builder.validate(document)
	_expect(not result.is_valid(), "graph with a mismatched path piece was accepted")
	_expect(
		result.has_error(DungeonPathLayoutValidator.ERROR_CONNECTION_DANGLING),
		"mismatched graph did not report a dangling connection"
	)


func _test_invalid_room_capacity_is_rejected() -> void:
	var document := _create_straight_document()
	var room := DungeonMapGraphNodeDocument.new()
	room.id = &"invalid_room"
	room.grid_position = Vector2i(2, 0)
	room.path_piece_id = &""
	room.kind = DungeonMapGraphNodeKind.Value.ROOM
	room.room_capacity = 9
	document.nodes.append(room)
	var result := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new()).validate(document)
	_expect(not result.is_valid(), "removed nine-unit room capacity was accepted")
	_expect(
		result.has_error(DungeonMapGraphBuilder.ERROR_ROOM_CAPACITY_INVALID),
		"invalid room capacity error was not reported"
	)


func _test_out_of_bounds_room_footprint_is_rejected() -> void:
	var document := _create_straight_document()
	var room := DungeonMapGraphNodeDocument.new()
	room.id = &"out_of_bounds_room"
	room.grid_position = Vector2i(4, 2)
	room.path_piece_id = &""
	room.kind = DungeonMapGraphNodeKind.Value.ROOM
	room.room_capacity = 5
	room.room_subcell_position = Vector2i(9, 5)
	document.nodes.append(room)
	var result := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new()).validate(document)
	_expect(
		result.has_error(DungeonMapGraphBuilder.ERROR_ROOM_FOOTPRINT_OUT_OF_BOUNDS),
		"room footprint outside the quarter-cell grid was accepted"
	)


func _test_room_path_contact_creates_graph_edge() -> void:
	var catalog := PrototypePathPieceCatalog.new()
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(6, 6)
	var path := DungeonMapGraphNodeDocument.new()
	path.id = &"explicit_path"
	path.grid_position = Vector2i(1, 2)
	path.path_piece_id = PrototypePathPieceCatalog.VERTICAL_ID
	path.kind = DungeonMapGraphNodeKind.Value.PATH
	document.nodes.append(path)
	var room := DungeonMapGraphNodeDocument.new()
	room.id = &"explicit_room"
	room.grid_position = Vector2i(2, 2)
	room.kind = DungeonMapGraphNodeKind.Value.ROOM
	room.room_capacity = 1
	room.room_subcell_position = Vector2i(4, 4)
	document.nodes.append(room)
	var builder := DungeonMapGraphBuilder.new(catalog)
	builder.rebuild_edges(document)
	_expect(document.edges.is_empty(), "room-path proximity created an automatic graph edge")
	_add_room_entrance(room, PathDirection.Value.WEST, path.id)
	builder.rebuild_edges(document)
	_expect(document.edges.size() == 1, "an explicit room entrance did not create one graph edge")
	if not document.edges.is_empty():
		_expect(
			document.edges[0].from_node_id == room.id \
				and document.edges[0].to_node_id == path.id,
			"explicit room entrance edge connected the wrong nodes"
		)


func _test_replacing_path_removes_room_facing_connection() -> void:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(6, 6)
	var room := DungeonMapGraphNodeDocument.new()
	room.id = &"replaced_path_room"
	room.grid_position = Vector2i(1, 1)
	room.kind = DungeonMapGraphNodeKind.Value.ROOM
	room.room_capacity = 1
	room.room_subcell_position = Vector2i(2, 2)
	document.nodes.append(room)
	var path := DungeonMapGraphNodeDocument.new()
	path.id = &"replaced_room_path"
	path.grid_position = Vector2i(2, 1)
	path.kind = DungeonMapGraphNodeKind.Value.PATH
	path.path_piece_id = PrototypePathPieceCatalog.HORIZONTAL_ID
	document.nodes.append(path)
	_add_room_entrance(room, PathDirection.Value.EAST, path.id)
	var canvas := MapEditorCanvas.new()
	canvas.set_path_piece_catalog(PrototypePathPieceCatalog.new())
	canvas.set_document(document)
	var preview := canvas.create_path_change_preview_document(
		path.grid_position,
		DungeonMapGraphNodeKind.Value.PATH,
		PrototypePathPieceCatalog.CORNER_EAST_SOUTH_ID
	)
	var preview_room: DungeonMapGraphNodeDocument = preview.get_node_by_id(room.id) \
		if preview != null else null
	_expect(
		preview_room != null and preview_room.room_entrance_connections.is_empty(),
		"path replacement preview did not show the room connection being removed"
	)
	canvas.free()
	path.path_piece_id = PrototypePathPieceCatalog.CORNER_EAST_SOUTH_ID
	RoomPathContactPolicy.new(
		PrototypePathPieceCatalog.new()
	).reconcile_path_room_contacts(
		document,
		path,
		PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_expect(
		room.room_entrance_connections.is_empty(),
		"replacing a path without its former room-facing arm kept the room connected"
	)


func _test_rooms_bridge_required_route_validation() -> void:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(9, 3)
	_add_path_node(
		document, &"room_route_west", Vector2i(1, 1), PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_add_path_node(
		document, &"room_route_east", Vector2i(3, 1), PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_add_path_node(
		document, &"room_route_middle", Vector2i(4, 1), PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_add_path_node(
		document,
		&"room_route_guard",
		Vector2i(5, 1),
		PrototypePathPieceCatalog.T_WEST_NORTH_EAST_ID
	)
	_add_path_node(
		document, &"room_route_nest", Vector2i(6, 1), PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	var room := DungeonMapGraphNodeDocument.new()
	room.id = &"required_route_room"
	room.grid_position = Vector2i(2, 1)
	room.kind = DungeonMapGraphNodeKind.Value.ROOM
	room.room_capacity = 1
	room.room_subcell_position = Vector2i(4, 2)
	_add_room_entrance(room, PathDirection.Value.WEST, &"room_route_west")
	_add_room_entrance(room, PathDirection.Value.EAST, &"room_route_east")
	document.nodes.append(room)
	_add_path_marker(
		document,
		&"room_route_entrance",
		Vector2i(0, 1),
		DungeonMapGraphNodeKind.Value.ENTRANCE,
		PathDirection.Value.EAST
	)
	_add_path_marker(
		document,
		&"room_route_hero_guard",
		Vector2i(5, 0),
		DungeonMapGraphNodeKind.Value.HERO_GUARD,
		PathDirection.Value.SOUTH
	)
	_add_path_marker(
		document,
		&"room_route_nest_marker",
		Vector2i(7, 1),
		DungeonMapGraphNodeKind.Value.NEST,
		PathDirection.Value.WEST
	)
	var builder := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new())
	var result := builder.validate(document)
	_expect(
		result.is_valid(),
		"a required entrance-to-guard route bridged by a room failed validation: %s" \
			% [result.get_errors()]
	)


func _test_room_connected_path_ports_are_not_dangling() -> void:
	var catalog := PrototypePathPieceCatalog.new()
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(6, 6)
	var path := DungeonMapGraphNodeDocument.new()
	path.id = &"clearance_path"
	path.grid_position = Vector2i(1, 2)
	path.path_piece_id = PrototypePathPieceCatalog.VERTICAL_ID
	path.kind = DungeonMapGraphNodeKind.Value.PATH
	document.nodes.append(path)
	var room := DungeonMapGraphNodeDocument.new()
	room.id = &"clearance_room"
	room.grid_position = Vector2i(2, 2)
	room.kind = DungeonMapGraphNodeKind.Value.ROOM
	room.room_capacity = 1
	room.room_subcell_position = Vector2i(4, 4)
	document.nodes.append(room)
	var builder := DungeonMapGraphBuilder.new(catalog)
	var missing_entrance_result := builder.validate(document)
	_expect(
		missing_entrance_result.has_error(DungeonMapGraphBuilder.ERROR_ROOM_ENTRANCE_REQUIRED),
		"room without an explicit entrance was accepted"
	)
	_add_room_entrance(room, PathDirection.Value.WEST, path.id)
	var valid_clearance_result := builder.validate(document)
	_expect(
		not valid_clearance_result.has_error(DungeonMapGraphBuilder.ERROR_ROOM_CLEARANCE_INVALID) \
			and not valid_clearance_result.has_error(DungeonMapGraphBuilder.ERROR_ROOM_ENTRANCE_INVALID),
		"room with a half-cell gap and explicit entrance was rejected"
	)
	room.room_subcell_position = Vector2i(3, 4)
	var touching_result := builder.validate(document)
	_expect(
		touching_result.has_error(DungeonMapGraphBuilder.ERROR_ROOM_CLEARANCE_INVALID),
		"room touching an ordinary path was accepted without a half-cell gap"
	)


func _test_room_passage_is_limited_to_half_cell() -> void:
	var catalog := PrototypePathPieceCatalog.new()
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(8, 6)
	var near_path := DungeonMapGraphNodeDocument.new()
	near_path.id = &"near_half_cell_path"
	near_path.grid_position = Vector2i(2, 1)
	near_path.path_piece_id = PrototypePathPieceCatalog.HORIZONTAL_ID
	near_path.kind = DungeonMapGraphNodeKind.Value.PATH
	document.nodes.append(near_path)
	var far_path := DungeonMapGraphNodeDocument.new()
	far_path.id = &"far_path"
	far_path.grid_position = Vector2i(5, 1)
	far_path.path_piece_id = PrototypePathPieceCatalog.HORIZONTAL_ID
	far_path.kind = DungeonMapGraphNodeKind.Value.PATH
	document.nodes.append(far_path)
	var room := DungeonMapGraphNodeDocument.new()
	room.id = &"half_cell_room"
	room.grid_position = Vector2i(2, 2)
	room.kind = DungeonMapGraphNodeKind.Value.ROOM
	room.room_capacity = 1
	room.room_subcell_position = Vector2i(4, 4)
	document.nodes.append(room)
	var policy := RoomPathConnectionPolicy.new(catalog)
	_expect(
		policy.can_connect(document, room, PathDirection.Value.NORTH, near_path),
		"a path exactly half a cell from the room was not connectable"
	)
	_expect(
		not policy.can_connect(document, room, PathDirection.Value.NORTH, far_path),
		"a path farther than half a cell was offered as a room passage target"
	)
	var candidates := policy.get_connectable_path_nodes(
		document,
		room,
		PathDirection.Value.NORTH
	)
	_expect(
		candidates.size() == 1 and candidates[0].id == near_path.id,
		"room passage candidates included a path outside the half-cell contact point"
	)


func _test_facility_requires_a_dedicated_connected_cell() -> void:
	var document := _create_straight_document()
	document.dedicated_facility_zone = Rect2i(0, 0, 2, document.grid_size.y)
	var connected_path := document.get_path_node_at(Vector2i(2, 1))
	connected_path.path_piece_id = PrototypePathPieceCatalog.T_WEST_NORTH_EAST_ID
	var facility := DungeonMapGraphNodeDocument.new()
	facility.id = &"connected_facility"
	facility.grid_position = Vector2i(2, 0)
	facility.kind = DungeonMapGraphNodeKind.Value.FACILITY
	document.nodes.append(facility)
	var builder := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new())
	var facility_policy := FacilityPathConnectionPolicy.new(PrototypePathPieceCatalog.new())
	_expect(
		facility_policy.can_place_at(document, Vector2i(1, 2), true),
		"dedicated-zone facility was rejected inside its map region"
	)
	_expect(
		not facility_policy.can_place_at(document, Vector2i(3, 2), true) \
			and facility_policy.can_place_at(document, Vector2i(3, 2), false),
		"dedicated-zone restriction affected the wrong facility placement scope"
	)
	builder.rebuild_edges(document)
	var connected_result := builder.validate(document)
	_expect(
		facility_policy.is_active(document, facility.grid_position) \
			and not facility_policy.requires_start_warning(document),
		"facility connected to an actual path port was not activated"
	)
	_expect(
		not connected_result.has_error(DungeonPathLayoutValidator.ERROR_CONNECTION_DANGLING),
		"path port ending at a facility was reported as dangling"
	)
	var has_facility_edge := false
	for edge in document.edges:
		if edge.from_node_id == facility.id and edge.to_node_id == connected_path.id:
			has_facility_edge = true
	_expect(has_facility_edge, "connected facility did not receive a derived path edge")
	_expect(
		not DanglingPathEraser.new(PrototypePathPieceCatalog.new()).can_erase_at(
			document,
			facility.grid_position
		),
		"facility-backed path port was treated as an erasable dangling arm"
	)

	facility.grid_position = connected_path.grid_position
	var overlap_result := builder.validate(document)
	_expect(
		overlap_result.has_error(DungeonMapGraphBuilder.ERROR_FACILITY_OVERLAPS_PATH),
		"facility was allowed to occupy the same cell as a path"
	)
	facility.grid_position = Vector2i(2, 2)
	var disconnected_result := builder.validate(document)
	_expect(
		not facility_policy.is_active(document, facility.grid_position),
		"facility without an incoming path port was reported as active"
	)
	_expect(
		facility_policy.can_place_at(document, facility.grid_position) \
			and facility_policy.requires_start_warning(document),
		"inactive facility could not be placed or did not request a start warning"
	)
	_expect(
		not disconnected_result.has_error(DungeonMapGraphBuilder.ERROR_FACILITY_OVERLAPS_PATH),
		"inactive facility on an empty cell was rejected as a path overlap"
	)
	document.dedicated_facility_zone = Rect2i(-1, 0, 2, document.grid_size.y)
	var invalid_zone_result := builder.validate(document)
	_expect(
		invalid_zone_result.has_error(
			DungeonMapGraphBuilder.ERROR_DEDICATED_FACILITY_ZONE_OUT_OF_BOUNDS
		),
		"facility-only region outside the map bounds passed validation"
	)


func _test_room_overlap_rejects_area_but_allows_boundary_touch() -> void:
	_expect(
		RoomFootprint.overlaps(Vector2i(2, 0), 3, Vector2i(3, 0), 3),
		"positive-area room overlap was not detected"
	)
	_expect(
		not RoomFootprint.overlaps(Vector2i(2, 0), 3, Vector2i(6, 0), 3),
		"rooms sharing only a boundary must not be treated as overlapping"
	)
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(6, 6)
	var first_room := DungeonMapGraphNodeDocument.new()
	first_room.id = &"first_room"
	first_room.grid_position = Vector2i(1, 0)
	first_room.kind = DungeonMapGraphNodeKind.Value.ROOM
	first_room.room_capacity = 3
	first_room.room_subcell_position = Vector2i(2, 0)
	document.nodes.append(first_room)
	var second_room := DungeonMapGraphNodeDocument.new()
	second_room.id = &"second_room"
	second_room.grid_position = Vector2i(2, 0)
	second_room.kind = DungeonMapGraphNodeKind.Value.ROOM
	second_room.room_capacity = 3
	second_room.room_subcell_position = Vector2i(3, 0)
	document.nodes.append(second_room)
	var builder := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new())
	var overlap_result := builder.validate(document)
	_expect(
		overlap_result.has_error(DungeonMapGraphBuilder.ERROR_ROOM_FOOTPRINT_OVERLAPPED),
		"overlapping room footprints were accepted by graph validation"
	)
	second_room.room_subcell_position = Vector2i(6, 0)
	var touching_result := builder.validate(document)
	_expect(
		not touching_result.has_error(DungeonMapGraphBuilder.ERROR_ROOM_FOOTPRINT_OVERLAPPED),
		"graph validation rejected rooms that only touch at their boundary"
	)
	_expect(
		touching_result.has_error(DungeonMapGraphBuilder.ERROR_ROOM_CLEARANCE_INVALID),
		"rooms sharing a boundary did not fail the half-cell clearance rule"
	)
	second_room.room_subcell_position = Vector2i(7, 0)
	var spaced_result := builder.validate(document)
	_expect(
		not spaced_result.has_error(DungeonMapGraphBuilder.ERROR_ROOM_CLEARANCE_INVALID),
		"rooms separated by half a cell failed the clearance rule"
	)


func _test_room_adjacency_uses_actual_passage_distance() -> void:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(8, 8)
	var first_room := DungeonMapGraphNodeDocument.new()
	first_room.id = &"distance_first_room"
	first_room.grid_position = Vector2i(1, 1)
	first_room.kind = DungeonMapGraphNodeKind.Value.ROOM
	first_room.room_capacity = 1
	first_room.room_subcell_position = Vector2i(2, 2)
	document.nodes.append(first_room)
	var second_room := DungeonMapGraphNodeDocument.new()
	second_room.id = &"distance_second_room"
	second_room.grid_position = Vector2i(3, 3)
	second_room.kind = DungeonMapGraphNodeKind.Value.ROOM
	second_room.room_capacity = 1
	second_room.room_subcell_position = Vector2i(6, 6)
	document.nodes.append(second_room)
	var adjacency_policy := RoomAdjacencyPolicy.new(PrototypePathPieceCatalog.new())
	_expect(
		adjacency_policy.get_connections(document).is_empty(),
		"rooms separated diagonally by more than one outer cell were auto-connected"
	)
	first_room.grid_position = Vector2i(1, 2)
	first_room.room_subcell_position = Vector2i(2, 4)
	second_room.grid_position = Vector2i(2, 1)
	second_room.room_subcell_position = Vector2i(5, 2)
	var staggered_connections := adjacency_policy.get_connections(document)
	_expect(
		staggered_connections.size() == 1 \
			and staggered_connections[0].first_port_direction \
				== PathDirection.Value.NORTH_EAST \
			and staggered_connections[0].second_port_direction \
				== PathDirection.Value.SOUTH_WEST,
		"near staggered room corners did not auto-connect through their closest ports"
	)
	first_room.grid_position = Vector2i(1, 1)
	first_room.room_subcell_position = Vector2i(2, 2)
	second_room.grid_position = Vector2i(3, 1)
	second_room.room_subcell_position = Vector2i(6, 2)
	_expect(
		adjacency_policy.get_connections(document).size() == 1,
		"rooms separated cardinally by one outer cell stopped auto-connecting"
	)


func _test_path_piece_auto_connection_is_symmetric() -> void:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(5, 5)
	var horizontal := DungeonMapGraphNodeDocument.new()
	horizontal.id = &"horizontal"
	horizontal.grid_position = Vector2i(2, 1)
	horizontal.path_piece_id = PrototypePathPieceCatalog.HORIZONTAL_ID
	horizontal.kind = DungeonMapGraphNodeKind.Value.PATH
	document.nodes.append(horizontal)
	var corner := DungeonMapGraphNodeDocument.new()
	corner.id = &"corner"
	corner.grid_position = Vector2i(2, 2)
	corner.path_piece_id = PrototypePathPieceCatalog.CORNER_NORTH_EAST_ID
	corner.kind = DungeonMapGraphNodeKind.Value.PATH
	document.nodes.append(corner)
	var catalog := PrototypePathPieceCatalog.new()
	var auto_connector := PathPieceAutoConnector.new(catalog)
	auto_connector.connect_added_piece(document, corner.grid_position)
	_expect(
		horizontal.path_piece_id == PrototypePathPieceCatalog.T_EAST_SOUTH_WEST_ID,
		"adding a north-facing corner below a horizontal path must create a downward T branch"
	)
	var removed_corner := corner.duplicate_document()
	document.remove_node_at(corner.grid_position)
	auto_connector.disconnect_removed_piece(document, removed_corner)
	_expect(
		horizontal.path_piece_id == PrototypePathPieceCatalog.HORIZONTAL_ID,
		"removing the corner must restore the horizontal path"
	)


func _test_graph_document_round_trip() -> void:
	var document := _create_straight_document()
	document.dedicated_facility_zone = Rect2i(0, 0, 2, document.grid_size.y)
	var room := DungeonMapGraphNodeDocument.new()
	room.id = &"room_round_trip"
	room.grid_position = Vector2i(2, 0)
	room.path_piece_id = &""
	room.kind = DungeonMapGraphNodeKind.Value.ROOM
	room.room_capacity = 5
	room.room_subcell_position = Vector2i(5, 1)
	_add_room_entrance(room, PathDirection.Value.SOUTH_WEST, &"node_2")
	document.nodes.append(room)
	var builder := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new())
	builder.rebuild_edges(document)
	var save_path := "res://.godot/map_editor_round_trip.tres"
	var save_error := ResourceSaver.save(document, save_path)
	_expect(save_error == OK, "graph document could not be saved")
	var loaded := ResourceLoader.load(save_path, "", ResourceLoader.CACHE_MODE_IGNORE) as DungeonMapGraphDocument
	_expect(loaded != null, "saved graph document could not be loaded")
	if loaded != null:
		_expect(loaded.nodes.size() == document.nodes.size(), "graph nodes changed during save/load")
		_expect(loaded.edges.size() == document.edges.size(), "graph edges changed during save/load")
		var loaded_room := loaded.get_node_at(Vector2i(2, 0))
		_expect(loaded_room != null and loaded_room.room_capacity == 5, "room capacity changed during save/load")
		_expect(
			loaded.dedicated_facility_zone == document.dedicated_facility_zone,
			"dedicated facility zone changed during save/load"
		)
		_expect(
			loaded_room != null and loaded_room.room_subcell_position == Vector2i(5, 1),
			"room subcell position changed during save/load"
		)
		_expect(
			loaded_room != null \
				and loaded_room.room_entrance_connections.size() == 1 \
				and loaded_room.room_entrance_connections[0].path_node_id == &"node_2",
			"room entrance connection changed during save/load"
		)
		var loaded_entrance := loaded.get_path_marker_at(Vector2i(0, 1))
		_expect(
			loaded_entrance != null \
				and loaded_entrance.marker_connection_direction == PathDirection.Value.EAST,
			"path-marker connection direction changed during save/load"
		)


func _test_editor_scene_opens_with_valid_default_map() -> void:
	var scene := load("res://devtools/map_editor/map_editor.tscn") as PackedScene
	_expect(scene != null, "map editor scene is missing")
	if scene == null:
		return
	var editor := scene.instantiate()
	get_root().add_child(editor)
	await process_frame
	var document: DungeonMapGraphDocument = editor.get_document()
	var canvas := _find_map_editor_canvas(editor)
	_expect(document != null, "map editor did not create a default document")
	if document != null:
		_expect(document.edges.size() > 23, "default editor map must provide more than one straight route")
		_expect(
			document.get_path_node_at(Vector2i(10, 3)) != null \
				and document.get_path_node_at(Vector2i(10, 11)) != null,
			"default editor map must include upper and lower loop routes"
		)
		var room_count := 0
		for node in document.nodes:
			if node.kind == DungeonMapGraphNodeKind.Value.ROOM:
				room_count += 1
		_expect(room_count == 0, "default editor map must start without rooms")
		_expect(
			document.dedicated_facility_zone == Rect2i(0, 0, 2, 15),
			"default editor map does not expose the left-side dedicated facility zone"
		)
		var default_guard := document.get_path_marker_at(Vector2i(22, 7))
		var default_nest := document.get_path_marker_at(Vector2i(23, 7))
		_expect(
			default_guard != null \
				and default_guard.kind == DungeonMapGraphNodeKind.Value.HERO_GUARD \
				and default_guard.marker_connection_direction == PathDirection.Value.WEST,
			"default hero guard marker is not placed immediately before the nest"
		)
		_expect(
			default_nest != null and default_nest.kind == DungeonMapGraphNodeKind.Value.NEST,
			"default nest marker moved from the right edge"
		)
		var validation := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new()).validate(document)
		_expect(validation.is_valid(), "default editor map must be valid: %s" % [validation.get_errors()])
	var palette_buttons: Array[PathPiecePaletteButton] = []
	_collect_palette_buttons(editor, palette_buttons)
	_expect(palette_buttons.size() == 42, "map editor must hide endpoint pieces and display 42 path shapes")
	if not palette_buttons.is_empty():
		_expect(not palette_buttons[0].get_piece_id().is_empty(), "path-piece palette button has no piece id")
		_expect(
			is_equal_approx(palette_buttons[0].custom_minimum_size.x, palette_buttons[0].custom_minimum_size.y),
			"path-piece palette tiles must be square"
		)
		_expect(
			palette_buttons[0].button_group != null \
				and palette_buttons[0].button_group.allow_unpress,
			"node palette button group does not allow re-click deselection"
		)
		var selected_palette_button: PathPiecePaletteButton = null
		for palette_button in palette_buttons:
			if palette_button.button_pressed:
				selected_palette_button = palette_button
				break
		_expect(selected_palette_button != null, "map editor has no initial palette selection")
		if selected_palette_button != null:
			var deselected_piece_id := selected_palette_button.get_piece_id()
			selected_palette_button.button_pressed = false
			selected_palette_button.pressed.emit()
			var deselected_click_position := Vector2i(5, 4)
			editor.call(
				"_on_canvas_cell_pressed",
				deselected_click_position,
				deselected_click_position * 2,
				false
			)
			_expect(
				document.get_node_at(deselected_click_position) == null,
				"re-clicked palette node remained active for placement"
			)
			editor.call("_on_path_piece_selected", deselected_piece_id)
	var room_buttons: Array[RoomPaletteButton] = []
	_collect_room_buttons(editor, room_buttons)
	_expect(room_buttons.size() == 3, "map editor must display only 1, 3, and 5 capacity rooms")
	var eraser_buttons: Array[PathEraserPaletteButton] = []
	_collect_eraser_buttons(editor, eraser_buttons)
	_expect(eraser_buttons.size() == 1, "node list must display one disconnected-path eraser")
	var node_kind_buttons: Array[NodeKindPaletteButton] = []
	_collect_node_kind_buttons(editor, node_kind_buttons)
	_expect(node_kind_buttons.size() == 4, "node list must display entrance, hero, nest, and facility nodes")
	var selection_buttons: Array[SelectionPaletteButton] = []
	_collect_selection_buttons(editor, selection_buttons)
	_expect(selection_buttons.size() == 1, "node list must display one selection and editing tool")
	var active_path_button: PathPiecePaletteButton = null
	for palette_button in palette_buttons:
		if palette_button.button_pressed:
			active_path_button = palette_button
			break
	editor.call("_set_alt_selection_active", true)
	_expect(
		not selection_buttons.is_empty() and selection_buttons[0].button_pressed,
		"holding Alt did not temporarily activate selection in the node list"
	)
	_expect(
		active_path_button == null or not active_path_button.button_pressed,
		"holding Alt left the previous placement node visibly active"
	)
	_expect(
		canvas != null and canvas.get("_temporary_selection_active"),
		"holding Alt did not activate temporary selection on the canvas"
	)
	editor.call("_set_alt_selection_active", false)
	_expect(
		not selection_buttons.is_empty() and not selection_buttons[0].button_pressed,
		"releasing Alt left the temporary selection tool active"
	)
	_expect(
		active_path_button != null and active_path_button.button_pressed,
		"releasing Alt did not restore the previously selected path node"
	)
	_expect(RoomFootprint.get_side_in_subcells(1) == 2, "one-unit room must use a one-cell side")
	_expect(RoomFootprint.get_side_in_subcells(3) == 4, "three-unit room must use a two-cell side")
	_expect(RoomFootprint.get_side_in_subcells(5) == 6, "five-unit room must use a three-cell side")
	if canvas != null:
		canvas.set_selected_positions([Vector2i(2, 3), Vector2i(3, 3)])
		_expect(
			canvas.get_selected_positions().size() == 1,
			"canvas still allowed multiple path nodes to remain selected"
		)
		canvas.set_selected_positions([])

	var standalone_marker_position := Vector2i(1, 1)
	var standalone_connection_position := standalone_marker_position + Vector2i.RIGHT
	editor.call("_on_path_piece_selected", PrototypePathPieceCatalog.HORIZONTAL_ID)
	editor.call(
		"_on_canvas_cell_pressed",
		standalone_connection_position,
		standalone_connection_position * 2,
		false
	)
	editor.call("_on_special_node_selected", DungeonMapGraphNodeKind.Value.ENTRANCE)
	editor.call(
		"_on_canvas_cell_pressed",
		standalone_marker_position,
		standalone_marker_position * 2,
		false
	)
	var standalone_marker := document.get_node_at(standalone_marker_position)
	_expect(
		standalone_marker != null \
			and standalone_marker.kind == DungeonMapGraphNodeKind.Value.ENTRANCE \
			and standalone_marker.path_piece_id.is_empty() \
			and document.get_path_node_at(standalone_marker_position) == null,
		"placing an entrance marker also created an implicit path node"
	)
	editor.call(
		"_on_canvas_cell_pressed",
		standalone_connection_position,
		standalone_connection_position * 2,
		false
	)
	_expect(
		standalone_marker.marker_connection_direction == PathDirection.Value.EAST,
		"the second marker click did not store the selected road direction"
	)
	_expect(
		document.get_path_node_at(standalone_connection_position) != null,
		"selecting a marker direction removed the existing adjacent path node"
	)
	editor.call("_on_selection_tool_selected", true)
	editor.call(
		"_on_canvas_cell_pressed",
		standalone_marker_position,
		standalone_marker_position * 2,
		false
	)
	_expect(
		canvas != null and standalone_marker_position in canvas.get_selected_positions(),
		"selection tool did not select the existing entrance marker"
	)
	editor.call(
		"_on_canvas_cell_pressed",
		standalone_connection_position,
		standalone_connection_position * 2,
		false
	)
	_expect(
		standalone_marker.marker_connection_direction == 0,
		"selecting an entrance marker's connected direction did not remove its passage"
	)
	editor.call(
		"_on_canvas_cell_pressed",
		standalone_connection_position,
		standalone_connection_position * 2,
		false
	)
	_expect(
		standalone_marker.marker_connection_direction == PathDirection.Value.EAST,
		"selecting a valid entrance direction did not reconnect its passage"
	)
	for undo_index in range(5):
		editor.call("_on_undo_pressed")
		document = editor.get_document()

	var default_entrance: DungeonMapGraphNodeDocument = null
	for candidate in document.nodes:
		if candidate.kind == DungeonMapGraphNodeKind.Value.ENTRANCE:
			default_entrance = candidate
			break
	_expect(default_entrance != null, "default map entrance marker is missing")
	if default_entrance != null:
		var default_entrance_position := default_entrance.grid_position
		var entrance_path_position := default_entrance_position \
			+ PathDirection.get_offset(default_entrance.marker_connection_direction)
		editor.call("_on_path_piece_selected", PrototypePathPieceCatalog.HORIZONTAL_ID)
		editor.call(
			"_on_canvas_cell_pressed",
			default_entrance_position,
			default_entrance_position * 2,
			true
		)
		_expect(
			document.get_path_marker_at(default_entrance_position) == null,
			"right-click with a path tool selected did not delete the entrance marker"
		)
		_expect(
			document.get_path_node_at(entrance_path_position) != null,
			"deleting the entrance marker removed its adjacent path node"
		)
		editor.call("_on_undo_pressed")
		document = editor.get_document()
		_expect(
			document.get_path_marker_at(default_entrance_position) != null,
			"undo did not restore the right-clicked entrance marker"
		)

	var occupied_facility_position := Vector2i(4, 7)
	editor.call("_on_special_node_selected", DungeonMapGraphNodeKind.Value.FACILITY)
	editor.call(
		"_on_canvas_cell_pressed",
		occupied_facility_position,
		occupied_facility_position * 2,
		false
	)
	_expect(
		document.get_facility_node_at(occupied_facility_position) == null \
			and document.get_path_node_at(occupied_facility_position) != null,
		"facility placement overwrote or shared an occupied path cell"
	)
	var inactive_facility_position := Vector2i(4, 9)
	editor.call(
		"_on_canvas_cell_pressed",
		inactive_facility_position,
		inactive_facility_position * 2,
		false
	)
	_expect(
		document.get_facility_node_at(inactive_facility_position) != null,
		"inactive facility could not be placed before its path was connected"
	)
	_expect(
		FacilityPathConnectionPolicy.new(PrototypePathPieceCatalog.new()).requires_start_warning(
			document
		),
		"inactive editor facility did not request a battle-start warning"
	)
	editor.call("_on_undo_pressed")
	document = editor.get_document()

	var facility_path_position := Vector2i(5, 7)
	var connected_facility_position := Vector2i(5, 6)
	editor.call("_on_path_piece_selected", PrototypePathPieceCatalog.T_WEST_NORTH_EAST_ID)
	editor.call(
		"_on_canvas_cell_pressed",
		facility_path_position,
		facility_path_position * 2,
		false
	)
	editor.call("_on_special_node_selected", DungeonMapGraphNodeKind.Value.FACILITY)
	editor.call(
		"_on_canvas_cell_pressed",
		connected_facility_position,
		connected_facility_position * 2,
		false
	)
	_expect(
		document.get_facility_node_at(connected_facility_position) != null \
			and document.get_path_node_at(connected_facility_position) == null,
		"facility was not placed on its own cell beside a matching path port"
	)
	var facility_validation := DungeonMapGraphBuilder.new(
		PrototypePathPieceCatalog.new()
	).validate(document)
	_expect(
		facility_validation.is_valid(),
		"connected facility made the editor graph invalid: %s" % [facility_validation.get_errors()]
	)
	editor.call("_on_path_piece_selected", PrototypePathPieceCatalog.HORIZONTAL_ID)
	editor.call(
		"_on_canvas_cell_pressed",
		connected_facility_position,
		connected_facility_position * 2,
		false
	)
	_expect(
		document.get_facility_node_at(connected_facility_position) != null \
			and document.get_path_node_at(connected_facility_position) == null,
		"path placement was allowed to overlap an existing facility"
	)
	editor.call("_on_undo_pressed")
	document = editor.get_document()
	editor.call("_on_undo_pressed")
	document = editor.get_document()

	canvas = _find_map_editor_canvas(editor)
	_expect(canvas != null, "map editor canvas is missing")
	_expect(_count_nodes_of_type(editor, "OptionButton") == 0, "obsolete node-kind selector is still visible")
	var shortcut_scroll := editor.find_child("ShortcutScroll", true, false) as ScrollContainer
	var shortcut_hint := editor.find_child("ShortcutHint", true, false) as Label
	_expect(shortcut_scroll != null, "shortcut reference is not contained in a scroll area")
	if shortcut_scroll != null:
		_expect(
			shortcut_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO \
				and shortcut_scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED,
			"shortcut reference does not use bounded vertical-only scrolling"
		)
		_expect(
			is_equal_approx(shortcut_scroll.custom_minimum_size.y, 120.0),
			"shortcut scroll area does not keep its intended bounded height"
		)
		_expect(
			shortcut_scroll.size.y <= 121.0,
			"shortcut reference expanded beyond its bounded layout height"
		)
	_expect(shortcut_hint != null, "shortcut reference label is missing")
	if shortcut_hint != null:
		_expect(
			shortcut_hint.get_theme_font_size("font_size") == 10,
			"shortcut reference font was not reduced"
		)
		_expect(
			shortcut_hint.custom_minimum_size.x <= 232.0,
			"shortcut reference can grow wider than the node-list content"
		)
		if shortcut_scroll != null:
			_expect(
				shortcut_hint.size.x <= shortcut_scroll.size.x,
				"shortcut text rendered wider than its scroll container"
			)
	if canvas != null:
		_expect(
			canvas.call("_resolve_modifier_cursor_shape", true, false, false) \
				== Control.CURSOR_ARROW,
			"Alt does not select the selection cursor"
		)
		_expect(
			canvas.call("_resolve_modifier_cursor_shape", false, true, false) \
				== Control.CURSOR_ARROW,
			"Shift still advertises the removed additive-selection mode"
		)
		_expect(
			canvas.call("_resolve_modifier_cursor_shape", false, false, true) \
				== Control.CURSOR_VSIZE,
			"Ctrl does not select the zoom cursor"
		)
		_expect(MapEditorCanvas.CELL_SUBDIVISIONS == 2, "map editor cells must display a 2 by 2 subdivision")
		var canvas_scroll := canvas.get_parent() as ScrollContainer
		_expect(canvas_scroll != null, "map editor canvas must be hosted in a scroll viewport")
		if canvas_scroll != null:
			_expect(
				absf(canvas.custom_minimum_size.x - canvas_scroll.size.x) < 1.0,
				"default map width did not fit the available editor viewport"
			)
		var cell_size := canvas.get_cell_size()
		var room_one_rect: Rect2 = canvas.call("_get_room_rect", Vector2i(2, 2), 1)
		var room_three_rect: Rect2 = canvas.call("_get_room_rect", Vector2i(2, 2), 3)
		var room_five_rect: Rect2 = canvas.call("_get_room_rect", Vector2i(2, 2), 5)
		_expect(is_equal_approx(room_one_rect.size.x, cell_size), "one-unit room must render at one cell")
		_expect(is_equal_approx(room_three_rect.size.x, cell_size * 2.0), "three-unit room must render at two cells")
		_expect(is_equal_approx(room_five_rect.size.x, cell_size * 3.0), "five-unit room must render at three cells")
		var dedicated_zone_rect: Rect2 = canvas.call("_get_dedicated_facility_zone_rect")
		_expect(
			is_equal_approx(dedicated_zone_rect.size.x, cell_size * 2.0) \
				and is_equal_approx(dedicated_zone_rect.size.y, cell_size * 15.0),
			"dedicated facility zone did not render at the authored map size"
		)
		var invalid_room_document := DungeonMapGraphDocument.new()
		invalid_room_document.grid_size = Vector2i(8, 8)
		var invalid_room := DungeonMapGraphNodeDocument.new()
		invalid_room.id = &"invalid_outline_room"
		invalid_room.grid_position = Vector2i(2, 2)
		invalid_room.kind = DungeonMapGraphNodeKind.Value.ROOM
		invalid_room.room_capacity = 5
		invalid_room.room_subcell_position = Vector2i(4, 4)
		invalid_room_document.nodes.append(invalid_room)
		canvas.set_document(invalid_room_document)
		var invalid_outline: Rect2 = canvas.call(
			"_get_invalid_outline_rect",
			invalid_room.grid_position
		)
		_expect(
			is_equal_approx(invalid_outline.size.x, cell_size * 3.0),
			"invalid room outline did not cover the full room footprint"
		)
		canvas.set_document(document)
		canvas.set_hover_preview(
			DungeonMapGraphNodeKind.Value.PATH,
			PrototypePathPieceCatalog.TRANSITION_NW_EAST_ID,
			0
		)
		var hover_event := InputEventMouseMotion.new()
		hover_event.position = Vector2(2.5, 2.5) * cell_size
		canvas._gui_input(hover_event)
		var path_preview := canvas.create_path_change_preview_document(
			Vector2i(5, 8),
			DungeonMapGraphNodeKind.Value.PATH,
			PrototypePathPieceCatalog.CORNER_NORTH_EAST_ID
		)
		_expect(path_preview != null, "path-change preview document was not created")

		var isolated := _create_room_editor_document()
		editor.call("_set_document", isolated)
		document = editor.get_document()
		canvas = _find_map_editor_canvas(editor)

		var room_position := Vector2i(4, 3)
		var room_anchor := Vector2i(8, 6)
		editor.call("_on_room_selected", 3)
		editor.call("_on_canvas_cell_pressed", room_position, room_anchor, false)
		document = editor.get_document()
		var room := document.get_room_node_at(room_position)
		_expect(room != null, "a room with the required half-cell path gap was not placed")
		if room != null:
			_expect(room.room_entrance_connections.is_empty(), "new room gained an automatic entrance")
			_expect(
				canvas.get("_room_connection_room_id") == &"" \
					and canvas.get("_preview_visible"),
				"placing a room did not preserve continuous room placement mode"
			)
			editor.call("_on_canvas_cell_pressed", room_position, room_anchor, false)
			_expect(
				canvas.call("_can_select_room_port", PathDirection.Value.NORTH_WEST),
				"a room port with a reachable path was disabled"
			)
			_expect(
				not canvas.call("_can_select_room_port", PathDirection.Value.SOUTH),
				"a room port without a reachable path remained selectable"
			)
			editor.call("_on_room_port_selected", room.id, PathDirection.Value.SOUTH)
			_expect(
				canvas.get("_room_connection_port_direction") == 0,
				"an unavailable room port entered path-target selection"
			)
			editor.call("_on_room_port_selected", room.id, PathDirection.Value.NORTH_WEST)
			editor.call("_on_canvas_cell_pressed", room_position, room_anchor, true)
			_expect(
				document.get_room_node_at(room_position) == room \
					and canvas.get("_room_connection_port_direction") == 0,
				"right-click while choosing a room path removed the room instead of only cancelling the passage attempt"
			)
			editor.call("_on_room_port_selected", room.id, PathDirection.Value.NORTH_WEST)
			editor.call(
				"_on_room_connection_target_selected",
				room.id,
				PathDirection.Value.NORTH_WEST,
				Vector2i(3, 2)
			)
		_expect(
			room != null and room.room_entrance_connections.size() == 1,
			"three-step room placement did not create the explicit entrance"
		)
		if room != null and not room.room_entrance_connections.is_empty():
			var room_path_policy := RoomPathConnectionPolicy.new(PrototypePathPieceCatalog.new())
			var passage_start := room_path_policy.get_port_point(
				room,
				PathDirection.Value.NORTH_WEST
			) * (canvas.get_cell_size() / 2.0)
			var passage_end := room_path_policy.get_connection_point(
				room,
				PathDirection.Value.NORTH_WEST
			) * (canvas.get_cell_size() / 2.0)
			var remove_passage_event := InputEventMouseButton.new()
			remove_passage_event.position = passage_start.lerp(passage_end, 0.5)
			remove_passage_event.button_index = MOUSE_BUTTON_RIGHT
			remove_passage_event.pressed = true
			canvas._gui_input(remove_passage_event)
			_expect(
				room.room_entrance_connections.is_empty() \
					and document.get_room_node_at(room_position) == room \
					and document.get_path_node_at(Vector2i(3, 2)) != null,
				"right-clicking a room passage did not remove only the passage"
			)
			editor.call("_on_room_port_selected", room.id, PathDirection.Value.NORTH_WEST)
			editor.call(
				"_on_room_connection_target_selected",
				room.id,
				PathDirection.Value.NORTH_WEST,
				Vector2i(3, 2)
			)
			_expect(
				room.room_entrance_connections.size() == 1,
				"a directly removed room passage could not be reconnected"
			)

		var connected_path := document.get_path_node_at(Vector2i(3, 2))
		editor.call("_on_path_piece_selected", PrototypePathPieceCatalog.HORIZONTAL_ID)
		editor.call("_on_canvas_cell_pressed", Vector2i(3, 2), Vector2i(6, 4), true)
		_expect(
			document.get_node_by_id(connected_path.id) != null,
			"deleting a path was allowed to orphan a room entrance"
		)
		editor.call("_on_canvas_cell_pressed", room_position, room_anchor, false)
		_expect(
			document.get_path_node_at(room_position) == null,
			"path placement was allowed inside the room clearance area"
		)

		editor.call("_on_room_selected", 3)
		editor.call("_on_canvas_cell_pressed", room_position, room_anchor, false)
		editor.call("_on_room_port_selected", room.id, PathDirection.Value.NORTH_EAST)
		editor.call(
			"_on_room_connection_target_selected",
			room.id,
			PathDirection.Value.NORTH_EAST,
			Vector2i(6, 2)
		)
		_expect(room.room_entrance_connections.size() == 2, "an additional room entrance was not saved")
		editor.call("_on_room_port_selected", room.id, PathDirection.Value.NORTH_EAST)
		_expect(room.room_entrance_connections.size() == 1, "clicking a connected room port did not remove its passage")
		editor.call("_on_room_port_selected", room.id, PathDirection.Value.NORTH_EAST)
		editor.call(
			"_on_room_connection_target_selected",
			room.id,
			PathDirection.Value.NORTH_EAST,
			Vector2i(6, 2)
		)
		_expect(room.room_entrance_connections.size() == 2, "a removed room passage could not be added again")
		editor.call("_on_path_piece_selected", PrototypePathPieceCatalog.HORIZONTAL_ID)
		_left_click_at(canvas, (Vector2(room_position) + Vector2.ONE * 0.5) * canvas.get_cell_size())
		_expect(
			canvas.get_selected_positions() == [room_position],
			"plain left-click did not select the room while another palette tool was active"
		)
		_alt_click_at(canvas, Vector2(room_position) * canvas.get_cell_size() + Vector2.ONE * 4.0)
		_expect(
			canvas.get("_alt_drag_anchor") == Vector2i(-1, -1),
			"Alt + left-click still prepared a room move"
		)

		var touching_anchor := Vector2i(12, 6)
		editor.call("_on_room_selected", 1)
		editor.call("_on_canvas_cell_pressed", Vector2i(6, 3), touching_anchor, false)
		_expect(
			document.get_room_node_at(Vector2i(6, 3)) == null,
			"a room was allowed to touch another room without a half-cell gap"
		)
		var spaced_position := Vector2i(6, 3)
		var spaced_anchor := Vector2i(13, 6)
		editor.call("_on_canvas_cell_pressed", spaced_position, spaced_anchor, false)
		document = editor.get_document()
		var spaced_room := document.get_room_node_at(spaced_position)
		_expect(spaced_room != null, "a room separated by half a cell was rejected")
		if spaced_room != null:
			editor.call("_on_canvas_cell_pressed", spaced_position, spaced_anchor, false)
			editor.call("_on_room_port_selected", spaced_room.id, PathDirection.Value.NORTH_WEST)
			editor.call(
				"_on_room_connection_target_selected",
				spaced_room.id,
				PathDirection.Value.NORTH_WEST,
				Vector2i(5, 2)
			)
		_expect(
			spaced_room != null and spaced_room.room_entrance_connections.size() == 1,
			"the second room did not complete explicit entrance selection"
		)

		canvas.set_selected_positions([room_position])
		var room_move_sources: Array[Vector2i] = [room_position]
		editor.call("_on_canvas_tiles_move_requested", room_move_sources, Vector2i(0, 2))
		document = editor.get_document()
		_expect(
			document.get_room_node_at(room_position) != null,
			"room movement changed a room that must remain fixed after placement"
		)
		var movable_room_sources: Array[Vector2i] = [spaced_position]
		editor.call("_on_canvas_tiles_move_requested", movable_room_sources, Vector2i(1, 0))
		document = editor.get_document()
		_expect(
			document.get_room_node_at(spaced_position) != null \
				and document.get_room_node_at(spaced_position + Vector2i.RIGHT) == null,
			"room movement remained available after it was removed from the editor"
		)

		var provisional_position := Vector2i(9, 5)
		editor.call("_on_room_selected", 1)
		editor.call(
			"_on_canvas_cell_pressed",
			provisional_position,
			provisional_position * 2,
			false
		)
		document = editor.get_document()
		_expect(document.get_room_node_at(provisional_position) != null, "provisional room was not shown")
		_expect(
			canvas.get("_room_connection_room_id") == &"" \
				and canvas.get("_preview_visible"),
			"placing another room did not leave the room palette active"
		)

		var corridor_document := _create_room_editor_document()
		editor.call("_set_document", corridor_document)
		editor.call("_on_room_selected", 1)
		editor.call("_on_canvas_cell_pressed", Vector2i(4, 2), Vector2i(8, 4), false)
		var converted: DungeonMapGraphDocument = editor.get_document()
		var corridor_room := converted.get_room_node_at(Vector2i(4, 2))
		_expect(corridor_room != null, "placing a room in the middle of a path was rejected")
		if corridor_room != null:
			_expect(
				converted.get_path_node_at(Vector2i(4, 2)) == null,
				"the path covered by a new room was not removed"
			)
			_expect(
				corridor_room != null and corridor_room.room_entrance_connections.size() == 2,
				"the removed corridor was not converted into two room passages"
			)
		editor.call("_on_room_selected", 1)
		editor.call("_on_canvas_cell_pressed", Vector2i(6, 2), Vector2i(12, 4), false)
		converted = editor.get_document()
		var first_corridor_room := converted.get_room_node_at(Vector2i(4, 2))
		var second_corridor_room := converted.get_room_node_at(Vector2i(6, 2))
		_expect(
			first_corridor_room != null and second_corridor_room != null,
			"a room was rejected when one path cell remained between facing rooms"
		)
		if first_corridor_room != null and second_corridor_room != null:
			var corridor_adjacency := RoomAdjacencyPolicy.new(PrototypePathPieceCatalog.new())
			var first_has_stale_east_passage := false
			for connection in first_corridor_room.room_entrance_connections:
				if connection.port_direction == PathDirection.Value.EAST:
					first_has_stale_east_passage = true
					break
			_expect(
				corridor_adjacency.has_connection_at(
					converted,
					first_corridor_room.id,
					PathDirection.Value.EAST
				) and not first_has_stale_east_passage,
				"automatic room adjacency did not replace the obsolete room-path passage"
			)
			var corridor_validation := DungeonMapGraphBuilder.new(
				PrototypePathPieceCatalog.new()
			).validate(converted)
			_expect(
				not corridor_validation.has_error(
					DungeonMapGraphBuilder.ERROR_ROOM_ENTRANCE_INVALID
				) and not corridor_validation.has_error(
					DungeonMapGraphBuilder.ERROR_ROOM_ENTRANCE_PORT_DUPLICATED
				),
				"automatic room adjacency left a red room validation error"
			)
			editor.call(
				"_on_path_piece_selected",
				PrototypePathPieceCatalog.CROSS_ORTHOGONAL_ID
			)
			editor.call(
				"_on_canvas_cell_pressed",
				Vector2i(5, 2),
				Vector2i(10, 4),
				false
			)
			converted = editor.get_document()
			first_corridor_room = converted.get_room_node_at(Vector2i(4, 2))
			second_corridor_room = converted.get_room_node_at(Vector2i(6, 2))
			var bridge_path := converted.get_path_node_at(Vector2i(5, 2))
			var bridge_policy := RoomPathBridgePolicy.new(PrototypePathPieceCatalog.new())
			var bridged_connections := bridge_policy.get_connections(converted)
			_expect(
				bridge_path != null \
					and bridge_path.path_piece_id \
						== PrototypePathPieceCatalog.CROSS_ORTHOGONAL_ID \
					and bridged_connections.size() == 1 \
					and not RoomAdjacencyPolicy.new(
						PrototypePathPieceCatalog.new()
					).has_connection_at(
						converted,
						first_corridor_room.id,
						PathDirection.Value.EAST
					),
				"a path placed between rooms did not take priority over direct room adjacency"
			)
			var first_bridge_connection: RoomEntranceConnectionDocument = null
			var second_bridge_connection: RoomEntranceConnectionDocument = null
			for connection in first_corridor_room.room_entrance_connections:
				if connection.port_direction == PathDirection.Value.EAST:
					first_bridge_connection = connection
			for connection in second_corridor_room.room_entrance_connections:
				if connection.port_direction == PathDirection.Value.WEST:
					second_bridge_connection = connection
			_expect(
				first_bridge_connection != null \
					and second_bridge_connection != null \
					and first_bridge_connection.path_node_id == bridge_path.id \
					and second_bridge_connection.path_node_id == bridge_path.id,
				"the between-room path was not connected to both rooms"
			)
			if first_bridge_connection != null:
				var bridge_connection_policy := RoomPathConnectionPolicy.new(
					PrototypePathPieceCatalog.new()
				)
				var passage_start := bridge_connection_policy.get_port_point(
					first_corridor_room,
					PathDirection.Value.EAST
				) * (canvas.get_cell_size() / 2.0)
				var passage_end := bridge_connection_policy.get_connection_point(
					first_corridor_room,
					PathDirection.Value.EAST
				) * (canvas.get_cell_size() / 2.0)
				var remove_bridge_event := InputEventMouseButton.new()
				remove_bridge_event.position = passage_start.lerp(passage_end, 0.5)
				remove_bridge_event.button_index = MOUSE_BUTTON_RIGHT
				remove_bridge_event.pressed = true
				canvas._gui_input(remove_bridge_event)
				converted = editor.get_document()
				first_corridor_room = converted.get_room_node_at(Vector2i(4, 2))
				second_corridor_room = converted.get_room_node_at(Vector2i(6, 2))
				_expect(
					converted.get_path_node_at(Vector2i(5, 2)) != null \
						and converted.room_passage_suppressions.size() == 1 \
						and not _room_has_connection_at(
							first_corridor_room,
							PathDirection.Value.EAST
						) \
						and not _room_has_connection_at(
							second_corridor_room,
							PathDirection.Value.WEST
						),
					"right-clicking a bridged room passage did not remove both room links"
				)
				editor.call("_on_undo_pressed")
				converted = editor.get_document()
				first_corridor_room = converted.get_room_node_at(Vector2i(4, 2))
				second_corridor_room = converted.get_room_node_at(Vector2i(6, 2))
				editor.call(
					"_begin_room_connection_selection",
					first_corridor_room,
					false
				)
				var delete_cross_event := InputEventMouseButton.new()
				delete_cross_event.position = (
					Vector2(5, 2) + Vector2.ONE * 0.5
				) * canvas.get_cell_size()
				delete_cross_event.button_index = MOUSE_BUTTON_RIGHT
				delete_cross_event.pressed = true
				canvas._gui_input(delete_cross_event)
				converted = editor.get_document()
				first_corridor_room = converted.get_room_node_at(Vector2i(4, 2))
				second_corridor_room = converted.get_room_node_at(Vector2i(6, 2))
				_expect(
					converted.get_path_node_at(Vector2i(5, 2)) == null \
						and RoomAdjacencyPolicy.new(
							PrototypePathPieceCatalog.new()
						).has_connection_at(
							converted,
							first_corridor_room.id,
							PathDirection.Value.EAST
						) \
						and not _room_has_connection_at(
							first_corridor_room,
							PathDirection.Value.EAST
						) \
						and not _room_has_connection_at(
							second_corridor_room,
							PathDirection.Value.WEST
						),
					"right-clicking the cross path while editing a room did not delete the bridge"
				)

		var single_room_contact_document := DungeonMapGraphDocument.new()
		single_room_contact_document.grid_size = Vector2i(12, 10)
		var single_room := DungeonMapGraphNodeDocument.new()
		single_room.id = &"single_room_cross_contact"
		single_room.grid_position = Vector2i(4, 2)
		single_room.kind = DungeonMapGraphNodeKind.Value.ROOM
		single_room.room_capacity = 1
		single_room.room_subcell_position = Vector2i(8, 4)
		single_room_contact_document.nodes.append(single_room)
		editor.call("_set_document", single_room_contact_document)
		editor.call(
			"_on_path_piece_selected",
			PrototypePathPieceCatalog.CROSS_ORTHOGONAL_ID
		)
		editor.call(
			"_on_canvas_cell_pressed",
			Vector2i(4, 3),
			Vector2i(8, 6),
			false
		)
		single_room_contact_document = editor.get_document()
		single_room = single_room_contact_document.get_room_node_at(Vector2i(4, 2))
		var single_room_cross := single_room_contact_document.get_path_node_at(Vector2i(4, 3))
		_expect(
			single_room_cross != null \
				and single_room_cross.path_piece_id \
					== PrototypePathPieceCatalog.CROSS_ORTHOGONAL_ID \
				and _room_has_connection_at(single_room, PathDirection.Value.SOUTH),
			"a cross touching one free room port was rejected instead of auto-connecting"
		)
		if single_room_cross != null:
			editor.call("_begin_room_connection_selection", single_room, false)
			var delete_single_room_cross_event := InputEventMouseButton.new()
			delete_single_room_cross_event.position = (
				Vector2(4, 3) + Vector2.ONE * 0.5
			) * canvas.get_cell_size()
			delete_single_room_cross_event.button_index = MOUSE_BUTTON_RIGHT
			delete_single_room_cross_event.pressed = true
			canvas._gui_input(delete_single_room_cross_event)
			single_room_contact_document = editor.get_document()
			single_room = single_room_contact_document.get_room_node_at(Vector2i(4, 2))
			_expect(
				single_room_contact_document.get_path_node_at(Vector2i(4, 3)) == null \
					and not _room_has_connection_at(
						single_room,
						PathDirection.Value.SOUTH
					),
				"deleting the cross while editing its room left the path or room link behind"
			)

		var offset_corridor_document := _create_room_editor_document()
		editor.call("_set_document", offset_corridor_document)
		editor.call("_on_room_selected", 1)
		editor.call("_on_canvas_cell_pressed", Vector2i(4, 2), Vector2i(9, 4), false)
		var offset_converted: DungeonMapGraphDocument = editor.get_document()
		var offset_room := offset_converted.get_room_node_at(Vector2i(4, 2))
		_expect(
			offset_room != null,
			"a half-cell-offset room spanning a corridor could not be placed"
		)
		if offset_room != null:
			_expect(
				offset_converted.get_path_node_at(Vector2i(4, 2)) == null \
					and offset_converted.get_path_node_at(Vector2i(5, 2)) == null,
				"path nodes covered by a half-cell-offset room were not removed"
			)
			_expect(
				offset_room.room_entrance_connections.size() == 2,
				"a half-cell-offset corridor room did not connect to both surviving paths"
			)
			var offset_eraser := DanglingPathEraser.new(PrototypePathPieceCatalog.new())
			_expect(
				not offset_eraser.can_erase_at(offset_converted, Vector2i(4, 2)) \
					and not offset_eraser.can_erase_at(offset_converted, Vector2i(5, 2)),
				"room-backed path terminals were treated as disconnected path arms"
			)

		var adjacent_rooms := DungeonMapGraphDocument.new()
		adjacent_rooms.grid_size = Vector2i(12, 10)
		editor.call("_set_document", adjacent_rooms)
		editor.call("_on_room_selected", 1)
		var first_room_position := Vector2i(2, 4)
		var first_room_anchor := Vector2i(4, 8)
		editor.call(
			"_on_canvas_cell_pressed",
			first_room_position,
			first_room_anchor,
			false
		)
		var second_room_position := Vector2i(3, 4)
		var second_room_anchor := Vector2i(7, 8)
		editor.call(
			"_on_canvas_cell_pressed",
			second_room_position,
			second_room_anchor,
			false
		)
		adjacent_rooms = editor.get_document()
		var first_room: DungeonMapGraphNodeDocument = adjacent_rooms.get_room_node_at(
			first_room_position
		)
		var second_room: DungeonMapGraphNodeDocument = adjacent_rooms.get_room_node_at(
			second_room_position
		)
		_expect(
			first_room != null and second_room != null,
			"continuous room placement did not add both half-cell-separated rooms"
		)
		if first_room != null and second_room != null:
			var adjacency_policy := RoomAdjacencyPolicy.new(PrototypePathPieceCatalog.new())
			var room_connections := adjacency_policy.get_connections(adjacent_rooms)
			_expect(
				room_connections.size() == 1 \
					and adjacency_policy.has_connection_at(
						adjacent_rooms,
						first_room.id,
						PathDirection.Value.EAST
					) \
					and adjacency_policy.has_connection_at(
						adjacent_rooms,
						second_room.id,
						PathDirection.Value.WEST
					),
				"half-cell-separated facing rooms did not form an automatic passage"
			)
			var adjacency_builder := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new())
			adjacency_builder.rebuild_edges(adjacent_rooms)
			var rooms_are_linked := false
			for edge in adjacent_rooms.edges:
				if (edge.from_node_id == first_room.id and edge.to_node_id == second_room.id) \
					or (edge.from_node_id == second_room.id and edge.to_node_id == first_room.id):
					rooms_are_linked = true
					break
			_expect(rooms_are_linked, "automatic room passage did not create a graph edge")
			var clearance_policy := RoomPlacementClearancePolicy.new(
				PrototypePathPieceCatalog.new()
			)
			_expect(
				clearance_policy.are_all_rooms_clear(adjacent_rooms),
				"automatically connected rooms violated the half-cell clearance rule"
			)
			editor.call("_begin_room_connection_selection", first_room, false)
			var second_room_rect: Rect2 = canvas.call(
				"_get_room_rect",
				second_room.grid_position,
				second_room.room_capacity,
				second_room.room_subcell_position
			)
			_left_click_at(canvas, second_room_rect.get_center())
			_expect(
				editor.get("_pending_room_connection_room_id") == second_room.id \
					and canvas.get("_room_connection_room_id") == second_room.id \
					and canvas.get_selected_positions() == [second_room.grid_position],
				"clicking another room did not switch passage editing to the last room"
			)
			var direct_connection_policy := RoomPathConnectionPolicy.new(
				PrototypePathPieceCatalog.new()
			)
			var direct_start := direct_connection_policy.get_port_point(
				first_room,
				PathDirection.Value.EAST
			) * (canvas.get_cell_size() / 2.0)
			var direct_end := direct_connection_policy.get_port_point(
				second_room,
				PathDirection.Value.WEST
			) * (canvas.get_cell_size() / 2.0)
			var remove_direct_event := InputEventMouseButton.new()
			remove_direct_event.position = direct_start.lerp(direct_end, 0.5)
			remove_direct_event.button_index = MOUSE_BUTTON_RIGHT
			remove_direct_event.pressed = true
			canvas._gui_input(remove_direct_event)
			adjacent_rooms = editor.get_document()
			_expect(
				adjacent_rooms.room_passage_suppressions.size() == 1 \
					and RoomAdjacencyPolicy.new(
						PrototypePathPieceCatalog.new()
					).get_connections(adjacent_rooms).is_empty(),
				"right-clicking a direct room passage did not remove and suppress it"
			)
			editor.call("_on_undo_pressed")
			adjacent_rooms = editor.get_document()
			_expect(
				adjacent_rooms.room_passage_suppressions.is_empty() \
					and RoomAdjacencyPolicy.new(
						PrototypePathPieceCatalog.new()
					).get_connections(adjacent_rooms).size() == 1,
				"undo did not restore a removed direct room passage"
			)
	var provisional_guard_position := Vector2i(10, 8)
	editor.call("_on_special_node_selected", DungeonMapGraphNodeKind.Value.HERO_GUARD)
	editor.call(
		"_on_canvas_cell_pressed",
		provisional_guard_position,
		provisional_guard_position * 2,
		false
	)
	editor.call("_on_path_piece_selected", PrototypePathPieceCatalog.HORIZONTAL_ID)
	_expect(
		editor.get_document().get_path_marker_at(provisional_guard_position) != null,
		"switching palette tools removed a newly placed hero guard marker"
	)
	editor.queue_free()
	await process_frame


func _collect_palette_buttons(node: Node, result: Array[PathPiecePaletteButton]) -> void:
	if node is PathPiecePaletteButton:
		result.append(node as PathPiecePaletteButton)
	for child in node.get_children():
		_collect_palette_buttons(child, result)


func _collect_room_buttons(node: Node, result: Array[RoomPaletteButton]) -> void:
	if node is RoomPaletteButton:
		result.append(node as RoomPaletteButton)
	for child in node.get_children():
		_collect_room_buttons(child, result)


func _collect_eraser_buttons(node: Node, result: Array[PathEraserPaletteButton]) -> void:
	if node is PathEraserPaletteButton:
		result.append(node as PathEraserPaletteButton)
	for child in node.get_children():
		_collect_eraser_buttons(child, result)


func _collect_node_kind_buttons(node: Node, result: Array[NodeKindPaletteButton]) -> void:
	if node is NodeKindPaletteButton:
		result.append(node as NodeKindPaletteButton)
	for child in node.get_children():
		_collect_node_kind_buttons(child, result)


func _collect_selection_buttons(node: Node, result: Array[SelectionPaletteButton]) -> void:
	if node is SelectionPaletteButton:
		result.append(node as SelectionPaletteButton)
	for child in node.get_children():
		_collect_selection_buttons(child, result)


func _find_map_editor_canvas(node: Node) -> MapEditorCanvas:
	if node is MapEditorCanvas:
		return node as MapEditorCanvas
	for child in node.get_children():
		var result := _find_map_editor_canvas(child)
		if result != null:
			return result
	return null


func _count_nodes_of_type(node: Node, type_name: String) -> int:
	var count := 1 if node.get_class() == type_name else 0
	for child in node.get_children():
		count += _count_nodes_of_type(child, type_name)
	return count


func _shift_click(canvas: MapEditorCanvas, grid_position: Vector2i) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.shift_pressed = true
	event.position = (Vector2(grid_position) + Vector2.ONE * 0.5) * canvas.get_cell_size()
	canvas._gui_input(event)


func _alt_click_at(canvas: MapEditorCanvas, local_position: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.alt_pressed = true
	event.position = local_position
	canvas._gui_input(event)


func _left_click_at(canvas: MapEditorCanvas, local_position: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = local_position
	canvas._gui_input(event)


func _create_straight_document() -> DungeonMapGraphDocument:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(7, 3)
	for x in range(1, 6):
		var node := DungeonMapGraphNodeDocument.new()
		node.id = StringName("node_%d" % x)
		node.grid_position = Vector2i(x, 1)
		node.path_piece_id = PrototypePathPieceCatalog.T_WEST_NORTH_EAST_ID \
			if x == 3 else PrototypePathPieceCatalog.HORIZONTAL_ID
		node.kind = DungeonMapGraphNodeKind.Value.PATH
		document.nodes.append(node)
	_add_path_marker(
		document,
		&"entrance",
		Vector2i(0, 1),
		DungeonMapGraphNodeKind.Value.ENTRANCE,
		PathDirection.Value.EAST
	)
	_add_path_marker(
		document,
		&"hero_guard",
		Vector2i(3, 0),
		DungeonMapGraphNodeKind.Value.HERO_GUARD,
		PathDirection.Value.SOUTH
	)
	_add_path_marker(
		document,
		&"nest",
		Vector2i(6, 1),
		DungeonMapGraphNodeKind.Value.NEST,
		PathDirection.Value.WEST
	)
	return document


func _create_room_editor_document() -> DungeonMapGraphDocument:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(12, 10)
	for x in range(1, 11):
		var node := DungeonMapGraphNodeDocument.new()
		node.id = StringName("room_test_path_%d" % x)
		node.grid_position = Vector2i(x, 2)
		node.path_piece_id = PrototypePathPieceCatalog.HORIZONTAL_ID
		node.kind = DungeonMapGraphNodeKind.Value.PATH
		document.nodes.append(node)
	return document


func _add_path_marker(
	document: DungeonMapGraphDocument,
	marker_id: StringName,
	position: Vector2i,
	kind: DungeonMapGraphNodeKind.Value,
	connection_direction: int
) -> void:
	var marker := DungeonMapGraphNodeDocument.new()
	marker.id = marker_id
	marker.grid_position = position
	marker.kind = kind
	marker.marker_connection_direction = connection_direction
	document.nodes.append(marker)


func _add_path_node(
	document: DungeonMapGraphDocument,
	node_id: StringName,
	position: Vector2i,
	path_piece_id: StringName
) -> void:
	var path := DungeonMapGraphNodeDocument.new()
	path.id = node_id
	path.grid_position = position
	path.path_piece_id = path_piece_id
	path.kind = DungeonMapGraphNodeKind.Value.PATH
	document.nodes.append(path)


func _add_room_entrance(
	room: DungeonMapGraphNodeDocument,
	port_direction: int,
	path_node_id: StringName
) -> void:
	var connection := RoomEntranceConnectionDocument.new()
	connection.port_direction = port_direction
	connection.path_node_id = path_node_id
	room.room_entrance_connections.append(connection)


func _room_has_connection_at(
	room: DungeonMapGraphNodeDocument,
	port_direction: int
) -> bool:
	if room == null:
		return false
	for connection in room.room_entrance_connections:
		if connection.port_direction == port_direction:
			return true
	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
