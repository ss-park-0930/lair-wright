class_name PrototypePathPieceCatalog
extends PathPieceCatalog

const HORIZONTAL_ID := &"path.horizontal"
const VERTICAL_ID := &"path.vertical"
const DIAGONAL_NW_SE_ID := &"path.diagonal_nw_se"
const DIAGONAL_SW_NE_ID := &"path.diagonal_sw_ne"
const CORNER_NORTH_EAST_ID := &"path.corner_north_east"
const CORNER_EAST_SOUTH_ID := &"path.corner_east_south"
const CORNER_SOUTH_WEST_ID := &"path.corner_south_west"
const CORNER_WEST_NORTH_ID := &"path.corner_west_north"
const T_NORTH_EAST_SOUTH_ID := &"path.t_north_east_south"
const T_EAST_SOUTH_WEST_ID := &"path.t_east_south_west"
const T_SOUTH_WEST_NORTH_ID := &"path.t_south_west_north"
const T_WEST_NORTH_EAST_ID := &"path.t_west_north_east"
const CROSS_ORTHOGONAL_ID := &"path.cross_orthogonal"
const CROSS_DIAGONAL_ID := &"path.cross_diagonal"
const DIAGONAL_T_WITHOUT_NORTH_EAST_ID := &"path.diagonal_t_without_north_east"
const DIAGONAL_T_WITHOUT_SOUTH_EAST_ID := &"path.diagonal_t_without_south_east"
const DIAGONAL_T_WITHOUT_SOUTH_WEST_ID := &"path.diagonal_t_without_south_west"
const DIAGONAL_T_WITHOUT_NORTH_WEST_ID := &"path.diagonal_t_without_north_west"
const DIAGONAL_CORNER_NORTH_ID := &"path.diagonal_corner_north"
const DIAGONAL_CORNER_EAST_ID := &"path.diagonal_corner_east"
const DIAGONAL_CORNER_SOUTH_ID := &"path.diagonal_corner_south"
const DIAGONAL_CORNER_WEST_ID := &"path.diagonal_corner_west"
const DIAGONAL_JUNCTION_NORTH_ID := &"path.diagonal_junction_north"
const DIAGONAL_JUNCTION_EAST_ID := &"path.diagonal_junction_east"
const DIAGONAL_JUNCTION_SOUTH_ID := &"path.diagonal_junction_south"
const DIAGONAL_JUNCTION_WEST_ID := &"path.diagonal_junction_west"
const END_NORTH_ID := &"path.end_north"
const END_NORTH_EAST_ID := &"path.end_north_east"
const END_EAST_ID := &"path.end_east"
const END_SOUTH_EAST_ID := &"path.end_south_east"
const END_SOUTH_ID := &"path.end_south"
const END_SOUTH_WEST_ID := &"path.end_south_west"
const END_WEST_ID := &"path.end_west"
const END_NORTH_WEST_ID := &"path.end_north_west"
const TRANSITION_NW_NORTH_ID := &"path.transition_nw_north"
const TRANSITION_NW_EAST_ID := &"path.transition_nw_east"
const TRANSITION_NW_SOUTH_ID := &"path.transition_nw_south"
const TRANSITION_NW_WEST_ID := &"path.transition_nw_west"
const TRANSITION_NE_NORTH_ID := &"path.transition_ne_north"
const TRANSITION_NE_EAST_ID := &"path.transition_ne_east"
const TRANSITION_NE_SOUTH_ID := &"path.transition_ne_south"
const TRANSITION_NE_WEST_ID := &"path.transition_ne_west"
const TRANSITION_SW_NORTH_ID := &"path.transition_sw_north"
const TRANSITION_SW_EAST_ID := &"path.transition_sw_east"
const TRANSITION_SW_SOUTH_ID := &"path.transition_sw_south"
const TRANSITION_SW_WEST_ID := &"path.transition_sw_west"
const TRANSITION_SE_NORTH_ID := &"path.transition_se_north"
const TRANSITION_SE_EAST_ID := &"path.transition_se_east"
const TRANSITION_SE_SOUTH_ID := &"path.transition_se_south"
const TRANSITION_SE_WEST_ID := &"path.transition_se_west"
var _definitions: Array[PathPieceDefinition]
var _palette_definitions: Array[PathPieceDefinition]


