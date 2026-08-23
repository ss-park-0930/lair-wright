class_name RoomTilePayload
extends RefCounted

var _capacity: int


func _init(capacity: int) -> void:
	assert(capacity in PackedInt32Array([1, 3, 5]), "room capacity is invalid")
	_capacity = capacity


func get_capacity() -> int:
	return _capacity
