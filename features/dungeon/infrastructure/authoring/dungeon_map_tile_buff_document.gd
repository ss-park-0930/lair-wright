class_name DungeonMapTileBuffDocument
extends Resource

@export var buff_id: StringName = &""
@export var buff_type: DungeonMapTileBuffType.Value = \
	DungeonMapTileBuffType.Value.ALLY_BENEFICIAL


func duplicate_document() -> DungeonMapTileBuffDocument:
	var result := DungeonMapTileBuffDocument.new()
	result.buff_id = buff_id
	result.buff_type = buff_type
	return result
