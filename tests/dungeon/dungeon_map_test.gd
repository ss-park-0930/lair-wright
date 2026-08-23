extends SceneTree

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("run_tests")


func run_tests() -> void:
	_test_first_map_is_valid_and_complete()
	_test_hero_guard_bypass_is_rejected()
	_test_path_piece_catalog_has_fixed_orientations()
	_test_straight_and_diagonal_layouts_are_valid()
	_test_mismatched_connection_is_rejected()
	_test_editable_layout_rejects_hero_bypass()

	if _failures.is_empty():
		print("DUNGEON_MAP_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _test_first_map_is_valid_and_complete() -> void:
	var catalog: DungeonMapCatalog = PrototypeDungeonMapCatalog.new()
	_expect(catalog.has_definition(PrototypeDungeonMapCatalog.FIRST_MAP_ID), "first map is missing")
	var definition := catalog.get_definition(PrototypeDungeonMapCatalog.FIRST_MAP_ID)
	_expect(definition != null, "first map could not be loaded")
	if definition == null:
		return
	var validation := DungeonMapValidator.new().validate(definition)
	_expect(validation.is_valid(), "first map validation failed: %s" % [validation.get_errors()])
	_expect(definition.get_grid_size() == Vector2i(24, 15), "first map grid size changed")
	_expect(definition.get_room_slots().size() == 6, "first map must expose six room slots")
	_expect(definition.get_facility_slots().size() == 4, "first map must expose four facility slots")
	_expect(definition.get_routes().size() == 3, "first map must expose three invasion routes")
	for route in definition.get_routes():
		var nodes := route.get_node_indices()
		_expect(definition.get_hero_guard_node() in nodes, "route bypassed the hero guard")
		_expect(nodes[nodes.size() - 1] == definition.get_nest_node(), "route did not end at the nest")


func _test_hero_guard_bypass_is_rejected() -> void:
	var source := PrototypeDungeonMapCatalog.new().get_definition(PrototypeDungeonMapCatalog.FIRST_MAP_ID)
	var bypass_edges := source.get_graph_edges()
	bypass_edges.append(Vector2i(source.get_entrance_nodes()[0], source.get_nest_node()))
	var invalid := DungeonMapDefinition.new(
		&"stage.invalid_bypass",
		&"STAGE_SPLIT_APPROACH_NAME",
		source.get_grid_size(),
		source.get_graph_nodes(),
		bypass_edges,
		source.get_entrance_nodes(),
		source.get_hero_guard_node(),
		source.get_nest_node(),
		source.get_room_slots(),
		source.get_facility_slots(),
		source.get_routes()
	)
	var validation := DungeonMapValidator.new().validate(invalid)
	_expect(not validation.is_valid(), "map with a hero bypass was accepted")
	_expect(
		validation.has_error(DungeonMapValidator.ERROR_NEST_BYPASSES_HERO),
		"hero bypass error was not reported"
	)


func _test_path_piece_catalog_has_fixed_orientations() -> void:
	var catalog: PathPieceCatalog = PrototypePathPieceCatalog.new()
	_expect(catalog.get_all_definitions().size() == 255, "catalog must resolve every non-empty eight-direction connection mask")
	_expect(catalog.get_palette_definitions().size() == 42, "path-piece palette must expose four diagonal-straight junctions and hide eight endpoint pieces")
	var horizontal := catalog.get_definition(PrototypePathPieceCatalog.HORIZONTAL_ID)
	var vertical := catalog.get_definition(PrototypePathPieceCatalog.VERTICAL_ID)
	var diagonal_nw_se := catalog.get_definition(PrototypePathPieceCatalog.DIAGONAL_NW_SE_ID)
	var diagonal_sw_ne := catalog.get_definition(PrototypePathPieceCatalog.DIAGONAL_SW_NE_ID)
	_expect(horizontal.has_connection(PathDirection.Value.EAST), "horizontal path must connect east")
	_expect(not horizontal.has_connection(PathDirection.Value.NORTH), "horizontal path cannot rotate into north")
	_expect(vertical.has_connection(PathDirection.Value.NORTH), "vertical path must connect north")
	_expect(diagonal_nw_se.has_connection(PathDirection.Value.NORTH_WEST), "NW-SE diagonal has wrong orientation")
	_expect(not diagonal_nw_se.has_connection(PathDirection.Value.NORTH_EAST), "NW-SE diagonal rotated implicitly")
	_expect(diagonal_sw_ne.has_connection(PathDirection.Value.NORTH_EAST), "SW-NE diagonal has wrong orientation")
	var transition_ids: Array[StringName] = [
		PrototypePathPieceCatalog.TRANSITION_NW_NORTH_ID,
		PrototypePathPieceCatalog.TRANSITION_NW_EAST_ID,
		PrototypePathPieceCatalog.TRANSITION_NW_SOUTH_ID,
		PrototypePathPieceCatalog.TRANSITION_NW_WEST_ID,
		PrototypePathPieceCatalog.TRANSITION_NE_NORTH_ID,
		PrototypePathPieceCatalog.TRANSITION_NE_EAST_ID,
		PrototypePathPieceCatalog.TRANSITION_NE_SOUTH_ID,
		PrototypePathPieceCatalog.TRANSITION_NE_WEST_ID,
		PrototypePathPieceCatalog.TRANSITION_SW_NORTH_ID,
		PrototypePathPieceCatalog.TRANSITION_SW_EAST_ID,
		PrototypePathPieceCatalog.TRANSITION_SW_SOUTH_ID,
		PrototypePathPieceCatalog.TRANSITION_SW_WEST_ID,
		PrototypePathPieceCatalog.TRANSITION_SE_NORTH_ID,
		PrototypePathPieceCatalog.TRANSITION_SE_EAST_ID,
		PrototypePathPieceCatalog.TRANSITION_SE_SOUTH_ID,
		PrototypePathPieceCatalog.TRANSITION_SE_WEST_ID,
	]
	for transition_id in transition_ids:
		_expect(catalog.has_definition(transition_id), "transition path piece is missing: %s" % transition_id)
	var transition_nw_east := catalog.get_definition(PrototypePathPieceCatalog.TRANSITION_NW_EAST_ID)
	_expect(transition_nw_east.has_connection(PathDirection.Value.NORTH_WEST), "NW-East transition must connect upper-left")
	_expect(transition_nw_east.has_connection(PathDirection.Value.EAST), "NW-East transition must connect right")
	_expect(not transition_nw_east.has_connection(PathDirection.Value.SOUTH), "NW-East transition rotated implicitly")
	_expect(not catalog.has_definition(&"path.blocker"), "empty map cells must replace the blocker path piece")
	for direction in PathDirection.get_all_values():
		var endpoint := catalog.get_definition_by_connection_mask(direction)
		_expect(endpoint != null, "direction endpoint is missing: %d" % direction)
		if endpoint != null:
			_expect(endpoint.get_connection_mask() == direction, "endpoint has the wrong connection mask")


func _test_straight_and_diagonal_layouts_are_valid() -> void:
	var straight_validation := DungeonPathLayoutValidator.new().validate(_create_straight_layout())
	_expect(straight_validation.is_valid(), "straight editable layout failed: %s" % [straight_validation.get_errors()])

	var catalog := PrototypePathPieceCatalog.new()
	var diagonal := catalog.get_definition(PrototypePathPieceCatalog.DIAGONAL_NW_SE_ID)
	var placements: Array[PathPiecePlacementState] = [
		PathPiecePlacementState.new(Vector2i(0, 0), diagonal, false),
		PathPiecePlacementState.new(Vector2i(1, 1), diagonal, false),
		PathPiecePlacementState.new(Vector2i(2, 2), diagonal, false),
	]
	var diagonal_layout := DungeonPathLayoutState.new(
		Vector2i(3, 3),
		placements,
		[Vector2i(0, 0)],
		Vector2i(1, 1),
		Vector2i(2, 2)
	)
	var diagonal_validation := DungeonPathLayoutValidator.new().validate(diagonal_layout)
	_expect(diagonal_validation.is_valid(), "diagonal layout failed: %s" % [diagonal_validation.get_errors()])


func _test_mismatched_connection_is_rejected() -> void:
	var layout := _create_straight_layout()
	var vertical := PrototypePathPieceCatalog.new().get_definition(PrototypePathPieceCatalog.VERTICAL_ID)
	layout.replace_piece(Vector2i(2, 1), vertical)
	var validation := DungeonPathLayoutValidator.new().validate(layout)
	_expect(not validation.is_valid(), "layout with mismatched connectors was accepted")
	_expect(
		validation.has_error(DungeonPathLayoutValidator.ERROR_CONNECTION_DANGLING),
		"dangling connector error was not reported"
	)
	_expect(
		validation.has_error(DungeonPathLayoutValidator.ERROR_ENTRANCE_DISCONNECTED),
		"disconnected entrance error was not reported"
	)


func _test_editable_layout_rejects_hero_bypass() -> void:
	var catalog := PrototypePathPieceCatalog.new()
	var horizontal := catalog.get_definition(PrototypePathPieceCatalog.HORIZONTAL_ID)
	var t_west_north_east := catalog.get_definition(PrototypePathPieceCatalog.T_WEST_NORTH_EAST_ID)
	var corner_east_south := catalog.get_definition(PrototypePathPieceCatalog.CORNER_EAST_SOUTH_ID)
	var corner_south_west := catalog.get_definition(PrototypePathPieceCatalog.CORNER_SOUTH_WEST_ID)
	var placements: Array[PathPiecePlacementState] = [
		PathPiecePlacementState.new(Vector2i(0, 1), horizontal, false),
		PathPiecePlacementState.new(Vector2i(1, 1), t_west_north_east, true),
		PathPiecePlacementState.new(Vector2i(2, 1), horizontal, false),
		PathPiecePlacementState.new(Vector2i(3, 1), t_west_north_east, true),
		PathPiecePlacementState.new(Vector2i(4, 1), horizontal, false),
		PathPiecePlacementState.new(Vector2i(1, 0), corner_east_south, true),
		PathPiecePlacementState.new(Vector2i(2, 0), horizontal, true),
		PathPiecePlacementState.new(Vector2i(3, 0), corner_south_west, true),
	]
	var layout := DungeonPathLayoutState.new(
		Vector2i(5, 3),
		placements,
		[Vector2i(0, 1)],
		Vector2i(2, 1),
		Vector2i(4, 1)
	)
	var validation := DungeonPathLayoutValidator.new().validate(layout)
	_expect(not validation.is_valid(), "editable route that bypasses the hero was accepted")
	_expect(
		validation.has_error(DungeonPathLayoutValidator.ERROR_NEST_BYPASSES_HERO),
		"editable hero bypass error was not reported"
	)


func _create_straight_layout() -> DungeonPathLayoutState:
	var horizontal := PrototypePathPieceCatalog.new().get_definition(PrototypePathPieceCatalog.HORIZONTAL_ID)
	var placements: Array[PathPiecePlacementState] = []
	for x in range(5):
		placements.append(PathPiecePlacementState.new(Vector2i(x, 1), horizontal, x == 2))
	return DungeonPathLayoutState.new(
		Vector2i(5, 3),
		placements,
		[Vector2i(0, 1)],
		Vector2i(3, 1),
		Vector2i(4, 1)
	)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