func _init() -> void:
	_palette_definitions = [
		_create(HORIZONTAL_ID, &"PATH_HORIZONTAL", [PathDirection.Value.EAST, PathDirection.Value.WEST]),
		_create(VERTICAL_ID, &"PATH_VERTICAL", [PathDirection.Value.NORTH, PathDirection.Value.SOUTH]),
		_create(DIAGONAL_NW_SE_ID, &"PATH_DIAGONAL_NW_SE", [PathDirection.Value.NORTH_WEST, PathDirection.Value.SOUTH_EAST]),
		_create(DIAGONAL_SW_NE_ID, &"PATH_DIAGONAL_SW_NE", [PathDirection.Value.SOUTH_WEST, PathDirection.Value.NORTH_EAST]),
		_create(CORNER_NORTH_EAST_ID, &"PATH_CORNER_NORTH_EAST", [PathDirection.Value.NORTH, PathDirection.Value.EAST]),
		_create(CORNER_EAST_SOUTH_ID, &"PATH_CORNER_EAST_SOUTH", [PathDirection.Value.EAST, PathDirection.Value.SOUTH]),
		_create(CORNER_SOUTH_WEST_ID, &"PATH_CORNER_SOUTH_WEST", [PathDirection.Value.SOUTH, PathDirection.Value.WEST]),
		_create(CORNER_WEST_NORTH_ID, &"PATH_CORNER_WEST_NORTH", [PathDirection.Value.WEST, PathDirection.Value.NORTH]),
		_create(T_NORTH_EAST_SOUTH_ID, &"PATH_T_NORTH_EAST_SOUTH", [PathDirection.Value.NORTH, PathDirection.Value.EAST, PathDirection.Value.SOUTH]),
		_create(T_EAST_SOUTH_WEST_ID, &"PATH_T_EAST_SOUTH_WEST", [PathDirection.Value.EAST, PathDirection.Value.SOUTH, PathDirection.Value.WEST]),
		_create(T_SOUTH_WEST_NORTH_ID, &"PATH_T_SOUTH_WEST_NORTH", [PathDirection.Value.SOUTH, PathDirection.Value.WEST, PathDirection.Value.NORTH]),
		_create(T_WEST_NORTH_EAST_ID, &"PATH_T_WEST_NORTH_EAST", [PathDirection.Value.WEST, PathDirection.Value.NORTH, PathDirection.Value.EAST]),
		_create(CROSS_ORTHOGONAL_ID, &"PATH_CROSS_ORTHOGONAL", [PathDirection.Value.NORTH, PathDirection.Value.EAST, PathDirection.Value.SOUTH, PathDirection.Value.WEST]),
		_create(CROSS_DIAGONAL_ID, &"PATH_CROSS_DIAGONAL", [PathDirection.Value.NORTH_EAST, PathDirection.Value.SOUTH_EAST, PathDirection.Value.SOUTH_WEST, PathDirection.Value.NORTH_WEST]),
		_create(DIAGONAL_T_WITHOUT_NORTH_EAST_ID, &"PATH_DIAGONAL_T_WITHOUT_NORTH_EAST", [PathDirection.Value.SOUTH_EAST, PathDirection.Value.SOUTH_WEST, PathDirection.Value.NORTH_WEST]),
		_create(DIAGONAL_T_WITHOUT_SOUTH_EAST_ID, &"PATH_DIAGONAL_T_WITHOUT_SOUTH_EAST", [PathDirection.Value.NORTH_EAST, PathDirection.Value.SOUTH_WEST, PathDirection.Value.NORTH_WEST]),
		_create(DIAGONAL_T_WITHOUT_SOUTH_WEST_ID, &"PATH_DIAGONAL_T_WITHOUT_SOUTH_WEST", [PathDirection.Value.NORTH_EAST, PathDirection.Value.SOUTH_EAST, PathDirection.Value.NORTH_WEST]),
		_create(DIAGONAL_T_WITHOUT_NORTH_WEST_ID, &"PATH_DIAGONAL_T_WITHOUT_NORTH_WEST", [PathDirection.Value.NORTH_EAST, PathDirection.Value.SOUTH_EAST, PathDirection.Value.SOUTH_WEST]),
		_create(DIAGONAL_CORNER_NORTH_ID, &"PATH_DIAGONAL_CORNER_NORTH", [PathDirection.Value.NORTH_WEST, PathDirection.Value.NORTH_EAST]),
		_create(DIAGONAL_CORNER_EAST_ID, &"PATH_DIAGONAL_CORNER_EAST", [PathDirection.Value.NORTH_EAST, PathDirection.Value.SOUTH_EAST]),
		_create(DIAGONAL_CORNER_SOUTH_ID, &"PATH_DIAGONAL_CORNER_SOUTH", [PathDirection.Value.SOUTH_EAST, PathDirection.Value.SOUTH_WEST]),
		_create(DIAGONAL_CORNER_WEST_ID, &"PATH_DIAGONAL_CORNER_WEST", [PathDirection.Value.SOUTH_WEST, PathDirection.Value.NORTH_WEST]),
		_create(DIAGONAL_JUNCTION_NORTH_ID, &"PATH_DIAGONAL_JUNCTION_NORTH", [PathDirection.Value.SOUTH_WEST, PathDirection.Value.SOUTH_EAST, PathDirection.Value.NORTH]),
		_create(DIAGONAL_JUNCTION_EAST_ID, &"PATH_DIAGONAL_JUNCTION_EAST", [PathDirection.Value.NORTH_WEST, PathDirection.Value.SOUTH_WEST, PathDirection.Value.EAST]),
		_create(DIAGONAL_JUNCTION_SOUTH_ID, &"PATH_DIAGONAL_JUNCTION_SOUTH", [PathDirection.Value.NORTH_WEST, PathDirection.Value.NORTH_EAST, PathDirection.Value.SOUTH]),
		_create(DIAGONAL_JUNCTION_WEST_ID, &"PATH_DIAGONAL_JUNCTION_WEST", [PathDirection.Value.NORTH_EAST, PathDirection.Value.SOUTH_EAST, PathDirection.Value.WEST]),
		_create(TRANSITION_NW_NORTH_ID, &"PATH_TRANSITION_NW_NORTH", [PathDirection.Value.NORTH_WEST, PathDirection.Value.NORTH]),
		_create(TRANSITION_NW_EAST_ID, &"PATH_TRANSITION_NW_EAST", [PathDirection.Value.NORTH_WEST, PathDirection.Value.EAST]),
		_create(TRANSITION_NW_SOUTH_ID, &"PATH_TRANSITION_NW_SOUTH", [PathDirection.Value.NORTH_WEST, PathDirection.Value.SOUTH]),
		_create(TRANSITION_NW_WEST_ID, &"PATH_TRANSITION_NW_WEST", [PathDirection.Value.NORTH_WEST, PathDirection.Value.WEST]),
		_create(TRANSITION_NE_NORTH_ID, &"PATH_TRANSITION_NE_NORTH", [PathDirection.Value.NORTH_EAST, PathDirection.Value.NORTH]),
		_create(TRANSITION_NE_EAST_ID, &"PATH_TRANSITION_NE_EAST", [PathDirection.Value.NORTH_EAST, PathDirection.Value.EAST]),
		_create(TRANSITION_NE_SOUTH_ID, &"PATH_TRANSITION_NE_SOUTH", [PathDirection.Value.NORTH_EAST, PathDirection.Value.SOUTH]),
		_create(TRANSITION_NE_WEST_ID, &"PATH_TRANSITION_NE_WEST", [PathDirection.Value.NORTH_EAST, PathDirection.Value.WEST]),
		_create(TRANSITION_SW_NORTH_ID, &"PATH_TRANSITION_SW_NORTH", [PathDirection.Value.SOUTH_WEST, PathDirection.Value.NORTH]),
		_create(TRANSITION_SW_EAST_ID, &"PATH_TRANSITION_SW_EAST", [PathDirection.Value.SOUTH_WEST, PathDirection.Value.EAST]),
		_create(TRANSITION_SW_SOUTH_ID, &"PATH_TRANSITION_SW_SOUTH", [PathDirection.Value.SOUTH_WEST, PathDirection.Value.SOUTH]),
		_create(TRANSITION_SW_WEST_ID, &"PATH_TRANSITION_SW_WEST", [PathDirection.Value.SOUTH_WEST, PathDirection.Value.WEST]),
		_create(TRANSITION_SE_NORTH_ID, &"PATH_TRANSITION_SE_NORTH", [PathDirection.Value.SOUTH_EAST, PathDirection.Value.NORTH]),
		_create(TRANSITION_SE_EAST_ID, &"PATH_TRANSITION_SE_EAST", [PathDirection.Value.SOUTH_EAST, PathDirection.Value.EAST]),
		_create(TRANSITION_SE_SOUTH_ID, &"PATH_TRANSITION_SE_SOUTH", [PathDirection.Value.SOUTH_EAST, PathDirection.Value.SOUTH]),
		_create(TRANSITION_SE_WEST_ID, &"PATH_TRANSITION_SE_WEST", [PathDirection.Value.SOUTH_EAST, PathDirection.Value.WEST]),
	]
	_definitions = _palette_definitions.duplicate()
	_definitions.append_array([
		_create(END_NORTH_ID, &"PATH_END_NORTH", [PathDirection.Value.NORTH]),
		_create(END_NORTH_EAST_ID, &"PATH_END_NORTH_EAST", [PathDirection.Value.NORTH_EAST]),
		_create(END_EAST_ID, &"PATH_END_EAST", [PathDirection.Value.EAST]),
		_create(END_SOUTH_EAST_ID, &"PATH_END_SOUTH_EAST", [PathDirection.Value.SOUTH_EAST]),
		_create(END_SOUTH_ID, &"PATH_END_SOUTH", [PathDirection.Value.SOUTH]),
		_create(END_SOUTH_WEST_ID, &"PATH_END_SOUTH_WEST", [PathDirection.Value.SOUTH_WEST]),
		_create(END_WEST_ID, &"PATH_END_WEST", [PathDirection.Value.WEST]),
		_create(END_NORTH_WEST_ID, &"PATH_END_NORTH_WEST", [PathDirection.Value.NORTH_WEST]),
	])
	for connection_mask in range(1, PathDirection.ALL_MASK + 1):
		if get_definition_by_connection_mask(connection_mask) != null:
			continue
		_definitions.append(PathPieceDefinition.new(
			StringName("path.auto_%03d" % connection_mask),
			&"PATH_AUTO_CONNECTED",
			connection_mask
		))


func has_definition(piece_id: StringName) -> bool:
	return get_definition(piece_id) != null


func get_definition(piece_id: StringName) -> PathPieceDefinition:
	for definition in _definitions:
		if definition.get_id() == piece_id:
			return definition
	return null


func get_all_definitions() -> Array[PathPieceDefinition]:
	return _definitions.duplicate()


func get_palette_definitions() -> Array[PathPieceDefinition]:
	return _palette_definitions.duplicate()


func get_definition_by_connection_mask(connection_mask: int) -> PathPieceDefinition:
	for definition in _definitions:
		if definition.get_connection_mask() == connection_mask:
			return definition
	return null


func _create(id: StringName, display_name_key: StringName, directions: Array[int]) -> PathPieceDefinition:
	var mask := 0
	for direction in directions:
		mask |= direction
	return PathPieceDefinition.new(id, display_name_key, mask)
