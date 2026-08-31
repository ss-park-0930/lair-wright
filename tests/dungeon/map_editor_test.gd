extends SceneTree

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("run_tests")


func run_tests() -> void:
	_test_graph_edges_are_derived_from_reciprocal_path_ports()
	_test_diagonal_edges_keep_diagonal_travel_cost()
	_test_diagonal_cross_variants_are_authored()
	_test_dangling_path_eraser_removes_one_arm()
	_test_node_deletion_planner_previews_the_committed_result()
	_test_node_eraser_removes_a_path_marker_before_its_underlying_path()
	_test_three_room_connects_upper_and_lower_boundary_paths()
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
	_test_path_deletion_preserves_adjacent_corridor_nodes()
	_test_room_can_replace_a_marker_adjacent_path()
	_test_small_rooms_preserve_path_geometry()
	_test_tile_buff_sets_support_all_four_categories()
	_test_tile_buff_inspection_collects_room_source_counts()
	_test_tile_buff_visual_catalog_distinguishes_buff_patterns()
	_test_visual_theme_catalog_loads_fire_dragon_assets()
	_test_excavation_mask_uses_only_authored_openings()
	_test_entrance_requires_boundary_and_marks_an_open_portal()
	_test_battle_one_unit_room_has_distinct_rounded_footprint()
	_test_objective_rooms_use_three_unit_battle_footprints()
	_test_path_preview_adds_objective_room_passage()
	_test_quarter_view_excavation_splits_render_layers()
	_test_battle_preview_renders_wide_shallow_oblique_view()
	_test_designed_map_candidates_are_valid_and_non_linear()
	_test_designed_map_candidate_resources_are_valid()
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


