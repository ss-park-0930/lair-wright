class_name RoomPassageSuppressionDocument
extends Resource

@export var first_room_id: StringName
@export var first_port_direction: int
@export var second_room_id: StringName
@export var second_port_direction: int


func matches(
	first_id: StringName,
	first_direction: int,
	second_id: StringName,
	second_direction: int
) -> bool:
	return (first_room_id == first_id \
		and first_port_direction == first_direction \
		and second_room_id == second_id \
		and second_port_direction == second_direction) \
		or (first_room_id == second_id \
		and first_port_direction == second_direction \
		and second_room_id == first_id \
		and second_port_direction == first_direction)


func duplicate_document() -> RoomPassageSuppressionDocument:
	var result := RoomPassageSuppressionDocument.new()
	result.first_room_id = first_room_id
	result.first_port_direction = first_port_direction
	result.second_room_id = second_room_id
	result.second_port_direction = second_port_direction
	return result
