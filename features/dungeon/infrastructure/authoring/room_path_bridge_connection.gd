class_name RoomPathBridgeConnection
extends RefCounted

var first_room_id: StringName
var first_port_direction: int
var second_room_id: StringName
var second_port_direction: int
var path_node_id: StringName


func _init(
	first_id: StringName,
	first_direction: int,
	second_id: StringName,
	second_direction: int,
	path_id: StringName
) -> void:
	first_room_id = first_id
	first_port_direction = first_direction
	second_room_id = second_id
	second_port_direction = second_direction
	path_node_id = path_id


func contains_port(room_id: StringName, port_direction: int) -> bool:
	return (first_room_id == room_id and first_port_direction == port_direction) \
		or (second_room_id == room_id and second_port_direction == port_direction)
