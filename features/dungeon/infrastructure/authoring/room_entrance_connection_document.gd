class_name RoomEntranceConnectionDocument
extends Resource

@export var port_direction: int = 0
@export var path_node_id: StringName = &""
@export var port_subcell_position: Vector2i = RoomFootprint.UNSET_SUBCELL_POSITION


func duplicate_document() -> RoomEntranceConnectionDocument:
	var result := RoomEntranceConnectionDocument.new()
	result.port_direction = port_direction
	result.path_node_id = path_node_id
	result.port_subcell_position = port_subcell_position
	return result
