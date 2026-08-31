class_name MapBattlePreviewGeometryBuilder
extends RefCounted

const ENTRANCE_BOUNDARY_POLICY := preload(
	"res://features/dungeon/infrastructure/authoring/entrance_boundary_policy.gd"
)

var _path_piece_catalog: PathPieceCatalog
var _room_path_connection_policy: RoomPathConnectionPolicy


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_path_piece_catalog = path_piece_catalog
	_room_path_connection_policy = RoomPathConnectionPolicy.new(path_piece_catalog)


## Converts authoring data into presentation-only excavation geometry.
## This conversion is intentionally performed only when battle preview opens.
func build(
	document: DungeonMapGraphDocument,
	corridor_width_in_cells: float
) -> DungeonExcavationGeometry:
	if document == null:
		return DungeonExcavationGeometry.new()
	_current_document = document
	var geometry := DungeonExcavationGeometry.new(document.grid_size)
	var width := maxf(0.1, corridor_width_in_cells)
	for node in document.nodes:
		match node.kind:
			DungeonMapGraphNodeKind.Value.PATH:
				_append_path_node(geometry, node, width)
			DungeonMapGraphNodeKind.Value.ROOM, \
			DungeonMapGraphNodeKind.Value.HERO_GUARD, \
			DungeonMapGraphNodeKind.Value.NEST:
				if RoomFootprint.is_valid_capacity(node.room_capacity):
					_append_room(geometry, node)
					_append_room_passages(geometry, node, width)
				else:
					_append_legacy_objective_room(geometry, node)
					_append_marker_passage(geometry, node, width)
			DungeonMapGraphNodeKind.Value.FACILITY:
				geometry.add_room(Rect2(Vector2(node.grid_position), Vector2.ONE))
			DungeonMapGraphNodeKind.Value.ENTRANCE:
				_append_marker_passage(geometry, node, width)
	return geometry


func _append_path_node(
	geometry: DungeonExcavationGeometry,
	node: DungeonMapGraphNodeDocument,
	width: float
) -> void:
	var definition := _path_piece_catalog.get_definition(node.path_piece_id)
	if definition == null or definition.is_blocker():
		return
	var center := Vector2(node.grid_position) + Vector2.ONE * 0.5
	for direction in definition.get_connections():
		geometry.add_segment(
			center,
			center + Vector2(PathDirection.get_offset(direction)) * 0.5,
			width
		)


func _append_room(
	geometry: DungeonExcavationGeometry,
	room: DungeonMapGraphNodeDocument
) -> void:
	var anchor := RoomFootprint.resolve_anchor_subcell(
		room.grid_position,
		room.room_subcell_position
	)
	var side := RoomFootprint.get_side_in_subcells(room.room_capacity)
	var logical_rect := Rect2(
		Vector2(anchor) / float(RoomFootprint.SUBCELLS_PER_MAP_CELL),
		Vector2.ONE * float(side) / float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
	)
	geometry.add_room(DungeonBattleRoomFootprint.create_visual_rect(
		logical_rect,
		geometry.get_map_size_in_cells()
	))


func _append_room_passages(
	geometry: DungeonExcavationGeometry,
	room: DungeonMapGraphNodeDocument,
	width: float
) -> void:
	for connection in room.room_entrance_connections:
		if not _room_path_connection_policy.is_connection_valid(
			_current_document,
			room,
			connection
		):
			continue
		geometry.add_segment(
			_room_path_connection_policy.get_authored_port_point(room, connection) \
				/ float(RoomFootprint.SUBCELLS_PER_MAP_CELL),
			_room_path_connection_policy.get_authored_connection_point(room, connection) \
				/ float(RoomFootprint.SUBCELLS_PER_MAP_CELL),
			width
		)


func _append_legacy_objective_room(
	geometry: DungeonExcavationGeometry,
	marker: DungeonMapGraphNodeDocument
) -> void:
	geometry.add_room(DungeonObjectiveRoomFootprint.get_map_rect(marker.grid_position))


var _current_document: DungeonMapGraphDocument


func _append_marker_passage(
	geometry: DungeonExcavationGeometry,
	marker: DungeonMapGraphNodeDocument,
	width: float
) -> void:
	if not PathDirection.is_valid(marker.marker_connection_direction):
		return
	var start := Vector2(marker.grid_position) + Vector2.ONE * 0.5
	var end := start + Vector2(PathDirection.get_offset(marker.marker_connection_direction))
	geometry.add_segment(start, end, width)
	if marker.kind != DungeonMapGraphNodeKind.Value.ENTRANCE:
		return
	var outward_direction: int = ENTRANCE_BOUNDARY_POLICY.get_outward_direction(
		marker.grid_position,
		_current_document.grid_size,
		marker.marker_connection_direction
	)
	if not PathDirection.is_valid(outward_direction):
		return
	geometry.add_boundary_opening(
		start,
		start + Vector2(PathDirection.get_offset(outward_direction)),
		width
	)
