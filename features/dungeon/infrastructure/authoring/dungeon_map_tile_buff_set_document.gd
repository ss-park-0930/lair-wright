class_name DungeonMapTileBuffSetDocument
extends Resource

@export var grid_position: Vector2i = Vector2i(-1, -1)
@export var buffs: Array[DungeonMapTileBuffDocument] = []


func duplicate_document() -> DungeonMapTileBuffSetDocument:
	var result := DungeonMapTileBuffSetDocument.new()
	result.grid_position = grid_position
	for buff in buffs:
		result.buffs.append(buff.duplicate_document())
	return result


func is_empty() -> bool:
	return buffs.is_empty()


func get_buff_ids(buff_type: DungeonMapTileBuffType.Value) -> Array[StringName]:
	var result: Array[StringName] = []
	for buff in buffs:
		if buff.buff_type == buff_type:
			result.append(buff.buff_id)
	return result
