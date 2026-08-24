class_name PrototypeTileBuffVisualCatalog
extends RefCounted

const ALLY_BENEFICIAL_A_ID := &"map_buff.ally_beneficial_a"
const ALLY_BENEFICIAL_B_ID := &"map_buff.ally_beneficial_b"
const ALLY_HARMFUL_A_ID := &"map_buff.ally_harmful_a"
const ALLY_HARMFUL_B_ID := &"map_buff.ally_harmful_b"
const ENEMY_BENEFICIAL_A_ID := &"map_buff.enemy_beneficial_a"
const ENEMY_BENEFICIAL_B_ID := &"map_buff.enemy_beneficial_b"
const ENEMY_HARMFUL_A_ID := &"map_buff.enemy_harmful_a"
const ENEMY_HARMFUL_B_ID := &"map_buff.enemy_harmful_b"

const _FALLBACK_COLORS: Array[Color] = [
	Color("e45756"),
	Color("f28e2b"),
	Color("edc948"),
	Color("59a14f"),
	Color("4e79a7"),
	Color("6f5bd3"),
	Color("b07aa1"),
	Color("ff9da7"),
]

var _definitions: Array[TileBuffVisualDefinition] = []


func _init() -> void:
	_definitions = [
		_create_definition(
			ALLY_BENEFICIAL_A_ID,
			&"DEV_MAP_BUFF_ALLY_BENEFICIAL_A",
			DungeonMapTileBuffType.Value.ALLY_BENEFICIAL,
			TileBuffVisualDefinition.Direction.HORIZONTAL,
			TileBuffVisualDefinition.LinePattern.SOLID,
			Color("4e79a7"),
			TileBuffVisualDefinition.BorderPattern.SOLID
		),
		_create_definition(
			ALLY_BENEFICIAL_B_ID,
			&"DEV_MAP_BUFF_ALLY_BENEFICIAL_B",
			DungeonMapTileBuffType.Value.ALLY_BENEFICIAL,
			TileBuffVisualDefinition.Direction.DIAGONAL_DOWN,
			TileBuffVisualDefinition.LinePattern.DASHED,
			Color("59a14f"),
			TileBuffVisualDefinition.BorderPattern.DASHED
		),
		_create_definition(
			ALLY_HARMFUL_A_ID,
			&"DEV_MAP_BUFF_ALLY_HARMFUL_A",
			DungeonMapTileBuffType.Value.ALLY_HARMFUL,
			TileBuffVisualDefinition.Direction.VERTICAL,
			TileBuffVisualDefinition.LinePattern.DOUBLE,
			Color("b07aa1"),
			TileBuffVisualDefinition.BorderPattern.SOLID
		),
		_create_definition(
			ALLY_HARMFUL_B_ID,
			&"DEV_MAP_BUFF_ALLY_HARMFUL_B",
			DungeonMapTileBuffType.Value.ALLY_HARMFUL,
			TileBuffVisualDefinition.Direction.DIAGONAL_UP,
			TileBuffVisualDefinition.LinePattern.SOLID,
			Color("ff9da7"),
			TileBuffVisualDefinition.BorderPattern.DASHED
		),
		_create_definition(
			ENEMY_BENEFICIAL_A_ID,
			&"DEV_MAP_BUFF_ENEMY_BENEFICIAL_A",
			DungeonMapTileBuffType.Value.ENEMY_BENEFICIAL,
			TileBuffVisualDefinition.Direction.DIAGONAL_DOWN,
			TileBuffVisualDefinition.LinePattern.DOUBLE,
			Color("f28e2b"),
			TileBuffVisualDefinition.BorderPattern.SOLID
		),
		_create_definition(
			ENEMY_BENEFICIAL_B_ID,
			&"DEV_MAP_BUFF_ENEMY_BENEFICIAL_B",
			DungeonMapTileBuffType.Value.ENEMY_BENEFICIAL,
			TileBuffVisualDefinition.Direction.HORIZONTAL,
			TileBuffVisualDefinition.LinePattern.DASHED,
			Color("edc948"),
			TileBuffVisualDefinition.BorderPattern.DASHED
		),
		_create_definition(
			ENEMY_HARMFUL_A_ID,
			&"DEV_MAP_BUFF_ENEMY_HARMFUL_A",
			DungeonMapTileBuffType.Value.ENEMY_HARMFUL,
			TileBuffVisualDefinition.Direction.DIAGONAL_UP,
			TileBuffVisualDefinition.LinePattern.DOUBLE,
			Color("e45756"),
			TileBuffVisualDefinition.BorderPattern.SOLID
		),
		_create_definition(
			ENEMY_HARMFUL_B_ID,
			&"DEV_MAP_BUFF_ENEMY_HARMFUL_B",
			DungeonMapTileBuffType.Value.ENEMY_HARMFUL,
			TileBuffVisualDefinition.Direction.VERTICAL,
			TileBuffVisualDefinition.LinePattern.DASHED,
			Color("6f5bd3"),
			TileBuffVisualDefinition.BorderPattern.DASHED
		),
	]


func get_definitions() -> Array[TileBuffVisualDefinition]:
	return _definitions.duplicate()


func get_definition(buff_id: StringName) -> TileBuffVisualDefinition:
	for definition in _definitions:
		if definition.buff_id == buff_id:
			return definition
	return null


func get_definition_or_fallback(
	buff_id: StringName,
	buff_type: DungeonMapTileBuffType.Value
) -> TileBuffVisualDefinition:
	var definition := get_definition(buff_id)
	if definition != null:
		return definition
	var stable_index := absi(String(buff_id).hash())
	return _create_definition(
		buff_id,
		buff_id,
		buff_type,
		stable_index % (TileBuffVisualDefinition.Direction.DIAGONAL_UP + 1),
		stable_index % (TileBuffVisualDefinition.LinePattern.DOUBLE + 1),
		_FALLBACK_COLORS[stable_index % _FALLBACK_COLORS.size()],
		stable_index % (TileBuffVisualDefinition.BorderPattern.DASHED + 1)
	)


func _create_definition(
	buff_id: StringName,
	display_name_key: StringName,
	buff_type: DungeonMapTileBuffType.Value,
	direction: TileBuffVisualDefinition.Direction,
	line_pattern: TileBuffVisualDefinition.LinePattern,
	color: Color,
	border_pattern: TileBuffVisualDefinition.BorderPattern
) -> TileBuffVisualDefinition:
	var result := TileBuffVisualDefinition.new()
	result.buff_id = buff_id
	result.display_name_key = display_name_key
	result.buff_type = buff_type
	result.direction = direction
	result.line_pattern = line_pattern
	result.color = color
	result.border_pattern = border_pattern
	return result
