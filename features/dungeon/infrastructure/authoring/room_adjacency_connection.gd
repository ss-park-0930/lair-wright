class_name RoomAdjacencyConnection
extends RefCounted

var first_room_id: StringName
var first_port_direction: int
var second_room_id: StringName
var second_port_direction: int


func _init(
	first_id: StringName,
	first_direction: int,
	second_id: StringName,
	second_direction: int
) -> void:
	first_room_id = first_id
	first_port_direction = first_direction
	second_room_id = second_id
	second_port_direction = second_direction

