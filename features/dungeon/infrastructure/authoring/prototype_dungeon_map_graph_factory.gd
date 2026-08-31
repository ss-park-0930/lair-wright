class_name PrototypeDungeonMapGraphFactory
extends RefCounted

const GRID_SIZE := Vector2i(25, 15)
const MAIN_ROW := 7
const UPPER_ROW := 3
const LOWER_ROW := 11
const FIRST_LOOP_COLUMN := 2
const LAST_LOOP_COLUMN := 18
const HERO_GUARD_POSITION := Vector2i(20, MAIN_ROW)
const NEST_POSITION := Vector2i(23, MAIN_ROW)
const CONNECTOR_COLUMNS: PackedInt32Array = [2, 6, 10, 14, 18]
const DEDICATED_FACILITY_ZONE := Rect2i(0, 0, 2, GRID_SIZE.y)

var _path_piece_catalog: PathPieceCatalog


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_path_piece_catalog = path_piece_catalog


## Creates an immediately playable lattice map that can be refined instead of drawn from scratch.
func create() -> DungeonMapGraphDocument:
	var document := DungeonMapGraphDocument.new()
	document.grid_size = GRID_SIZE
	document.dedicated_facility_zone = DEDICATED_FACILITY_ZONE
	var path_positions := _collect_path_positions()
	for position in path_positions:
		document.nodes.append(_create_path_node(position, path_positions))
	return _add_path_markers(document)


func _collect_path_positions() -> Array[Vector2i]:
	var positions: Array[Vector2i] = []
	for x in range(1, NEST_POSITION.x):
		_append_unique(positions, Vector2i(x, MAIN_ROW))
	for x in range(FIRST_LOOP_COLUMN, LAST_LOOP_COLUMN + 1):
		_append_unique(positions, Vector2i(x, UPPER_ROW))
		_append_unique(positions, Vector2i(x, LOWER_ROW))
	for x in CONNECTOR_COLUMNS:
		for y in range(UPPER_ROW, LOWER_ROW + 1):
			_append_unique(positions, Vector2i(x, y))
	positions.sort_custom(func(first: Vector2i, second: Vector2i) -> bool:
		return first.y < second.y or (first.y == second.y and first.x < second.x)
	)
	return positions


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
	assert(definition != null, "default map path connection must have a definition")
	var node := DungeonMapGraphNodeDocument.new()
	node.id = StringName("path_%d_%d" % [position.x, position.y])
	node.grid_position = position
	node.path_piece_id = definition.get_id()
	node.kind = DungeonMapGraphNodeKind.Value.PATH
	return node


func _add_path_markers(document: DungeonMapGraphDocument) -> DungeonMapGraphDocument:
	_add_path_marker(
		document,
		&"entrance",
		Vector2i(0, MAIN_ROW),
		DungeonMapGraphNodeKind.Value.ENTRANCE,
		PathDirection.Value.EAST
	)
	var planner := RoomPlacementPlanner.new(_path_piece_catalog)
	var with_guard := planner.create_document(
		document,
		HERO_GUARD_POSITION,
		DungeonObjectiveRoomFootprint.get_anchor_subcell(HERO_GUARD_POSITION),
		DungeonObjectiveRoomFootprint.CAPACITY,
		&"hero_guard",
		DungeonMapGraphNodeKind.Value.HERO_GUARD
	)
	assert(with_guard != null, "default hero guard room must be placeable")
	var with_nest := planner.create_document(
		with_guard,
		NEST_POSITION,
		DungeonObjectiveRoomFootprint.get_anchor_subcell(NEST_POSITION),
		DungeonObjectiveRoomFootprint.CAPACITY,
		&"nest",
		DungeonMapGraphNodeKind.Value.NEST
	)
	assert(with_nest != null, "default nest room must be placeable")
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
	PathMarkerConnectionPolicy.new(_path_piece_catalog).connect_to_existing_path(document, marker)


func _append_unique(positions: Array[Vector2i], position: Vector2i) -> void:
	if position not in positions:
		positions.append(position)