func _test_node_deletion_planner_previews_the_committed_result() -> void:
	var catalog := PrototypePathPieceCatalog.new()
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(7, 5)
	_add_path_node(document, &"left", Vector2i(2, 2), PrototypePathPieceCatalog.HORIZONTAL_ID)
	_add_path_node(document, &"center", Vector2i(3, 2), PrototypePathPieceCatalog.HORIZONTAL_ID)
	_add_path_node(document, &"right", Vector2i(4, 2), PrototypePathPieceCatalog.HORIZONTAL_ID)
	var room := DungeonMapGraphNodeDocument.new()
	room.id = &"connected_room"
	room.grid_position = Vector2i(3, 4)
	room.kind = DungeonMapGraphNodeKind.Value.ROOM
	room.room_capacity = 1
	room.room_subcell_position = Vector2i(6, 8)
	_add_room_entrance(room, PathDirection.Value.NORTH, &"center")
	document.nodes.append(room)

	var preview := MapNodeDeletionPlanner.new(catalog).create_document(document, &"center")
	_expect(preview != null, "node eraser did not create a deletion preview")
	if preview == null:
		return
	_expect(document.get_node_by_id(&"center") != null, "node eraser preview mutated the source map")
	_expect(preview.get_node_by_id(&"center") == null, "node eraser preview retained the deleted node")
	_expect(
		preview.get_node_by_id(&"left") != null and preview.get_node_by_id(&"right") != null,
		"node eraser removed adjacent corridor nodes instead of only updating their shapes"
	)
	var preview_room := preview.get_node_by_id(&"connected_room")
	_expect(
		preview_room != null and preview_room.room_entrance_connections.is_empty(),
		"node eraser preview retained a room passage to the deleted path"
	)

	var marker_document := DungeonMapGraphDocument.new()
	marker_document.grid_size = Vector2i(5, 5)
	_add_path_node(
		marker_document,
		&"marker_path",
		Vector2i(2, 2),
		PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_add_path_marker(
		marker_document,
		&"marker",
		Vector2i(1, 2),
		DungeonMapGraphNodeKind.Value.HERO_GUARD,
		PathDirection.Value.EAST
	)
	var marker_preview := MapNodeDeletionPlanner.new(catalog).create_document(
		marker_document,
		&"marker"
	)
	var changed_marker_path: DungeonMapGraphNodeDocument = marker_preview.get_node_by_id(&"marker_path") \
		if marker_preview != null else null
	_expect(
		marker_preview != null \
			and marker_preview.get_node_by_id(&"marker") == null \
			and changed_marker_path != null \
			and changed_marker_path.path_piece_id == PrototypePathPieceCatalog.END_EAST_ID,
		"off-path marker deletion did not remove its marker-owned path arm"
	)


func _test_node_eraser_removes_a_path_marker_before_its_underlying_path() -> void:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(5, 5)
	_add_path_node(
		document,
		&"under_marker",
		Vector2i(2, 2),
		PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_add_path_node(
		document,
		&"adjacent_path",
		Vector2i(3, 2),
		PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_add_path_marker(
		document,
		&"over_marker",
		Vector2i(2, 2),
		DungeonMapGraphNodeKind.Value.ENTRANCE,
		PathDirection.Value.EAST
	)
	var canvas := MapEditorCanvas.new()
	canvas.set_path_piece_catalog(PrototypePathPieceCatalog.new())
	canvas.set_document(document)
	var first_target := canvas.call(
		"_get_node_eraser_target",
		Vector2i(2, 2),
		Vector2i(5, 5)
	) as DungeonMapGraphNodeDocument
	_expect(
		first_target != null and first_target.id == &"over_marker",
		"node eraser did not prioritize an E/H/N marker over its underlying path"
	)
	var first_result := canvas.create_node_deletion_preview_document(&"over_marker")
	var preserved_path: DungeonMapGraphNodeDocument = first_result.get_node_by_id(&"under_marker") \
		if first_result != null else null
	var preserved_adjacent_path: DungeonMapGraphNodeDocument = first_result.get_node_by_id(
		&"adjacent_path"
	) if first_result != null else null
	_expect(
		first_result != null \
			and first_result.get_node_by_id(&"over_marker") == null \
			and preserved_path != null \
			and preserved_path.path_piece_id == PrototypePathPieceCatalog.HORIZONTAL_ID \
			and preserved_adjacent_path != null \
			and preserved_adjacent_path.path_piece_id \
				== PrototypePathPieceCatalog.HORIZONTAL_ID,
		"erasing an over-path E/H/N marker changed its underlying or adjacent path"
	)
	canvas.set_document(first_result)
	var second_target := canvas.call(
		"_get_node_eraser_target",
		Vector2i(2, 2),
		Vector2i(5, 5)
	) as DungeonMapGraphNodeDocument
	_expect(
		second_target != null and second_target.id == &"under_marker",
		"underlying path did not become the next eraser target after marker deletion"
	)
	canvas.free()

	var terminal_document := DungeonMapGraphDocument.new()
	terminal_document.grid_size = Vector2i(5, 3)
	_add_path_node(
		terminal_document,
		&"guard_path",
		Vector2i(2, 1),
		PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_add_path_marker(
		terminal_document,
		&"guard",
		Vector2i(2, 1),
		DungeonMapGraphNodeKind.Value.HERO_GUARD,
		PathDirection.Value.WEST
	)
	_add_path_marker(
		terminal_document,
		&"nest",
		Vector2i(3, 1),
		DungeonMapGraphNodeKind.Value.NEST,
		PathDirection.Value.WEST
	)
	var planner := MapNodeDeletionPlanner.new(PrototypePathPieceCatalog.new())
	var nest_result := planner.create_document(terminal_document, &"nest")
	var shortened_guard_path: DungeonMapGraphNodeDocument = nest_result.get_node_by_id(
		&"guard_path"
	) if nest_result != null else null
	_expect(
		nest_result != null \
			and nest_result.get_node_by_id(&"nest") == null \
			and nest_result.get_node_by_id(&"guard") != null \
			and shortened_guard_path != null \
			and shortened_guard_path.path_piece_id == PrototypePathPieceCatalog.END_WEST_ID,
		"deleting an off-path nest did not remove the H-to-N terminal connection"
	)
	var guard_result := planner.create_document(terminal_document, &"guard")
	var unchanged_guard_path: DungeonMapGraphNodeDocument = guard_result.get_node_by_id(
		&"guard_path"
	) if guard_result != null else null
	_expect(
		guard_result != null \
			and guard_result.get_node_by_id(&"guard") == null \
			and guard_result.get_node_by_id(&"nest") != null \
			and unchanged_guard_path != null \
			and unchanged_guard_path.path_piece_id == PrototypePathPieceCatalog.HORIZONTAL_ID,
		"deleting an over-path hero guard changed the path shown beneath it"
	)


func _test_three_room_connects_upper_and_lower_boundary_paths() -> void:
	var catalog := PrototypePathPieceCatalog.new()
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(9, 9)
	for x in range(1, 7):
		_add_path_node(
			document,
			StringName("upper_%d" % x),
			Vector2i(x, 2),
			PrototypePathPieceCatalog.CROSS_ORTHOGONAL_ID \
				if x == 3 else PrototypePathPieceCatalog.HORIZONTAL_ID
		)
		_add_path_node(
			document,
			StringName("lower_%d" % x),
			Vector2i(x, 5),
			PrototypePathPieceCatalog.CROSS_ORTHOGONAL_ID \
				if x == 3 else PrototypePathPieceCatalog.HORIZONTAL_ID
		)
	_add_path_node(document, &"inside_upper", Vector2i(3, 3), PrototypePathPieceCatalog.VERTICAL_ID)
	_add_path_node(document, &"inside_lower", Vector2i(3, 4), PrototypePathPieceCatalog.VERTICAL_ID)
	var planner := RoomPlacementPlanner.new(catalog)
	var preview := planner.create_document(
		document,
		Vector2i(2, 3),
		Vector2i(5, 6),
		3,
		&"three_room"
	)
	_expect(preview != null, "three-unit room between upper and lower paths has no placement preview")
	if preview == null:
		return
	var room := preview.get_node_by_id(&"three_room")
	_expect(room != null, "three-unit room is missing from its placement preview")
	_expect(
		_room_has_connection_at(room, PathDirection.Value.NORTH) \
			and _room_has_connection_at(room, PathDirection.Value.SOUTH),
		"three-unit room preview did not connect both upper and lower boundary paths"
	)
	_expect(
		preview.get_node_by_id(&"upper_3") != null \
			and preview.get_node_by_id(&"lower_3") != null,
		"three-unit room removed the boundary path nodes it should connect"
	)
	_expect(
		preview.get_node_by_id(&"inside_upper") == null \
			and preview.get_node_by_id(&"inside_lower") == null,
		"three-unit room retained path nodes inside its footprint"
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
		"a room touching an ordinary path was accepted without a half-cell gap"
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
	document.tile_buff_palette_ids = [
		PrototypeTileBuffVisualCatalog.ALLY_BENEFICIAL_A_ID,
		PrototypeTileBuffVisualCatalog.ENEMY_HARMFUL_A_ID,
	]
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


func _test_path_deletion_preserves_adjacent_corridor_nodes() -> void:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(7, 3)
	_add_path_node(
		document,
		&"left_junction",
		Vector2i(1, 1),
		PrototypePathPieceCatalog.T_NORTH_EAST_SOUTH_ID
	)
	_add_path_node(
		document,
		&"left_segment",
		Vector2i(2, 1),
		PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_add_path_node(
		document,
		&"deleted_segment",
		Vector2i(3, 1),
		PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_add_path_node(
		document,
		&"right_segment",
		Vector2i(4, 1),
		PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_add_path_node(
		document,
		&"right_junction",
		Vector2i(5, 1),
		PrototypePathPieceCatalog.T_SOUTH_WEST_NORTH_ID
	)
	var deleted := document.get_path_node_at(Vector2i(3, 1)).duplicate_document()
	document.remove_node_at(Vector2i(3, 1))
	PathPieceAutoConnector.new(
		PrototypePathPieceCatalog.new()
	).disconnect_removed_piece(document, deleted)
	_expect(
		document.get_path_node_at(Vector2i(2, 1)) != null \
			and document.get_path_node_at(Vector2i(4, 1)) != null,
		"deleting one corridor segment also deleted its adjacent segments"
	)
	_expect(
		document.get_path_node_at(Vector2i(2, 1)).path_piece_id \
			== PrototypePathPieceCatalog.END_WEST_ID \
			and document.get_path_node_at(Vector2i(4, 1)).path_piece_id \
			== PrototypePathPieceCatalog.END_EAST_ID,
		"adjacent corridor segments did not change into endpoint shapes"
	)


func _test_room_can_replace_a_marker_adjacent_path() -> void:
	var catalog := PrototypePathPieceCatalog.new()
	var source := PrototypeDungeonMapGraphFactory.new(catalog).create()
	var converted := RoomPlacementPlanner.new(catalog).create_document(
		source,
		Vector2i(2, 6),
		Vector2i(4, 12),
		5,
		&"entrance_room"
	)
	_expect(converted != null, "room placement over an entrance-adjacent path was rejected")
	if converted == null:
		return
	var entrance := converted.get_node_by_id(&"entrance")
	var room := converted.get_node_by_id(&"entrance_room")
	var marker_policy := PathMarkerConnectionPolicy.new(catalog)
	var connector := converted.get_path_node_at(Vector2i(1, 7))
	var connector_definition := catalog.get_definition(connector.path_piece_id) \
		if connector != null else null
	_expect(
		marker_policy.is_marker_connected(converted, entrance) \
			and connector != null \
			and connector_definition.has_connection(PathDirection.Value.WEST) \
			and _room_has_connection_at(room, PathDirection.Value.WEST),
		"entrance short path was not preserved as a room-edge connector"
	)
	var north_connection := _find_room_connection_at(room, PathDirection.Value.NORTH)
	var south_connection := _find_room_connection_at(room, PathDirection.Value.SOUTH)
	_expect(
		north_connection != null \
			and north_connection.port_subcell_position == Vector2i(5, 12) \
			and south_connection != null \
			and south_connection.port_subcell_position == Vector2i(5, 18),
		"large room did not preserve its offset upper and lower path entrances"
	)
	var validation := DungeonMapGraphBuilder.new(catalog).validate(converted)
	_expect(
		not validation.has_error(DungeonMapGraphBuilder.ERROR_PATH_MARKER_DISCONNECTED) \
			and not validation.has_error(DungeonPathLayoutValidator.ERROR_ENDPOINT_INVALID) \
			and not validation.has_error(
				DungeonPathLayoutValidator.ERROR_ENTRANCE_DISCONNECTED
			),
		"marker-connected room did not preserve the required route"
	)
	var facility_zone_overlap := RoomPlacementPlanner.new(catalog).create_document(
		PrototypeDungeonMapGraphFactory.new(catalog).create(),
		Vector2i(1, 6),
		Vector2i(3, 12),
		5,
		&"facility_zone_room"
	)
	_expect(
		facility_zone_overlap == null,
		"room placement overlapping the dedicated facility zone remained available"
	)


func _test_small_rooms_preserve_path_geometry() -> void:
	var catalog := PrototypePathPieceCatalog.new()
	var corridor := _create_room_editor_document()
	var three_room_document := RoomPlacementPlanner.new(catalog).create_document(
		corridor,
		Vector2i(4, 1),
		Vector2i(8, 2),
		3,
		&"three_room"
	)
	_expect(three_room_document != null, "a three-capacity corridor room was rejected")
	if three_room_document != null:
		var three_room := three_room_document.get_node_by_id(&"three_room")
		var west := _find_room_connection_at(three_room, PathDirection.Value.WEST)
		var east := _find_room_connection_at(three_room, PathDirection.Value.EAST)
		_expect(
			west != null and west.port_subcell_position == Vector2i(8, 5) \
				and east != null and east.port_subcell_position == Vector2i(12, 5),
			"a three-capacity room bent a straight corridor away from its contact points"
		)
		_expect(
			three_room_document.get_path_node_at(Vector2i(3, 2)).path_piece_id \
				== PrototypePathPieceCatalog.HORIZONTAL_ID \
				and three_room_document.get_path_node_at(Vector2i(6, 2)).path_piece_id \
					== PrototypePathPieceCatalog.HORIZONTAL_ID,
			"a three-capacity room changed adjacent straight paths into diagonal paths"
		)


	var boundary_three_room_document := RoomPlacementPlanner.new(catalog).create_document(
		corridor,
		Vector2i(3, 2),
		Vector2i(7, 3),
		3,
		&"boundary_three_room"
	)
	_expect(
		boundary_three_room_document != null \
			and boundary_three_room_document.get_node_by_id(
				&"boundary_three_room"
			).room_entrance_connections.size() == 2,
		"a three-capacity room with inward paths on its boundary was rejected"
	)
	var three_room_t_junction := DungeonMapGraphDocument.new()
	three_room_t_junction.grid_size = Vector2i(9, 7)
	for x in range(1, 8):
		_add_path_node(
			three_room_t_junction,
			StringName("three_room_t_horizontal_%d" % x),
			Vector2i(x, 2),
			PrototypePathPieceCatalog.T_EAST_SOUTH_WEST_ID \
				if x == 4 else PrototypePathPieceCatalog.HORIZONTAL_ID
		)
	for y in range(3, 6):
		_add_path_node(
			three_room_t_junction,
			StringName("three_room_t_vertical_%d" % y),
			Vector2i(4, y),
			PrototypePathPieceCatalog.VERTICAL_ID
		)
	var three_room_t_document := RoomPlacementPlanner.new(catalog).create_document(
		three_room_t_junction,
		Vector2i(3, 2),
		Vector2i(7, 3),
		3,
		&"three_room_t"
	)
	_expect(
		three_room_t_document != null \
			and three_room_t_document.get_node_by_id(
				&"three_room_t"
			).room_entrance_connections.size() == 3,
		"a three-capacity room replacing an internal T junction was rejected"
	)
	var five_room_t_document := RoomPlacementPlanner.new(catalog).create_document(
		three_room_t_junction,
		Vector2i(2, 1),
		Vector2i(5, 2),
		5,
		&"five_room_t"
	)
	_expect(
		five_room_t_document != null \
			and five_room_t_document.get_node_by_id(
				&"five_room_t"
			).room_entrance_connections.size() == 3,
		"a five-capacity room replacing an internal T junction was rejected"
	)
	var orthogonal_crossing := DungeonMapGraphDocument.new()
	orthogonal_crossing.grid_size = Vector2i(11, 11)
	for x in range(1, 10):
		_add_path_node(
			orthogonal_crossing,
			StringName("five_room_horizontal_%d" % x),
			Vector2i(x, 5),
			PrototypePathPieceCatalog.CROSS_ORTHOGONAL_ID \
				if x == 5 else PrototypePathPieceCatalog.HORIZONTAL_ID
		)
	for y in range(1, 10):
		if y == 5:
			continue
		_add_path_node(
			orthogonal_crossing,
			StringName("five_room_vertical_%d" % y),
			Vector2i(5, y),
			PrototypePathPieceCatalog.VERTICAL_ID
		)
	var boundary_aligned_five_room := RoomPlacementPlanner.new(catalog).create_document(
		orthogonal_crossing,
		Vector2i(3, 3),
		Vector2i(7, 7),
		5,
		&"boundary_aligned_five_room"
	)
	_expect(
		boundary_aligned_five_room != null \
			and boundary_aligned_five_room.get_node_by_id(
				&"boundary_aligned_five_room"
			).room_entrance_connections.size() == 4,
		"a five-capacity room replacing a boundary-aligned crossing was rejected"
	)
	var five_room_document := RoomPlacementPlanner.new(catalog).create_document(
		orthogonal_crossing,
		Vector2i(4, 4),
		Vector2i(8, 8),
		5,
		&"five_room_crossing"
	)
	_expect(five_room_document != null, "an offset five-capacity crossing room was rejected")
	if five_room_document != null:
		var five_room := five_room_document.get_node_by_id(&"five_room_crossing")
		var left_approach := five_room_document.get_path_node_at(Vector2i(3, 5))
		var right_approach := five_room_document.get_path_node_at(Vector2i(7, 5))
		var upper_approach := five_room_document.get_path_node_at(Vector2i(5, 3))
		var lower_approach := five_room_document.get_path_node_at(Vector2i(5, 7))
		_expect(
			five_room.room_entrance_connections.size() == 4 \
				and catalog.get_definition(left_approach.path_piece_id).has_connection(
					PathDirection.Value.EAST
				) \
				and catalog.get_definition(right_approach.path_piece_id).has_connection(
					PathDirection.Value.WEST
				) \
				and catalog.get_definition(upper_approach.path_piece_id).has_connection(
					PathDirection.Value.SOUTH
				) \
				and catalog.get_definition(lower_approach.path_piece_id).has_connection(
					PathDirection.Value.NORTH
				) \
				and five_room_document.get_path_node_at(Vector2i(2, 5)).path_piece_id \
					== PrototypePathPieceCatalog.HORIZONTAL_ID \
				and five_room_document.get_path_node_at(Vector2i(8, 5)).path_piece_id \
					== PrototypePathPieceCatalog.HORIZONTAL_ID \
				and five_room_document.get_path_node_at(Vector2i(5, 2)).path_piece_id \
					== PrototypePathPieceCatalog.VERTICAL_ID \
				and five_room_document.get_path_node_at(Vector2i(5, 8)).path_piece_id \
					== PrototypePathPieceCatalog.VERTICAL_ID,
			"an offset room bent orthogonal approaches instead of extending them straight"
		)
	var offset_vertical_path := DungeonMapGraphDocument.new()
	offset_vertical_path.grid_size = Vector2i(10, 10)
	for y in range(1, 9):
		_add_path_node(
			offset_vertical_path,
			StringName("offset_vertical_%d" % y),
			Vector2i(4, y),
			PrototypePathPieceCatalog.VERTICAL_ID
		)
	var offset_vertical_room := RoomPlacementPlanner.new(catalog).create_document(
		offset_vertical_path,
		Vector2i(4, 4),
		Vector2i(8, 8),
		5,
		&"offset_vertical_room"
	)
	_expect(offset_vertical_room != null, "an off-center vertical corridor room was rejected")
	if offset_vertical_room != null:
		var vertical_room := offset_vertical_room.get_node_by_id(&"offset_vertical_room")
		var north := _find_room_connection_at(vertical_room, PathDirection.Value.NORTH)
		var south := _find_room_connection_at(vertical_room, PathDirection.Value.SOUTH)
		var upper_path := offset_vertical_room.get_path_node_at(Vector2i(4, 3))
		var lower_path := offset_vertical_room.get_path_node_at(Vector2i(4, 7))
		_expect(
			north != null and north.port_subcell_position == Vector2i(9, 8) \
				and south != null and south.port_subcell_position == Vector2i(9, 14) \
				and catalog.get_definition(upper_path.path_piece_id).has_connection(
					PathDirection.Value.SOUTH
				) \
				and catalog.get_definition(lower_path.path_piece_id).has_connection(
					PathDirection.Value.NORTH
				),
			"an off-center vertical corridor bent instead of meeting the room boundary"
		)

	var crossing := DungeonMapGraphDocument.new()
	crossing.grid_size = Vector2i(9, 7)
	_add_path_node(crossing, &"cross_left", Vector2i(3, 2), catalog.HORIZONTAL_ID)
	_add_path_node(crossing, &"cross_center", Vector2i(4, 2), catalog.CROSS_ORTHOGONAL_ID)
	_add_path_node(crossing, &"cross_right", Vector2i(5, 2), catalog.HORIZONTAL_ID)
	_add_path_node(crossing, &"cross_up", Vector2i(4, 1), catalog.VERTICAL_ID)
	_add_path_node(crossing, &"cross_down", Vector2i(4, 3), catalog.VERTICAL_ID)
	_add_path_node(crossing, &"cross_lower", Vector2i(4, 4), catalog.VERTICAL_ID)
	var one_room_document := RoomPlacementPlanner.new(catalog).create_document(
		crossing,
		Vector2i(4, 2),
		Vector2i(8, 5),
		1,
		&"one_room"
	)
	_expect(
		one_room_document == null,
		"a one-capacity room containing an off-center path node remained placeable"
	)
	var centered_cross_room := RoomPlacementPlanner.new(catalog).create_document(
		crossing,
		Vector2i(4, 2),
		Vector2i(8, 4),
		1,
		&"centered_cross_room"
	)
	_expect(
		centered_cross_room != null \
			and centered_cross_room.get_node_by_id(
				&"centered_cross_room"
			).room_entrance_connections.size() == 4,
		"a centered one-capacity room did not allow four passages"
	)
	if centered_cross_room != null:
		var centered_room := centered_cross_room.get_node_by_id(&"centered_cross_room")
		var fifth_connection := RoomEntranceConnectionDocument.new()
		fifth_connection.port_direction = PathDirection.Value.NORTH_EAST
		fifth_connection.path_node_id = &"cross_up"
		centered_room.room_entrance_connections.append(fifth_connection)
		_expect(
			not RoomPassageLimitPolicy.new(catalog).is_within_limit(
				centered_cross_room,
				centered_room
			) and DungeonMapGraphBuilder.new(catalog).validate(
				centered_cross_room
			).has_error(DungeonMapGraphBuilder.ERROR_ROOM_PASSAGE_LIMIT_EXCEEDED),
			"the shared four-passage room limit did not reject a fifth passage"
		)
	var straight_one_room := RoomPlacementPlanner.new(catalog).create_document(
		_create_room_editor_document(),
		Vector2i(4, 2),
		Vector2i(8, 4),
		1,
		&"straight_one_room"
	)
	_expect(
		straight_one_room != null \
			and straight_one_room.get_node_by_id(
				&"straight_one_room"
			).room_entrance_connections.size() == 2,
		"a one-capacity room with two passages was rejected"
	)
	var tangent_one_room := RoomPlacementPlanner.new(catalog).create_document(
		_create_room_editor_document(),
		Vector2i(4, 3),
		Vector2i(8, 5),
		1,
		&"tangent_one_room"
	)
	_expect(
		tangent_one_room == null,
		"a one-capacity room tangent to a straight path remained placeable"
	)
	var tangent_only_room := RoomPlacementPlanner.new(catalog).create_document(
		crossing,
		Vector2i(3, 1),
		Vector2i(7, 3),
		1,
		&"tangent_only_room"
	)
	_expect(
		tangent_only_room == null,
		"a one-capacity room touching paths only along its borders remained placeable"
	)
	var vertical_corridor := DungeonMapGraphDocument.new()
	vertical_corridor.grid_size = Vector2i(6, 7)
	for y in range(1, 6):
		_add_path_node(
			vertical_corridor,
			StringName("one_room_vertical_%d" % y),
			Vector2i(2, y),
			PrototypePathPieceCatalog.VERTICAL_ID
		)
	var between_vertical_nodes_room := RoomPlacementPlanner.new(catalog).create_document(
		vertical_corridor,
		Vector2i(2, 3),
		Vector2i(4, 5),
		1,
		&"between_vertical_nodes_room"
	)
	_expect(
		between_vertical_nodes_room != null \
			and between_vertical_nodes_room.get_node_by_id(
				&"between_vertical_nodes_room"
			).room_entrance_connections.size() == 2,
		"a one-capacity room centered between two vertical path nodes was rejected"
	)
	var south_west_corner := DungeonMapGraphDocument.new()
	south_west_corner.grid_size = Vector2i(7, 7)
	_add_path_node(
		south_west_corner,
		&"south_west_center",
		Vector2i(3, 3),
		PrototypePathPieceCatalog.CORNER_SOUTH_WEST_ID
	)
	_add_path_node(
		south_west_corner,
		&"south_west_west",
		Vector2i(2, 3),
		PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_add_path_node(
		south_west_corner,
		&"south_west_south",
		Vector2i(3, 4),
		PrototypePathPieceCatalog.VERTICAL_ID
	)
	var south_west_corner_room := RoomPlacementPlanner.new(catalog).create_document(
		south_west_corner,
		Vector2i(3, 3),
		Vector2i(6, 6),
		1,
		&"south_west_corner_room"
	)
	_expect(
		south_west_corner_room != null \
			and south_west_corner_room.get_node_by_id(
				&"south_west_corner_room"
			).room_entrance_connections.size() == 2,
		"a one-capacity room replacing a west-south corner was rejected"
	)
	var north_west_corner := DungeonMapGraphDocument.new()
	north_west_corner.grid_size = Vector2i(7, 7)
	_add_path_node(
		north_west_corner,
		&"north_west_center",
		Vector2i(3, 3),
		PrototypePathPieceCatalog.CORNER_WEST_NORTH_ID
	)
	_add_path_node(
		north_west_corner,
		&"north_west_west",
		Vector2i(2, 3),
		PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_add_path_node(
		north_west_corner,
		&"north_west_north",
		Vector2i(3, 2),
		PrototypePathPieceCatalog.VERTICAL_ID
	)
	var north_west_corner_room := RoomPlacementPlanner.new(catalog).create_document(
		north_west_corner,
		Vector2i(3, 3),
		Vector2i(6, 6),
		1,
		&"north_west_corner_room"
	)
	_expect(
		north_west_corner_room != null \
			and north_west_corner_room.get_node_by_id(
				&"north_west_corner_room"
			).room_entrance_connections.size() == 2,
		"a one-capacity room replacing a west-north corner was rejected"
	)


func _test_graph_document_round_trip() -> void:
	var document := _create_straight_document()
	document.visual_theme_id = PrototypeDungeonVisualThemeCatalog.FIRE_DRAGON_LAVA_CAVERN_ID
	document.dedicated_facility_zone = Rect2i(0, 0, 2, document.grid_size.y)
	var tile_buff_set := DungeonMapTileBuffSetDocument.new()
	tile_buff_set.grid_position = Vector2i(2, 1)
	_append_tile_buff(
		tile_buff_set,
		&"tile.buff.ally_attack",
		DungeonMapTileBuffType.Value.ALLY_BENEFICIAL
	)
	_append_tile_buff(
		tile_buff_set,
		&"tile.buff.ally_slow",
		DungeonMapTileBuffType.Value.ALLY_HARMFUL
	)
	_append_tile_buff(
		tile_buff_set,
		&"tile.buff.enemy_haste",
		DungeonMapTileBuffType.Value.ENEMY_BENEFICIAL
	)
	_append_tile_buff(
		tile_buff_set,
		&"tile.buff.enemy_vulnerable",
		DungeonMapTileBuffType.Value.ENEMY_HARMFUL
	)
	document.tile_buff_sets.append(tile_buff_set)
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
			loaded.visual_theme_id == document.visual_theme_id,
			"visual theme ID changed during save/load"
		)
		_expect(
			loaded.tile_buff_palette_ids == document.tile_buff_palette_ids,
			"tile-buff palette changed during save/load"
		)
		var loaded_tile_buff_set := loaded.get_tile_buff_set_at(Vector2i(2, 1))
		_expect(
			loaded_tile_buff_set != null \
				and loaded_tile_buff_set.buffs.size() == 4 \
				and loaded_tile_buff_set.get_buff_ids(
					DungeonMapTileBuffType.Value.ENEMY_HARMFUL
				) == [&"tile.buff.enemy_vulnerable"],
			"four-category tile buffs changed during save/load"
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


func _test_visual_theme_catalog_loads_fire_dragon_assets() -> void:
	var catalog := PrototypeDungeonVisualThemeCatalog.new()
	var definitions := catalog.get_definitions()
	_expect(definitions.size() >= 2, "selectable visual-theme catalog has too few themes")
	var unique_ids: Array[StringName] = []
	for definition in definitions:
		_expect(definition.is_valid(), "visual-theme catalog contains an invalid definition")
		_expect(definition.get_id() not in unique_ids, "visual-theme catalog contains a duplicate ID")
		unique_ids.append(definition.get_id())
	var fire_theme := catalog.get_definition(
		PrototypeDungeonVisualThemeCatalog.FIRE_DRAGON_LAVA_CAVERN_ID
	)
	_expect(fire_theme != null, "fire-dragon visual theme is missing")
	if fire_theme == null:
		return
	_expect(fire_theme.is_valid(), "fire-dragon visual theme has missing required assets")
	_expect(
		fire_theme == catalog.get_default_definition(),
		"fire-dragon visual theme is not the prototype default"
	)
	_expect(
		fire_theme.get_facility_texture() != null,
		"fire-dragon visual theme has no facility foundation"
	)
	_expect(
		fire_theme.uses_excavation_renderer(),
		"fire-dragon theme does not use the unified excavation renderer"
	)
	_expect(
		fire_theme.get_excavation_corridor_width_ratio() >= 0.4,
		"fire-dragon corridor is too narrow for combat readability"
	)


func _test_excavation_mask_uses_only_authored_openings() -> void:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(4, 4)
	_add_path_node(
		document,
		&"east_south_corner",
		Vector2i(1, 1),
		PrototypePathPieceCatalog.CORNER_EAST_SOUTH_ID
	)
	var room := DungeonMapGraphNodeDocument.new()
	room.id = &"excavated_room"
	room.grid_position = Vector2i(2, 2)
	room.kind = DungeonMapGraphNodeKind.Value.ROOM
	room.room_capacity = 1
	room.room_subcell_position = Vector2i(4, 4)
	document.nodes.append(room)

	var geometry := DungeonExcavationGeometry.new(document.grid_size)
	var path_definition := PrototypePathPieceCatalog.new().get_definition(
		PrototypePathPieceCatalog.CORNER_EAST_SOUTH_ID
	)
	var center := Vector2(1.5, 1.5)
	for direction in path_definition.get_connections():
		geometry.add_segment(
			center,
			center + Vector2(PathDirection.get_offset(direction)) * 0.5,
			0.5
		)
	geometry.add_room(Rect2(Vector2(2.0, 2.0), Vector2.ONE))
	var pixels_per_cell := 20
	var mask := DungeonExcavationMaskRasterizer.new().rasterize(
		geometry,
		pixels_per_cell
	)
	_expect(
		mask.is_excavated(Vector2i(Vector2(1.8, 1.5) * pixels_per_cell)),
		"east-facing authored arm was not excavated"
	)
	_expect(
		mask.is_excavated(Vector2i(Vector2(1.5, 1.8) * pixels_per_cell)),
		"south-facing authored arm was not excavated"
	)
	_expect(
		not mask.is_excavated(Vector2i(Vector2(1.2, 1.5) * pixels_per_cell)),
		"closed west side was incorrectly excavated"
	)
	_expect(
		not mask.is_excavated(Vector2i(Vector2(1.5, 1.2) * pixels_per_cell)),
		"closed north side was incorrectly excavated"
	)
	_expect(
		mask.is_excavated(Vector2i(Vector2(2.5, 2.5) * pixels_per_cell)),
		"room footprint was not merged into the excavation mask"
	)


func _test_entrance_requires_boundary_and_marks_an_open_portal() -> void:
	var policy := preload(
		"res://features/dungeon/infrastructure/authoring/entrance_boundary_policy.gd"
	)
	var map_size := Vector2i(5, 5)
	_expect(
		policy.is_on_boundary(Vector2i(0, 2), map_size),
		"left-edge entrance was not accepted as a boundary entrance"
	)
	_expect(
		not policy.is_on_boundary(Vector2i(2, 2), map_size),
		"interior cell was accepted as an entrance boundary"
	)
	_expect(
		policy.get_outward_direction(
			Vector2i(0, 2),
			map_size,
			PathDirection.Value.EAST
		) == PathDirection.Value.WEST,
		"left-edge entrance did not open toward the map exterior"
	)

	var invalid_document := DungeonMapGraphDocument.new()
	invalid_document.grid_size = map_size
	_add_path_marker(
		invalid_document,
		&"interior_entrance",
		Vector2i(2, 2),
		DungeonMapGraphNodeKind.Value.ENTRANCE,
		PathDirection.Value.EAST
	)
	var invalid_result := DungeonMapGraphBuilder.new(
		PrototypePathPieceCatalog.new()
	).validate(invalid_document)
	_expect(
		invalid_result.has_error(DungeonMapGraphBuilder.ERROR_ENTRANCE_BOUNDARY_REQUIRED),
		"graph validation accepted an entrance away from the map boundary"
	)

	var document := DungeonMapGraphDocument.new()
	document.grid_size = map_size
	_add_path_node(
		document,
		&"entrance_path",
		Vector2i(1, 2),
		PrototypePathPieceCatalog.HORIZONTAL_ID
	)
	_add_path_marker(
		document,
		&"boundary_entrance",
		Vector2i(0, 2),
		DungeonMapGraphNodeKind.Value.ENTRANCE,
		PathDirection.Value.EAST
	)
	var geometry := MapBattlePreviewGeometryBuilder.new(
		PrototypePathPieceCatalog.new()
	).build(document, 1.0)
	var openings := geometry.get_boundary_openings()
	_expect(openings.size() == 1, "boundary entrance did not create one open portal")
	if openings.size() != 1:
		return
	_expect(
		openings[0].get_end().x < 0.0,
		"left-edge entrance portal did not extend beyond the map wall"
	)
	var pixels_per_cell := 20
	var mask := DungeonExcavationMaskRasterizer.new().rasterize(
		geometry,
		pixels_per_cell
	)
	var pixels := mask.get_pixels_copy()
	var opening_pixel := Vector2i(0, roundi(2.5 * pixels_per_cell))
	_expect(
		pixels[opening_pixel.y * mask.get_size().x + opening_pixel.x] \
			== DungeonExcavationMaskRasterizer.BOUNDARY_OPENING_PIXEL,
		"entrance edge was not encoded as an open wall portal"
	)




func _test_battle_one_unit_room_has_distinct_rounded_footprint() -> void:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(5, 5)
	var room := DungeonMapGraphNodeDocument.new()
	room.id = &"one_unit_visual_room"
	room.grid_position = Vector2i(2, 2)
	room.kind = DungeonMapGraphNodeKind.Value.ROOM
	room.room_capacity = 1
	room.room_subcell_position = Vector2i(4, 4)
	document.nodes.append(room)
	var geometry := MapBattlePreviewGeometryBuilder.new(
		PrototypePathPieceCatalog.new()
	).build(document, 1.0)
	var rooms := geometry.get_rooms()
	_expect(rooms.size() == 1, "battle geometry omitted the one-unit room")
	if rooms.size() != 1:
		return
	var visual_rect := rooms[0]
	_expect(
		visual_rect.size.is_equal_approx(Vector2.ONE * 1.5),
		"one-unit battle room is not wider than a full-width corridor"
	)
	_expect(
		visual_rect.get_center().is_equal_approx(Vector2(2.5, 2.5)),
		"one-unit room visual expansion changed its authored center"
	)
	var resolution := 100
	var mask := DungeonExcavationMaskRasterizer.new().rasterize(
		geometry,
		resolution
	)
	var corner := Vector2i(visual_rect.position * float(resolution))
	var top_center := Vector2i(Vector2(
		visual_rect.get_center().x,
		visual_rect.position.y + 0.01
	) * float(resolution))
	_expect(
		not mask.is_excavated(corner),
		"battle room corner remained a sharp rectangular pixel"
	)
	_expect(
		mask.is_excavated(top_center),
		"rounded room mask removed the center of a room edge"
	)

func _test_objective_rooms_use_three_unit_battle_footprints() -> void:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(10, 6)
	_add_path_marker(
		document,
		&"objective_guard",
		Vector2i(3, 3),
		DungeonMapGraphNodeKind.Value.HERO_GUARD,
		PathDirection.Value.EAST
	)
	_add_path_marker(
		document,
		&"objective_nest",
		Vector2i(6, 3),
		DungeonMapGraphNodeKind.Value.NEST,
		PathDirection.Value.WEST
	)
	var geometry := MapBattlePreviewGeometryBuilder.new(
		PrototypePathPieceCatalog.new()
	).build(document, 1.0)
	var rooms := geometry.get_rooms()
	_expect(rooms.size() == 2, "battle geometry omitted an objective room")
	if rooms.size() != 2:
		return
	_expect(
		rooms[0].size.is_equal_approx(Vector2.ONE * 2.0)
			and rooms[1].size.is_equal_approx(Vector2.ONE * 2.0),
		"hero guard and nest do not use the three-unit room footprint"
	)
	_expect(
		rooms[0].get_center().is_equal_approx(Vector2(3.5, 3.5))
			and rooms[1].get_center().is_equal_approx(Vector2(6.5, 3.5)),
		"objective room footprint changed its authored marker center"
	)
	var placement_policy := ObjectiveRoomPlacementPolicy.new()
	_expect(
		not placement_policy.can_place(document, Vector2i(0, 3)),
		"objective room placement allowed a footprint outside the map"
	)
	_expect(
		not placement_policy.can_place(document, Vector2i(4, 3)),
		"objective room placement allowed overlapping the hero guard room"
	)


func _test_path_preview_adds_objective_room_passage() -> void:
	var catalog := PrototypePathPieceCatalog.new()
	var document := PrototypeDungeonMapGraphFactory.new(catalog).create()
	var guard := document.get_node_by_kind(DungeonMapGraphNodeKind.Value.HERO_GUARD)
	_expect(guard != null, "default map omitted the hero guard objective room")
	if guard == null:
		return
	var preview_path_position := guard.grid_position + Vector2i(0, -2)
	var canvas := MapEditorCanvas.new()
	canvas.set_path_piece_catalog(catalog)
	canvas.set_document(document)
	var preview := canvas.create_path_change_preview_document(
		preview_path_position,
		DungeonMapGraphNodeKind.Value.PATH,
		PrototypePathPieceCatalog.VERTICAL_ID
	)
	_expect(preview != null, "objective-room path preview document was not created")
	if preview != null:
		var preview_guard := preview.get_node_by_id(guard.id)
		var has_north_passage := false
		for connection in preview_guard.room_entrance_connections:
			if connection.port_direction == PathDirection.Value.NORTH \
				and connection.path_node_id == &"preview_path_node":
				has_north_passage = true
				break
		_expect(
			has_north_passage,
			"path preview omitted the passage added to an objective room"
		)
	canvas.free()


func _test_quarter_view_excavation_splits_render_layers() -> void:
	var theme := load(
		"res://content/dungeon/visual_themes/fire_dragon_lava_cavern.tres"
	) as DungeonVisualThemeDefinition
	_expect(theme != null, "quarter-view test could not load the fire-dragon theme")
	if theme == null:
		return
	_expect(
		theme.get_excavation_projection_direction() == Vector2(-1.0, 1.0),
		"fire-dragon excavation does not project toward the lower-left"
	)
	var geometry := DungeonExcavationGeometry.new(Vector2i(4, 4))
	geometry.add_room(Rect2(Vector2(1.0, 1.0), Vector2.ONE))
	var layers := DungeonExcavationStructureRenderer.new().create_layers(
		geometry,
		theme
	)
	_expect(layers != null and layers.is_valid(), "quarter-view render layers are invalid")
	if layers == null or not layers.is_valid():
		return
	var rear_image := layers.get_rear_texture().get_image()
	var floor_image := layers.get_floor_texture().get_image()
	var front_image := layers.get_front_texture().get_image()
	_expect(
		floor_image.get_pixel(30, 30).a > 0.9,
		"excavated floor is missing from the floor layer"
	)
	_expect(
		front_image.get_pixel(19, 40).a > 0.9,
		"south-west wall did not project into the front layer"
	)
	_expect(
		front_image.get_pixel(40, 19).a == 0.0,
		"north-east boundary was incorrectly projected as a front wall"
	)
	_expect(
		rear_image.get_pixel(15, 44).a > 0.0,
		"projected wall did not create a separate rear shadow"
	)


func _test_battle_preview_renders_wide_shallow_oblique_view() -> void:
	var theme := load(
		"res://content/dungeon/visual_themes/fire_dragon_lava_cavern.tres"
	) as DungeonVisualThemeDefinition
	_expect(theme != null, "battle preview could not load the fire-dragon theme")
	if theme == null:
		return
	_expect(
		theme.get_excavation_corridor_width_ratio() >= 0.99,
		"battle corridor is too narrow for moving combat units"
	)
	_expect(
		is_equal_approx(theme.get_battle_excavation_depth_in_cells(), 0.25),
		"battle wall height is not the intended shallow quarter-cell depth"
	)
	var geometry := DungeonExcavationGeometry.new(Vector2i(5, 5))
	geometry.add_room(Rect2(Vector2(2.0, 2.0), Vector2.ONE))
	var render := DungeonQuarterViewExcavationRenderer.new().create_render(
		geometry,
		theme
	)
	_expect(render != null and render.is_valid(), "battle quarter-view render is invalid")
	if render == null or not render.is_valid():
		return
	_expect(
		is_equal_approx(
			render.get_depth_in_pixels(),
			float(render.get_pixels_per_cell()) * 0.5
		),
		"battle excavation depth is not the intended quarter-cell wall"
	)
	var image := render.get_texture().get_image()
	var floor_point := Vector2i(render.project_floor_point(Vector2(2.5, 2.5)).round())
	var wall_point := floor_point - Vector2i(0, roundi(render.get_depth_in_pixels() * 0.5))
	var rendered_floor := image.get_pixelv(floor_point)
	_expect(
		rendered_floor.get_luminance() \
			> theme.get_battle_terrain_color().get_luminance() * 1.35,
		"battle preview room floor is not rendered on the lowered plane"
	)
	_expect(
		image.get_pixelv(wall_point) != theme.get_battle_void_color(),
		"battle preview does not show a wall between terrain and lowered floor"
	)
	var projected_x := render.project_floor_point(Vector2(3.5, 2.5))
	var projected_y := render.project_floor_point(Vector2(2.5, 3.5))
	_expect(
		projected_x.x > floor_point.x \
			and is_equal_approx(projected_x.y, float(floor_point.y)) \
			and projected_y.x < floor_point.x \
			and projected_y.y > floor_point.y,
		"battle preview is not using a horizontal oblique projection"
	)
	var horizontal_delta := projected_x - Vector2(floor_point)
	_expect(
		is_zero_approx(horizontal_delta.y),
		"battle preview top and bottom edges are not horizontal"
	)
	var side_delta := projected_y - Vector2(floor_point)
	_expect(
		absf(side_delta.x / side_delta.y) > 0.2 \
			and absf(side_delta.x / side_delta.y) < 0.45,
		"battle preview side edge does not have the intended gentle shear"
	)
	_expect(
		render.get_pixels_per_cell() >= 36,
		"battle preview is too small to read moving combat units"
	)


func _test_designed_map_candidates_are_valid_and_non_linear() -> void:
	var catalog := PrototypePathPieceCatalog.new()
	var factory := DesignedDungeonMapCandidateFactory.new(catalog)
	var builder := DungeonMapGraphBuilder.new(catalog)
	var signatures: Array[String] = []
	for document in factory.create_all():
		builder.rebuild_edges(document)
		var signature := _get_path_layout_signature(document)
		_expect(
			builder.validate(document).is_valid(),
			"a designed map candidate failed graph validation"
		)
		_expect(
			document.get_node_by_id(&"entrance") != null \
				and document.get_node_by_id(&"hero_guard") != null \
				and document.get_node_by_id(&"nest") != null,
			"a designed map candidate omitted a required path marker"
		)
		_expect(
			_get_shortest_edge_count(document, &"entrance", &"nest") > 30,
			"a designed map retained a near-straight shortest entrance-to-nest route"
		)
		_expect(signature not in signatures, "two designed map candidates have the same layout")
		signatures.append(signature)


func _test_designed_map_candidate_resources_are_valid() -> void:
	var resource_paths := PackedStringArray([
		"res://content/dungeon/maps/candidates/folded_front.tres",
		"res://content/dungeon/maps/candidates/twin_galleries.tres",
		"res://content/dungeon/maps/candidates/spiral_bulwark.tres",
	])
	var expected_ids: Array[StringName] = [
		&"stage.folded_front",
		&"stage.twin_galleries",
		&"stage.spiral_bulwark",
	]
	var builder := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new())
	for index in range(resource_paths.size()):
		var document := load(resource_paths[index]) as DungeonMapGraphDocument
		_expect(document != null, "a designed map-candidate resource could not be loaded")
		if document == null:
			continue
		_expect(document.map_id == expected_ids[index], "a designed map candidate has the wrong ID")
		_expect(builder.validate(document).is_valid(), "a designed map-candidate resource is invalid")
		_expect(
			_get_shortest_edge_count(document, &"entrance", &"nest") > 30,
			"a saved designed map has a near-straight shortest route"
		)


func _get_path_layout_signature(document: DungeonMapGraphDocument) -> String:
	var path_entries: Array[String] = []
	for node in document.nodes:
		if node.kind != DungeonMapGraphNodeKind.Value.PATH:
			continue
		path_entries.append(
			"%d,%d:%s" % [node.grid_position.x, node.grid_position.y, node.path_piece_id]
		)
	path_entries.sort()
	return "|".join(path_entries)


func _get_shortest_edge_count(
	document: DungeonMapGraphDocument,
	start_id: StringName,
	target_id: StringName
) -> int:
	var start_graph_id := _get_marker_connected_path_id(document, start_id)
	var target_graph_id := _get_marker_connected_path_id(document, target_id)
	if start_graph_id.is_empty() or target_graph_id.is_empty():
		return -1
	var visited: Array[StringName] = [start_graph_id]
	var frontier: Array[StringName] = [start_graph_id]
	var distance := 0
	while not frontier.is_empty():
		if target_graph_id in frontier:
			return distance + 2
		var next_frontier: Array[StringName] = []
		for node_id in frontier:
			for edge in document.edges:
				var neighbor := StringName()
				if edge.from_node_id == node_id:
					neighbor = edge.to_node_id
				elif edge.to_node_id == node_id:
					neighbor = edge.from_node_id
				if not neighbor.is_empty() and neighbor not in visited:
					visited.append(neighbor)
					next_frontier.append(neighbor)
		frontier = next_frontier
		distance += 1
	return -1


func _get_marker_connected_path_id(
	document: DungeonMapGraphDocument,
	marker_id: StringName
) -> StringName:
	var marker := document.get_node_by_id(marker_id)
	if marker != null and DungeonMapGraphNodeKind.is_objective_room(marker.kind) \
		and RoomFootprint.is_valid_capacity(marker.room_capacity):
		return marker.id
	if marker == null or not DungeonMapGraphNodeKind.is_path_marker(marker.kind):
		return marker_id
	var path := document.get_path_node_at(
		marker.grid_position + PathDirection.get_offset(marker.marker_connection_direction)
	)
	return path.id if path != null else StringName()


func _test_tile_buff_sets_support_all_four_categories() -> void:
	var document := _create_straight_document()
	var tile_buff_set := DungeonMapTileBuffSetDocument.new()
	tile_buff_set.grid_position = Vector2i(2, 1)
	_append_tile_buff(
		tile_buff_set,
		&"tile.buff.ally_attack",
		DungeonMapTileBuffType.Value.ALLY_BENEFICIAL
	)
	_append_tile_buff(
		tile_buff_set,
		&"tile.buff.ally_fragile",
		DungeonMapTileBuffType.Value.ALLY_HARMFUL
	)
	_append_tile_buff(
		tile_buff_set,
		&"tile.buff.enemy_haste",
		DungeonMapTileBuffType.Value.ENEMY_BENEFICIAL
	)
	_append_tile_buff(
		tile_buff_set,
		&"tile.buff.enemy_slow",
		DungeonMapTileBuffType.Value.ENEMY_HARMFUL
	)
	document.tile_buff_sets.append(tile_buff_set)
	var duplicate := document.duplicate_document()
	var duplicated_tile_buff_set := duplicate.get_tile_buff_set_at(Vector2i(2, 1))
	_expect(
		duplicated_tile_buff_set != null \
			and duplicated_tile_buff_set != tile_buff_set \
			and duplicated_tile_buff_set.buffs.size() == 4 \
			and duplicated_tile_buff_set.buffs[0] != tile_buff_set.buffs[0],
		"map duplication did not preserve an independent four-category tile buff set"
	)
	var builder := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new())
	_expect(builder.validate(document).is_valid(), "valid tile buffs invalidated the map")
	document.tile_buff_palette_ids = [&"", &"duplicate", &"duplicate"]
	var invalid_palette_validation := builder.validate(document)
	_expect(
		invalid_palette_validation.has_error(
			DungeonMapGraphBuilder.ERROR_TILE_BUFF_PALETTE_ID_INVALID
		) and invalid_palette_validation.has_error(
			DungeonMapGraphBuilder.ERROR_TILE_BUFF_PALETTE_ID_DUPLICATED
		),
		"invalid or duplicate tile-buff palette IDs were not rejected"
	)
	document.tile_buff_palette_ids.clear()
	var duplicated_position := tile_buff_set.duplicate_document()
	document.tile_buff_sets.append(duplicated_position)
	_expect(
		builder.validate(document).has_error(
			DungeonMapGraphBuilder.ERROR_TILE_BUFF_POSITION_DUPLICATED
		),
		"duplicate tile-buff coordinates were not rejected"
	)
	document.tile_buff_sets.remove_at(document.tile_buff_sets.size() - 1)
	var empty_tile_buff_set := DungeonMapTileBuffSetDocument.new()
	empty_tile_buff_set.grid_position = Vector2i(3, 1)
	document.tile_buff_sets.append(empty_tile_buff_set)
	_expect(
		builder.validate(document).has_error(DungeonMapGraphBuilder.ERROR_TILE_BUFF_SET_EMPTY),
		"an empty tile-buff set was not rejected"
	)


func _append_tile_buff(
	tile_buff_set: DungeonMapTileBuffSetDocument,
	buff_id: StringName,
	buff_type: DungeonMapTileBuffType.Value
) -> void:
	var buff := DungeonMapTileBuffDocument.new()
	buff.buff_id = buff_id
	buff.buff_type = buff_type
	tile_buff_set.buffs.append(buff)


func _test_tile_buff_inspection_collects_room_source_counts() -> void:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = Vector2i(6, 6)
	var room := DungeonMapGraphNodeDocument.new()
	room.id = &"inspection_room"
	room.kind = DungeonMapGraphNodeKind.Value.ROOM
	room.grid_position = Vector2i(2, 2)
	room.room_subcell_position = Vector2i(4, 4)
	room.room_capacity = 3
	document.nodes.append(room)
	var frequent_definition := TileBuffAuthoringDefinition.create(
		DungeonMapTileBuffType.Value.ALLY_BENEFICIAL,
		TileBuffAuthoringDefinition.Effect.PHYSICAL_ATTACK,
		2,
		10,
		0,
		0
	)
	var single_definition := TileBuffAuthoringDefinition.create(
		DungeonMapTileBuffType.Value.ENEMY_HARMFUL,
		TileBuffAuthoringDefinition.Effect.MOVE_SPEED,
		0,
		20,
		30,
		10
	)
	for position in [Vector2i(2, 2), Vector2i(3, 2)]:
		var tile_buff_set := DungeonMapTileBuffSetDocument.new()
		tile_buff_set.grid_position = position
		_append_tile_buff(
			tile_buff_set,
			frequent_definition.get_buff_id(),
			frequent_definition.buff_type
		)
		document.tile_buff_sets.append(tile_buff_set)
	var mixed_set := DungeonMapTileBuffSetDocument.new()
	mixed_set.grid_position = Vector2i(3, 3)
	_append_tile_buff(
		mixed_set,
		frequent_definition.get_buff_id(),
		frequent_definition.buff_type
	)
	_append_tile_buff(
		mixed_set,
		single_definition.get_buff_id(),
		single_definition.buff_type
	)
	document.tile_buff_sets.append(mixed_set)
	var outside_set := DungeonMapTileBuffSetDocument.new()
	outside_set.grid_position = Vector2i(4, 4)
	_append_tile_buff(
		outside_set,
		single_definition.get_buff_id(),
		single_definition.buff_type
	)
	document.tile_buff_sets.append(outside_set)
	var items := TileBuffInspectionCollector.new().collect_for_room(document, room)
	var frequent_count := 0
	var single_count := 0
	for item in items:
		if item.buff_id == frequent_definition.get_buff_id():
			frequent_count = item.source_tile_count
		elif item.buff_id == single_definition.get_buff_id():
			single_count = item.source_tile_count
	_expect(
		items.size() == 2 and frequent_count == 3 and single_count == 1,
		"room buff inspection did not aggregate only overlapping source tiles"
	)


func _test_tile_buff_visual_catalog_distinguishes_buff_patterns() -> void:
	var catalog := PrototypeTileBuffVisualCatalog.new()
	var definitions := catalog.get_definitions()
	var directions: Array[int] = []
	var line_patterns: Array[int] = []
	var colors: Array[Color] = []
	var border_patterns: Array[int] = []
	for definition in definitions:
		if definition.direction not in directions:
			directions.append(definition.direction)
		if definition.line_pattern not in line_patterns:
			line_patterns.append(definition.line_pattern)
		if definition.color not in colors:
			colors.append(definition.color)
		if definition.border_pattern not in border_patterns:
			border_patterns.append(definition.border_pattern)
	_expect(
		definitions.size() == 8 \
			and directions.size() == 4 \
			and line_patterns.size() == 3 \
			and colors.size() == 8 \
			and border_patterns.size() == 2,
		"tile-buff catalog does not distinguish buffs by direction, line, color, and border"
	)
	var fallback_a := catalog.get_definition_or_fallback(
		&"uncatalogued.buff",
		DungeonMapTileBuffType.Value.ENEMY_HARMFUL
	)
	var fallback_b := catalog.get_definition_or_fallback(
		&"uncatalogued.buff",
		DungeonMapTileBuffType.Value.ENEMY_HARMFUL
	)
	_expect(
		fallback_a.direction == fallback_b.direction \
			and fallback_a.line_pattern == fallback_b.line_pattern \
			and fallback_a.color == fallback_b.color \
			and fallback_a.border_pattern == fallback_b.border_pattern,
		"uncatalogued saved buffs do not receive a stable fallback pattern"
	)


func _test_editor_scene_opens_with_valid_default_map() -> void:
	get_root().size = Vector2i(900, 640)
	var scene := load("res://devtools/map_editor/map_editor.tscn") as PackedScene
	_expect(scene != null, "map editor scene is missing")
	if scene == null:
		return
	var editor := scene.instantiate()
	get_root().add_child(editor)
	await process_frame
	var document: DungeonMapGraphDocument = editor.get_document()
	var canvas := _find_map_editor_canvas(editor)
	var fixed_buff_inspector := editor.find_child(
		"FixedTileBuffInspector",
		true,
		false
	) as Control
	var validation_inspector := editor.find_child(
		"MapEditorValidationInspector",
		true,
		false
	) as Control
	_expect(document != null, "map editor did not create a default document")
	_expect(canvas != null, "map editor canvas is missing")
	var battle_preview_button := editor.find_child(
		"BattlePreviewButton",
		true,
		false
	) as Button
	var battle_preview_window := editor.get(
		"_battle_preview_window"
	) as MapBattlePreviewWindow
	_expect(
		battle_preview_button != null and battle_preview_window != null,
		"map editor does not expose the battle-preview action"
	)
	if battle_preview_window != null:
		_expect(
			not battle_preview_window.visible,
			"battle preview opens automatically with the map editor"
		)
		editor.call("_on_battle_preview_pressed")
		var battle_preview_canvas := battle_preview_window.get_preview_canvas()
		for _attempt in range(200):
			if battle_preview_canvas != null \
					and not battle_preview_canvas.is_loading():
				break
			await create_timer(0.01).timeout
		var first_render := battle_preview_canvas.get_render_result() \
			if battle_preview_canvas != null else null
		_expect(
			battle_preview_canvas != null \
				and first_render != null \
				and first_render.is_valid(),
			"battle-preview action did not render the current map"
		)
		_expect(
			first_render is DungeonQuarterViewGpuRenderResult,
			"battle preview did not use the GPU excavation renderer"
		)
		_expect(
			first_render != null and first_render.get_pixels_per_cell() == 36,
			"GPU optimization unexpectedly lowered the established preview resolution"
		)
		_expect(
			battle_preview_canvas.get_cache_entry_count() == 1,
			"completed battle preview was not cached"
		)
		battle_preview_window.hide()
		editor.call("_on_battle_preview_pressed")
		await process_frame
		await process_frame
		_expect(
			not battle_preview_canvas.is_loading() \
				and battle_preview_canvas.get_render_result() == first_render,
			"unchanged battle preview did not reopen from its cache"
		)
		battle_preview_window.hide()
	_expect(
		fixed_buff_inspector != null and fixed_buff_inspector.is_visible_in_tree(),
		"shared tile-buff inspector is not visible in the path tab"
	)
	_expect(
		fixed_buff_inspector != null \
			and validation_inspector != null \
			and validation_inspector.is_visible_in_tree() \
			and validation_inspector.get_parent() == fixed_buff_inspector.get_parent() \
			and validation_inspector.get_index() < fixed_buff_inspector.get_index() \
			and not (editor.get("_validation_label") as RichTextLabel).text.is_empty(),
		"validation result is not fixed above the selected-area buff inspector"
	)
	if canvas != null:
		var canvas_cell_size: float = canvas.get("_cell_size")
		var cursor_position := Vector2(10.0, 8.0) * canvas_cell_size \
			/ float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
		for capacity in PackedInt32Array([1, 3, 5]):
			var centered_anchor: Vector2i = canvas.call(
				"_get_centered_room_anchor",
				cursor_position,
				capacity
			)
			var centered_rect: Rect2 = canvas.call(
				"_get_room_rect",
				Vector2i(centered_anchor / RoomFootprint.SUBCELLS_PER_MAP_CELL),
				capacity,
				centered_anchor
			)
			_expect(
				centered_rect.get_center().is_equal_approx(cursor_position),
				"room capacity %d preview was not centered on the cursor" % capacity
			)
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
		var default_guard := document.get_path_marker_at(Vector2i(20, 7))
		var default_nest := document.get_path_marker_at(Vector2i(23, 7))
		_expect(
			default_guard != null \
				and default_guard.kind == DungeonMapGraphNodeKind.Value.HERO_GUARD \
				and default_guard.room_capacity == DungeonObjectiveRoomFootprint.CAPACITY \
				and (not default_guard.room_entrance_connections.is_empty() \
					or not RoomAdjacencyPolicy.new(
						PrototypePathPieceCatalog.new()
					).get_connected_directions(document, default_guard.id).is_empty()),
			"default hero guard is not a three-unit objective room"
		)
		_expect(
			default_nest != null \
				and default_nest.kind == DungeonMapGraphNodeKind.Value.NEST \
				and default_nest.room_capacity == DungeonObjectiveRoomFootprint.CAPACITY,
			"default nest is not a three-unit objective room near the right edge"
		)
		_expect(
			not DungeonObjectiveRoomFootprint.get_subcell_rect(
				default_guard.grid_position
			).intersects(DungeonObjectiveRoomFootprint.get_subcell_rect(
				default_nest.grid_position
			)),
			"default hero guard and nest objective rooms overlap"
		)
		var validation := DungeonMapGraphBuilder.new(PrototypePathPieceCatalog.new()).validate(document)
		_expect(validation.is_valid(), "default editor map must be valid: %s" % [validation.get_errors()])
	var mode_tabs := editor.find_child("MapEditorModeTabs", true, false) as TabBar
	var master_buff_visibility := editor.find_child(
		"TileBuffMasterVisibilityButton",
		true,
		false
	) as TileBuffVisibilityButton
	_expect(
		mode_tabs != null and mode_tabs.tab_count == 3,
		"map editor must expose path, tile-buff, and map-property tabs"
	)
	_expect(
		master_buff_visibility != null and master_buff_visibility.button_pressed,
		"master tile-buff visibility did not start enabled"
	)
	var selected_path_style_found := false
	for piece_button in editor.get("_piece_buttons") as Array[PathPiecePaletteButton]:
		if not piece_button.button_pressed:
			continue
		var pressed_style := piece_button.get_theme_stylebox("pressed") as StyleBoxFlat
		selected_path_style_found = pressed_style != null \
			and pressed_style.border_width_left >= 3 \
			and pressed_style.border_color == MapEditorPaletteStyle.SELECTED_BORDER_COLOR
		break
	_expect(selected_path_style_found, "selected path tool does not have a high-contrast outline")
	if mode_tabs != null and canvas != null:
		var canvas_scroll := editor.get("_canvas_scroll") as ScrollContainer
		var initial_canvas_view_rect := canvas_scroll.get_global_rect()
		mode_tabs.current_tab = 2
		await process_frame
		var map_properties_panel := editor.find_child(
			"MapPropertiesPanel",
			true,
			false
		) as Control
		_expect(
			map_properties_panel != null \
				and map_properties_panel.is_visible_in_tree() \
				and not canvas.get("_tile_buff_editing_active") \
				and canvas_scroll.get_global_rect() == initial_canvas_view_rect,
			"map-property tab did not replace only the fixed-width sidebar content"
		)
		mode_tabs.current_tab = 1
		await process_frame
		_expect(
			canvas.get("_tile_buff_editing_active") \
				and canvas_scroll.get_global_rect() == initial_canvas_view_rect,
			"tile-buff tab changed the canvas layout or interaction mode"
		)
		editor.call("_on_tile_buff_add_pressed")
		var add_dialog := editor.get("_tile_buff_add_dialog") as AcceptDialog
		var type_select := editor.get("_tile_buff_add_type_select") as OptionButton
		var effect_select := editor.get("_tile_buff_add_effect_select") as OptionButton
		var flat_value_spin := editor.get("_tile_buff_add_flat_value_spin") as SpinBox
		var percentage_spin := editor.get("_tile_buff_add_percentage_spin") as SpinBox
		var duration_spin := editor.get("_tile_buff_add_duration_seconds_spin") as SpinBox
		var cooldown_spin := editor.get("_tile_buff_add_cooldown_seconds_spin") as SpinBox
		await process_frame
		await process_frame
		var add_button := add_dialog.get_ok_button()
		var editor_window_size := editor.get_window().size
		_expect(
			add_dialog != null \
				and add_dialog.visible \
				and add_button.is_visible_in_tree() \
				and add_dialog.position.y >= 0 \
				and add_dialog.position.y + add_dialog.size.y <= editor_window_size.y \
				and add_button.get_screen_position().y + add_button.size.y \
					<= editor_window_size.y,
			"tile-buff add dialog is too tall to show its confirmation button: " \
				+ "window=%s dialog_pos=%s dialog_size=%s button_pos=%s button_size=%s" % [
					editor_window_size,
					add_dialog.position,
					add_dialog.size,
					add_button.get_screen_position(),
					add_button.size,
				]
		)
		_expect(
			type_select.item_count == 5 \
				and not type_select.disabled \
				and effect_select.disabled \
				and not flat_value_spin.editable \
				and not percentage_spin.editable \
				and not duration_spin.editable \
				and not cooldown_spin.editable \
				and add_button.disabled,
			"four-step buff dialog did not start with only step one enabled"
		)
		for type_index in range(1, 5):
			if type_index > 1:
				editor.call("_on_tile_buff_add_pressed")
			type_select.select(type_index)
			editor.call("_on_tile_buff_add_type_selected", type_index)
			var expected_effect_count := 6 if type_index in [1, 2] else 7
			_expect(
				not effect_select.disabled \
					and effect_select.item_count == expected_effect_count \
					and not flat_value_spin.editable \
					and not percentage_spin.editable \
					and not duration_spin.editable \
					and not cooldown_spin.editable,
				"step one did not filter ally movement and unlock only the effect selection"
			)
			effect_select.select(1)
			editor.call("_on_tile_buff_add_effect_selected", 1)
			_expect(
				flat_value_spin.editable \
					and percentage_spin.editable \
					and duration_spin.editable \
					and not cooldown_spin.editable \
					and flat_value_spin.min_value == 0.0 \
					and percentage_spin.min_value == 0.0 \
					and percentage_spin.max_value == 100.0 \
					and duration_spin.min_value == 0.0,
				"steps three and four do not expose the required integer inputs"
			)
			editor.call("_on_tile_buff_add_numeric_value_changed", 0.0)
			_expect(
				add_button.disabled,
				"a buff with both flat and percentage values at zero was accepted"
			)
			flat_value_spin.value = float(type_index)
			percentage_spin.value = float(type_index * 10)
			duration_spin.value = 0.0 if type_index == 1 else 30.0
			editor.call("_on_tile_buff_add_numeric_value_changed", 0.0)
			if type_index > 1:
				_expect(cooldown_spin.editable, "positive duration did not enable cooldown")
				cooldown_spin.value = 15.0
			else:
				_expect(
					not cooldown_spin.editable and cooldown_spin.value == 0.0,
					"permanent duration did not disable and clear cooldown"
				)
			_expect(not add_button.disabled, "numeric values did not enable buff creation")
			editor.call("_on_tile_buff_add_dialog_confirmed")
		document = editor.get_document()
		_expect(
			document.tile_buff_palette_ids.size() == 4,
			"four-step add dialog did not add one authored buff per completed selection"
		)
		var authored_buff := TileBuffAuthoringDefinition.from_buff_id(
			document.tile_buff_palette_ids[0]
		)
		_expect(
			authored_buff != null \
				and authored_buff.flat_value == 1 \
				and authored_buff.percentage_value == 10 \
				and authored_buff.duration_seconds == 0 \
				and authored_buff.cooldown_seconds == 0,
			"dual values or permanent cycle did not round-trip through the stable ID"
		)
		var cycling_buff := TileBuffAuthoringDefinition.from_buff_id(
			document.tile_buff_palette_ids[1]
		)
		_expect(
			cycling_buff != null \
				and cycling_buff.duration_seconds == 30 \
				and cycling_buff.cooldown_seconds == 15,
			"duration and cooldown cycle did not round-trip through the stable ID"
		)
		var previous_version_buff := TileBuffAuthoringDefinition.from_buff_id(
			&"map_buff.authored.ally_beneficial.physical_attack.flat_2.percent_20.seconds_30.v2"
		)
		_expect(
			previous_version_buff != null \
				and previous_version_buff.duration_seconds == 30 \
				and previous_version_buff.cooldown_seconds == 0,
			"the previous authored-buff ID version did not load with a safe cooldown"
		)
		var active_buff_id: StringName = editor.get("_active_tile_buff_id")
		var active_entry: TileBuffListEntry
		for entry in editor.get("_tile_buff_list_entries") as Array[TileBuffListEntry]:
			if entry.get_buff_id() == active_buff_id:
				active_entry = entry
				break
		var active_select_button := active_entry.get("_select_button") as Button
		var active_visibility_button := active_entry.get(
			"_visibility_button"
		) as TileBuffVisibilityButton
		var active_pressed_style := active_select_button.get_theme_stylebox(
			"pressed"
		) as StyleBoxFlat
		_expect(
			active_select_button.button_pressed \
				and "\n" in active_select_button.text \
				and active_select_button.custom_minimum_size.y >= 48.0 \
				and active_pressed_style != null \
				and active_pressed_style.border_color \
					== MapEditorPaletteStyle.SELECTED_BORDER_COLOR,
			"selected tile buff is not readable as a multi-line highlighted entry"
		)
		_expect(
			active_visibility_button.button_pressed \
				and active_buff_id not in (
					canvas.get("_hidden_tile_buff_ids") as Array[StringName]
				),
			"a newly added tile buff did not start with map visibility enabled"
		)
		master_buff_visibility.set_pressed_no_signal(false)
		master_buff_visibility.toggled.emit(false)
		_expect(
			not canvas.get("_tile_buffs_visible") \
				and active_visibility_button.button_pressed \
				and active_buff_id not in (
					canvas.get("_hidden_tile_buff_ids") as Array[StringName]
				),
			"master visibility did not hide all overlays while preserving per-buff state"
		)
		master_buff_visibility.set_pressed_no_signal(true)
		master_buff_visibility.toggled.emit(true)
		_expect(
			canvas.get("_tile_buffs_visible") \
				and active_visibility_button.button_pressed,
			"master visibility did not restore tile-buff overlays"
		)
		var hover_event := InputEventMouseMotion.new()
		hover_event.position = Vector2(5.5, 7.5) * canvas.get_cell_size()
		canvas._gui_input(hover_event)
		_expect(
			canvas.get("_hovered_position") == Vector2i(5, 7) \
				and canvas.call("_get_active_tile_buff_visual_definition") != null,
			"selected tile buff does not produce a map-hover preview"
		)
		var painted_positions: Array[Vector2i] = [
			Vector2i(5, 7),
			Vector2i(6, 7),
			Vector2i(7, 7),
		]
		editor.call("_on_tile_buff_stroke_started", painted_positions[0])
		editor.call("_on_tile_buff_stroke_extended", painted_positions[1])
		editor.call("_on_tile_buff_stroke_extended", painted_positions[2])
		editor.call("_on_tile_buff_stroke_ended")
		for painted_position in painted_positions:
			var painted_set := document.get_tile_buff_set_at(painted_position)
			_expect(
				painted_set != null and painted_set.buffs[0].buff_id == active_buff_id,
				"add stroke did not paint every visited tile"
			)
		active_entry = null
		for entry in editor.get("_tile_buff_list_entries") as Array[TileBuffListEntry]:
			if entry.get_buff_id() == active_buff_id:
				active_entry = entry
				break
		_expect(
			active_entry != null and active_entry.get_application_rate_text() == "0.8%",
			"buff list did not show the applied-cell percentage over the full map grid"
		)
		editor.call("_on_tile_buff_stroke_started", painted_positions[1])
		editor.call("_on_tile_buff_stroke_extended", painted_positions[0])
		editor.call("_on_tile_buff_stroke_extended", painted_positions[2])
		editor.call("_on_tile_buff_stroke_ended")
		for painted_position in painted_positions:
			_expect(
				document.get_tile_buff_set_at(painted_position) != null,
				"ordinary painting removed a buff from an already-painted tile"
			)
		editor.call("_on_tile_buff_stroke_started", painted_positions[1], true)
		editor.call("_on_tile_buff_stroke_extended", painted_positions[0])
		editor.call("_on_tile_buff_stroke_extended", painted_positions[2])
		editor.call("_on_tile_buff_stroke_ended")
		for painted_position in painted_positions:
			_expect(
				document.get_tile_buff_set_at(painted_position) == null,
				"remove stroke did not erase every visited tile"
			)
		editor.call("_on_undo_pressed")
		document = editor.get_document()
		for painted_position in painted_positions:
			_expect(
				document.get_tile_buff_set_at(painted_position) != null,
				"one undo did not restore the entire removed drag stroke"
			)
		active_entry = null
		for entry in editor.get("_tile_buff_list_entries") as Array[TileBuffListEntry]:
			if entry.get_buff_id() == active_buff_id:
				active_entry = entry
				break
		var overflow_button := active_entry.get(
			"_overflow_button"
		) as TileBuffOverflowMenuButton
		var overflow_popup := overflow_button.get_popup()
		_expect(
			not overflow_popup.is_item_disabled(
				overflow_popup.get_item_index(TileBuffOverflowMenuButton.EDIT_ITEM_ID)
			),
			"authored buff overflow menu did not enable editing"
		)
		var previous_active_buff_id := active_buff_id
		editor.call("_on_tile_buff_edit_requested", previous_active_buff_id)
		await process_frame
		await process_frame
		_expect(
			add_dialog.visible \
				and add_dialog.title == tr(&"DEV_MAP_EDITOR_TILE_BUFF_EDIT_DIALOG_TITLE") \
				and flat_value_spin.value == 4.0 \
				and percentage_spin.value == 40.0 \
				and duration_spin.value == 30.0 \
				and cooldown_spin.value == 15.0,
			"buff edit dialog did not restore every authored field: " \
				+ "visible=%s title=%s flat=%s percent=%s duration=%s cooldown=%s" % [
					add_dialog.visible,
					add_dialog.title,
					flat_value_spin.value,
					percentage_spin.value,
					duration_spin.value,
					cooldown_spin.value,
				]
		)
		type_select.select(1)
		editor.call("_on_tile_buff_add_type_selected", 1)
		effect_select.select(2)
		editor.call("_on_tile_buff_add_effect_selected", 2)
		flat_value_spin.value = 77.0
		percentage_spin.value = 33.0
		duration_spin.value = 45.0
		editor.call("_on_tile_buff_add_numeric_value_changed", 0.0)
		cooldown_spin.value = 12.0
		editor.call("_on_tile_buff_add_dialog_confirmed")
		document = editor.get_document()
		active_buff_id = StringName(editor.get("_active_tile_buff_id"))
		var edited_buff := TileBuffAuthoringDefinition.from_buff_id(active_buff_id)
		_expect(
			previous_active_buff_id not in document.tile_buff_palette_ids \
				and active_buff_id in document.tile_buff_palette_ids \
				and edited_buff != null \
				and edited_buff.buff_type \
					== DungeonMapTileBuffType.Value.ALLY_BENEFICIAL \
				and edited_buff.effect == TileBuffAuthoringDefinition.Effect.MAGIC_ATTACK \
				and edited_buff.flat_value == 77 \
				and edited_buff.percentage_value == 33 \
				and edited_buff.duration_seconds == 45 \
				and edited_buff.cooldown_seconds == 12,
			"editing did not replace the complete buff definition"
		)
		for painted_position in painted_positions:
			var edited_set := document.get_tile_buff_set_at(painted_position)
			_expect(
				edited_set != null \
					and active_buff_id in edited_set.get_buff_ids(
						DungeonMapTileBuffType.Value.ALLY_BENEFICIAL
					) \
					and previous_active_buff_id not in edited_set.get_buff_ids(
						DungeonMapTileBuffType.Value.ENEMY_HARMFUL
					),
				"editing a buff did not preserve and retarget its applied tiles"
			)
		editor.call(
			"_on_tile_buff_visibility_changed",
			active_buff_id,
			false
		)
		_expect(
			active_buff_id in (canvas.get("_hidden_tile_buff_ids") as Array[StringName]),
			"buff-list visibility button did not hide the buff on the canvas"
		)
		var other_buff_id := document.tile_buff_palette_ids[1]
		_expect(
			is_equal_approx(
				canvas.call("_get_tile_buff_draw_alpha", active_buff_id),
				1.0
			) and is_equal_approx(
				canvas.call("_get_tile_buff_draw_alpha", other_buff_id),
				0.18
			),
			"active tile buff is not emphasized over unselected buffs"
		)
		editor.call(
			"_select_buff_inspection_target",
			painted_positions[0],
			painted_positions[0] * RoomFootprint.SUBCELLS_PER_MAP_CELL
		)
		editor.call("_on_tile_buff_selected", other_buff_id)
		_expect(
			editor.get("_selected_tile_buff_position") == Vector2i(-1, -1) \
				and canvas.get("_selected_tile_buff_position") == Vector2i(-1, -1),
			"selecting a buff brush did not clear the inspected map cell"
		)
		editor.call("_on_tile_buff_selected", other_buff_id)
		_expect(
			StringName(editor.get("_active_tile_buff_id")).is_empty() \
				and is_equal_approx(
					canvas.call("_get_tile_buff_draw_alpha", active_buff_id),
					1.0
				) and is_equal_approx(
					canvas.call("_get_tile_buff_draw_alpha", other_buff_id),
					1.0
				),
			"clearing the tile-buff selection did not emphasize every buff"
		)
		var inspect_button := editor.find_child(
			"TileBuffSelectionButton",
			true,
			false
		) as Button
		inspect_button.button_pressed = true
		editor.call("_on_tile_buff_selection_mode_pressed")
		editor.call("_on_tile_buff_cell_selected", painted_positions[0])
		var details_label := editor.get("_tile_buff_selection_details_label") as Label
		var details_container := editor.get(
			"_tile_buff_selection_details_container"
		) as VBoxContainer
		_expect(
			editor.get("_tile_buff_selection_mode") \
				and canvas.get("_tile_buff_selection_mode") \
				and StringName(editor.get("_active_tile_buff_id")).is_empty() \
				and not details_label.text.is_empty() \
				and details_container.get_child_count() > 1 \
				and details_label.text != tr(&"DEV_MAP_EDITOR_TILE_BUFF_SELECTED_NONE"),
			"tile inspection mode did not show readable buff cards"
		)
		editor.call("_on_tile_buff_remove_requested", active_buff_id)
		var remove_dialog := editor.get("_tile_buff_remove_dialog") as ConfirmationDialog
		await process_frame
		_expect(
			remove_dialog != null \
				and remove_dialog.visible \
				and "3" in remove_dialog.dialog_text,
			"tile-buff removal confirmation does not report applied tile count"
		)
		editor.call("_on_tile_buff_remove_confirmed")
		document = editor.get_document()
		_expect(
			active_buff_id not in document.tile_buff_palette_ids,
			"confirmed tile-buff removal did not remove the palette entry"
		)
		for painted_position in painted_positions:
			_expect(
				document.get_tile_buff_set_at(painted_position) == null,
				"confirmed tile-buff removal left an applied tile behind"
			)
		editor.call("_on_undo_pressed")
		document = editor.get_document()
		_expect(
			active_buff_id in document.tile_buff_palette_ids,
			"undo did not restore a removed tile-buff palette entry"
		)
		for painted_position in painted_positions:
			_expect(
				document.get_tile_buff_set_at(painted_position) != null,
				"undo did not restore tiles cleared by map-wide buff removal"
			)
		mode_tabs.current_tab = 0
		await process_frame
		editor.call(
			"_on_canvas_cell_pressed",
			painted_positions[0],
			painted_positions[0] * RoomFootprint.SUBCELLS_PER_MAP_CELL,
			false
		)
		_expect(
			not canvas.get("_tile_buff_editing_active") \
				and fixed_buff_inspector.is_visible_in_tree() \
				and details_container.get_child_count() > 1,
			"path tab did not keep the selected path's buff cards visible"
		)
		var path_palette_panel := editor.find_child(
			"PathPalettePanel",
			true,
			false
		) as Control
		var node_palette_scroll := editor.find_child(
			"NodePaletteScroll",
			true,
			false
		) as ScrollContainer
		_expect(
			path_palette_panel != null \
				and path_palette_panel.is_visible_in_tree() \
				and path_palette_panel.size.y > 0.0,
			"path palette panel collapsed after returning from the tile-buff tab"
		)
		_expect(
			node_palette_scroll != null \
				and node_palette_scroll.is_visible_in_tree() \
				and node_palette_scroll.size.y >= 180.0,
			"path node-list scroll area is not visible"
		)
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
	var node_eraser_buttons: Array[NodeEraserPaletteButton] = []
	_collect_node_eraser_buttons(editor, node_eraser_buttons)
	_expect(node_eraser_buttons.size() == 1, "node list must display one full-node eraser")
	var node_kind_buttons: Array[NodeKindPaletteButton] = []
	_collect_node_kind_buttons(editor, node_kind_buttons)
	_expect(node_kind_buttons.size() == 4, "node list must display entrance, hero, nest, and facility nodes")
	for node_kind_button in node_kind_buttons:
		if DungeonMapGraphNodeKind.is_objective_room(node_kind_button.get_kind()):
			_expect(
				node_kind_button.disabled,
				"an already placed objective room remained available for duplicate placement"
			)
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
	var temporary_selection_position := document.nodes[0].grid_position
	canvas.set_selected_positions([temporary_selection_position])
	editor.call(
		"_select_buff_inspection_target",
		temporary_selection_position,
		temporary_selection_position * RoomFootprint.SUBCELLS_PER_MAP_CELL
	)
	editor.call("_set_alt_selection_active", false)
	_expect(
		not selection_buttons.is_empty() \
			and not selection_buttons[0].button_pressed \
			and canvas.get_selected_positions().is_empty() \
			and canvas.get("_selected_tile_buff_position") == Vector2i(-1, -1),
		"releasing Alt left the temporary tool or selection outlines active"
	)
	_expect(
		active_path_button != null and active_path_button.button_pressed,
		"releasing Alt did not restore the previously selected path node"
	)
	editor.call("_set_ctrl_node_eraser_active", true)
	_expect(
		not node_eraser_buttons.is_empty() and node_eraser_buttons[0].button_pressed,
		"holding Ctrl did not temporarily activate the node eraser"
	)
	_expect(
		canvas != null and canvas.get("_preview_node_eraser"),
		"holding Ctrl did not activate the node-deletion preview"
	)
	editor.call("_set_ctrl_node_eraser_active", false)
	_expect(
		not node_eraser_buttons.is_empty() and not node_eraser_buttons[0].button_pressed,
		"releasing Ctrl left the temporary node eraser active"
	)
	_expect(
		active_path_button != null and active_path_button.button_pressed,
		"releasing Ctrl did not restore the previously selected path node"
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

	var rejected_interior_entrance_position := Vector2i(2, 2)
	editor.call("_on_special_node_selected", DungeonMapGraphNodeKind.Value.ENTRANCE)
	editor.call(
		"_on_canvas_cell_pressed",
		rejected_interior_entrance_position,
		rejected_interior_entrance_position * 2,
		false
	)
	_expect(
		document.get_path_marker_at(rejected_interior_entrance_position) == null,
		"map editor placed an entrance away from the map boundary"
	)

	var standalone_marker_position := Vector2i(0, 1)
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
	editor.call("_on_path_piece_selected", PrototypePathPieceCatalog.HORIZONTAL_ID)
	_expect(
		canvas.get_selected_positions().is_empty() \
			and canvas.get("_selected_tile_buff_position") == Vector2i(-1, -1),
		"switching from selection to path placement left selection outlines behind"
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
		_right_click_at(
			canvas,
			(Vector2(default_entrance_position) + Vector2.ONE * 0.5) \
				* canvas.get_cell_size()
		)
		_expect(
			document.get_path_marker_at(default_entrance_position) != null,
			"right-click still deleted an entrance marker"
		)
		_expect(
			document.get_path_node_at(entrance_path_position) != null,
			"right-clicking an entrance marker changed its adjacent path"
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
	var path_palette_panel := editor.get("_path_palette_panel") as Control
	_expect(
		path_palette_panel != null \
			and _count_nodes_of_type(path_palette_panel, "OptionButton") == 0,
		"obsolete node-kind selector is still visible"
	)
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
				== Control.CURSOR_CROSS,
			"Ctrl does not select the node-eraser cursor"
		)
		_expect(not canvas.has_method("create_move_preview"), "canvas still exposes node movement")
		_expect(
			not editor.has_method("_on_canvas_tiles_move_requested"),
			"map editor still exposes the removed node-movement handler"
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
			var placed_room_rect: Rect2 = canvas.call(
				"_get_room_rect",
				room_position,
				3,
				room_anchor
			)
			_right_click_at(canvas, placed_room_rect.get_center())
			_expect(
				document.get_node_by_id(room.id) != null,
				"right-click still deleted a placed room"
			)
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
			canvas.get_selected_positions() == [room_position],
			"Alt + left-click did not retain room selection after movement was removed"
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

		if spaced_room != null:
			var room_preview := canvas.create_node_deletion_preview_document(spaced_room.id)
			_expect(
				room_preview != null and room_preview.get_node_by_id(spaced_room.id) == null,
				"node eraser did not preview room deletion"
			)
			_expect(
				document.get_node_by_id(spaced_room.id) != null,
				"node eraser preview deleted the room before confirmation"
			)
			editor.call("_on_canvas_node_erase_requested", spaced_room.id)
			_expect(
				editor.get_document().get_node_by_id(spaced_room.id) == null,
				"node eraser did not commit the previewed room deletion"
			)
			editor.call("_on_undo_pressed")
			document = editor.get_document()
			canvas = _find_map_editor_canvas(editor)
			_expect(
				document.get_node_by_id(spaced_room.id) != null,
				"node eraser deletion could not be undone"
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
			var corridor_bridge := RoomPathBridgePolicy.new(PrototypePathPieceCatalog.new())
			var first_has_east_passage := false
			var second_has_west_passage := false
			for connection in first_corridor_room.room_entrance_connections:
				if connection.port_direction == PathDirection.Value.EAST:
					first_has_east_passage = true
					break
			for connection in second_corridor_room.room_entrance_connections:
				if connection.port_direction == PathDirection.Value.WEST:
					second_has_west_passage = true
					break
			_expect(
				corridor_bridge.has_connection_between(
					converted,
					first_corridor_room.id,
					PathDirection.Value.EAST,
					second_corridor_room.id,
					PathDirection.Value.WEST
				) and first_has_east_passage and second_has_west_passage,
				"the path between two rooms did not remain a straight shared bridge"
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
					converted.get_path_node_at(Vector2i(5, 2)) != null,
					"right-clicking a cross path still deleted the node"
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
				single_room_contact_document.get_path_node_at(Vector2i(4, 3)) != null,
				"right-clicking a room-connected cross still deleted the node"
			)

		var offset_corridor_document := _create_room_editor_document()
		editor.call("_set_document", offset_corridor_document)
		editor.call("_on_room_selected", 1)
		var offset_room_preview := canvas.create_room_placement_preview_document(
			Vector2i(9, 4),
			1
		)
		var offset_preview_room := offset_room_preview.get_node_by_id(
			MapEditorCanvas.ROOM_PLACEMENT_PREVIEW_ID
		) if offset_room_preview != null else null
		_expect(
			offset_room_preview != null \
				and offset_preview_room != null \
				and offset_preview_room.room_entrance_connections.size() == 2,
			"a one-capacity room centered between two horizontal path nodes was rejected"
		)
		var centered_room_preview := canvas.create_room_placement_preview_document(
			Vector2i(8, 4),
			1
		)
		var preview_room := centered_room_preview.get_node_by_id(
			MapEditorCanvas.ROOM_PLACEMENT_PREVIEW_ID
		) if centered_room_preview != null else null
		_expect(
			centered_room_preview != null \
				and preview_room != null \
				and preview_room.room_entrance_connections.size() == 2 \
				and centered_room_preview.get_path_node_at(Vector2i(4, 2)) == null \
				and centered_room_preview.get_path_node_at(Vector2i(5, 2)) != null,
			"room hover preview did not include its resulting paths and passages"
		)
		editor.call("_on_canvas_cell_pressed", Vector2i(4, 2), Vector2i(9, 4), false)
		var offset_converted: DungeonMapGraphDocument = editor.get_document()
		var offset_room := offset_converted.get_room_node_at(Vector2i(4, 2))
		_expect(
			offset_room != null,
			"a centered one-capacity room spanning a corridor could not be placed"
		)
		if offset_room != null:
			_expect(
				offset_converted.get_path_node_at(Vector2i(4, 2)) == null \
					and offset_converted.get_path_node_at(Vector2i(5, 2)) == null,
				"the two path nodes crossing an offset room were not removed"
			)
			_expect(
				offset_room.room_entrance_connections.size() == 2,
				"a centered corridor room did not connect to both surviving paths"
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
		_expect(
			editor.get("_selected_tile_buff_position") == Vector2i(-1, -1) \
				and canvas.get("_selected_tile_buff_position") == Vector2i(-1, -1) \
				and canvas.get_selected_positions().is_empty(),
			"continuous room placement left a one-cell selection outline at the room corner"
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


func _collect_node_eraser_buttons(node: Node, result: Array[NodeEraserPaletteButton]) -> void:
	if node is NodeEraserPaletteButton:
		result.append(node as NodeEraserPaletteButton)
	for child in node.get_children():
		_collect_node_eraser_buttons(child, result)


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


func _right_click_at(canvas: MapEditorCanvas, local_position: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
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


func _find_room_connection_at(
	room: DungeonMapGraphNodeDocument,
	port_direction: int
) -> RoomEntranceConnectionDocument:
	if room == null:
		return null
	for connection in room.room_entrance_connections:
		if connection.port_direction == port_direction:
			return connection
	return null


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
