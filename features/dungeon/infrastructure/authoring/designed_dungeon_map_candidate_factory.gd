class_name DesignedDungeonMapCandidateFactory
extends RefCounted

const GRID_SIZE := Vector2i(25, 15)
const DEFENSE_ROW := 7
const HERO_GUARD_COLUMN := 20
const NEST_COLUMN := 23
const DEDICATED_FACILITY_ZONE := Rect2i(0, 0, 2, GRID_SIZE.y)

var _path_piece_catalog: PathPieceCatalog


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_path_piece_catalog = path_piece_catalog


## Creates a long alternating route whose mandatory bends expose several defense fronts.
func create_folded_front() -> DungeonMapGraphDocument:
	var positions: Array[Vector2i] = []
	_add_segment(positions, Vector2i(1, 7), Vector2i(4, 7))
	_add_segment(positions, Vector2i(4, 3), Vector2i(4, 7))
	_add_segment(positions, Vector2i(4, 3), Vector2i(10, 3))
	_add_segment(positions, Vector2i(10, 3), Vector2i(10, 11))
	_add_segment(positions, Vector2i(10, 11), Vector2i(16, 11))
	_add_segment(positions, Vector2i(16, 5), Vector2i(16, 11))
	_add_segment(positions, Vector2i(16, 5), Vector2i(20, 5))
	_add_segment(positions, Vector2i(20, 5), Vector2i(20, 7))
	_add_segment(positions, Vector2i(20, 7), Vector2i(NEST_COLUMN - 1, 7))
	return _create_document(
		&"stage.folded_front",
		&"STAGE_FOLDED_FRONT_NAME",
		positions
	)


## Creates two broad approach galleries that rejoin before a final bent guard corridor.
func create_twin_galleries() -> DungeonMapGraphDocument:
	var positions: Array[Vector2i] = []
	_add_segment(positions, Vector2i(1, 7), Vector2i(3, 7))
	_add_segment(positions, Vector2i(3, 3), Vector2i(3, 11))
	_add_segment(positions, Vector2i(3, 3), Vector2i(15, 3))
	_add_segment(positions, Vector2i(3, 11), Vector2i(15, 11))
	_add_segment(positions, Vector2i(9, 3), Vector2i(9, 11))
	_add_segment(positions, Vector2i(15, 3), Vector2i(15, 11))
	_add_segment(positions, Vector2i(15, 7), Vector2i(18, 7))
	_add_segment(positions, Vector2i(18, 4), Vector2i(18, 7))
	_add_segment(positions, Vector2i(18, 4), Vector2i(21, 4))
	_add_segment(positions, Vector2i(21, 4), Vector2i(21, 7))
	_add_segment(positions, Vector2i(21, 7), Vector2i(NEST_COLUMN - 1, 7))
	return _create_document(
		&"stage.twin_galleries",
		&"STAGE_TWIN_GALLERIES_NAME",
		positions
	)


## Creates a long outer coil with an inner shortcut that remains far from a straight route.
func create_spiral_bulwark() -> DungeonMapGraphDocument:
	var positions: Array[Vector2i] = []
	_add_segment(positions, Vector2i(1, 7), Vector2i(4, 7))
	_add_segment(positions, Vector2i(4, 2), Vector2i(4, 7))
	_add_segment(positions, Vector2i(4, 2), Vector2i(20, 2))
	_add_segment(positions, Vector2i(20, 2), Vector2i(20, 12))
	_add_segment(positions, Vector2i(6, 12), Vector2i(20, 12))
	_add_segment(positions, Vector2i(6, 5), Vector2i(6, 12))
	_add_segment(positions, Vector2i(6, 5), Vector2i(16, 5))
	_add_segment(positions, Vector2i(16, 5), Vector2i(16, 9))
	_add_segment(positions, Vector2i(10, 9), Vector2i(16, 9))
	_add_segment(positions, Vector2i(10, 7), Vector2i(10, 9))
	_add_segment(positions, Vector2i(10, 7), Vector2i(12, 7))
	_add_segment(positions, Vector2i(12, 7), Vector2i(NEST_COLUMN - 1, 7))
	return _create_document(
		&"stage.spiral_bulwark",
		&"STAGE_SPIRAL_BULWARK_NAME",
		positions
	)


