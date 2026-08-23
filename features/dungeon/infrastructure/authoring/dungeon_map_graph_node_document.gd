class_name DungeonMapGraphNodeDocument
extends Resource

@export var id: StringName
@export var grid_position: Vector2i
@export var kind: DungeonMapGraphNodeKind.Value = DungeonMapGraphNodeKind.Value.PATH
@export var path_piece_id: StringName
@export var marker_connection_direction: int = 0
@export var room_capacity: int = 0
@export var room_subcell_position: Vector2i = RoomFootprint.UNSET_SUBCELL_POSITION
@export var room_entrance_connections: Array[RoomEntranceConnectionDocument] = []


func duplicate_document() -> DungeonMapGraphNodeDocument:
	var result := DungeonMapGraphNodeDocument.new()
	result.id = id
	result.grid_position = grid_position
	result.kind = kind
	result.path_piece_id = path_piece_id
	result.marker_connection_direction = marker_connection_direction
	result.room_capacity = room_capacity
	result.room_subcell_position = room_subcell_position
	for connection in room_entrance_connections:
		result.room_entrance_connections.append(connection.duplicate_document())
	return result
