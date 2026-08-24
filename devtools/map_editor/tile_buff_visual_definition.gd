class_name TileBuffVisualDefinition
extends Resource

enum Direction {
	HORIZONTAL,
	VERTICAL,
	DIAGONAL_DOWN,
	DIAGONAL_UP,
}

enum LinePattern {
	SOLID,
	DASHED,
	DOUBLE,
}

enum BorderPattern {
	SOLID,
	DASHED,
}

@export var buff_id: StringName = &""
@export var display_name_key: StringName = &""
@export var buff_type: DungeonMapTileBuffType.Value = \
	DungeonMapTileBuffType.Value.ALLY_BENEFICIAL
@export var direction: Direction = Direction.HORIZONTAL
@export var line_pattern: LinePattern = LinePattern.SOLID
@export var color: Color = Color.WHITE
@export var border_pattern: BorderPattern = BorderPattern.SOLID