func create_all() -> Array[DungeonMapGraphDocument]:
	return [
		create_folded_front(),
		create_twin_galleries(),
		create_spiral_bulwark(),
	]


func _create_document(
	map_id: StringName,
	display_name_key: StringName,
	path_positions: Array[Vector2i],
	hero_guard_position: Vector2i = Vector2i(HERO_GUARD_COLUMN, DEFENSE_ROW),
	nest_position: Vector2i = Vector2i(NEST_COLUMN, DEFENSE_ROW)
) -> DungeonMapGraphDocument:
	path_positions.sort_custom(
		func(first: Vector2i, second: Vector2i) -> bool:
			return first.y < second.y \
				or (first.y == second.y and first.x < second.x)
	)
	var document := DungeonMapGraphDocument.new()
	document.map_id = map_id
	document.display_name_key = display_name_key
	document.grid_size = GRID_SIZE
	document.dedicated_facility_zone = DEDICATED_FACILITY_ZONE
	for position in path_positions:
		document.nodes.append(_create_path_node(position, path_positions))
	return _add_path_markers(document, hero_guard_position, nest_position)


func _create_path_node(
	position: Vector2i,
	path_positions: Array[Vector2i]
) -> DungeonMapGraphNodeDocument:
	var connection_mask := 0
	for direction in [
		PathDirection.Value.NORTH,
		PathDirection.Value.EAST,
		PathDirection.Value.SOUTH,
		PathDirection.Value.WEST,
	]:
		if position + PathDirection.get_offset(direction) in path_positions:
			connection_mask |= direction
	var definition := _path_piece_catalog.get_definition_by_connection_mask(connection_mask)
	assert(definition != null, "designed map path connection must have a definition")
	var node := DungeonMapGraphNodeDocument.new()
	node.id = StringName("path_%d_%d" % [position.x, position.y])
	node.grid_position = position
	node.path_piece_id = definition.get_id()
	node.kind = DungeonMapGraphNodeKind.Value.PATH
	return node


func _add_path_markers(
	document: DungeonMapGraphDocument,
	hero_guard_position: Vector2i,
	nest_position: Vector2i
) -> DungeonMapGraphDocument:
	_add_path_marker(
		document,
		&"entrance",
		Vector2i(0, DEFENSE_ROW),
		DungeonMapGraphNodeKind.Value.ENTRANCE,
		PathDirection.Value.EAST
	)
	var planner := RoomPlacementPlanner.new(_path_piece_catalog)
	var with_guard := planner.create_document(
		document,
		hero_guard_position,
		DungeonObjectiveRoomFootprint.get_anchor_subcell(hero_guard_position),
		DungeonObjectiveRoomFootprint.CAPACITY,
		&"hero_guard",
		DungeonMapGraphNodeKind.Value.HERO_GUARD
	)
	assert(with_guard != null, "designed hero guard room must be placeable")
	var with_nest := planner.create_document(
		with_guard,
		nest_position,
		DungeonObjectiveRoomFootprint.get_anchor_subcell(nest_position),
		DungeonObjectiveRoomFootprint.CAPACITY,
		&"nest",
		DungeonMapGraphNodeKind.Value.NEST
	)
	assert(with_nest != null, "designed nest room must be placeable")
	return with_nest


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
	PathMarkerConnectionPolicy.new(_path_piece_catalog).connect_to_existing_path(
		document,
		marker
	)


func _add_segment(
	positions: Array[Vector2i],
	start: Vector2i,
	end: Vector2i
) -> void:
	assert(start.x == end.x or start.y == end.y, "map segment must be cardinal")
	var step := Vector2i(signi(end.x - start.x), signi(end.y - start.y))
	var position := start
	_append_unique(positions, position)
	while position != end:
		position += step
		_append_unique(positions, position)


func _append_unique(positions: Array[Vector2i], position: Vector2i) -> void:
	if position not in positions:
		positions.append(position)
