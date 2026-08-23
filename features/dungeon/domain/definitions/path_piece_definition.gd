class_name PathPieceDefinition
extends Resource

var _id: StringName
var _display_name_key: StringName
var _connection_mask: int


func _init(id: StringName, display_name_key: StringName, connection_mask: int) -> void:
	assert(not id.is_empty(), "path piece id is required")
	assert(not display_name_key.is_empty(), "path piece display name key is required")
	assert(connection_mask >= 0, "path piece connection mask cannot be negative")
	assert((connection_mask & ~PathDirection.ALL_MASK) == 0, "path piece has an invalid direction")
	_id = id
	_display_name_key = display_name_key
	_connection_mask = connection_mask


func get_id() -> StringName:
	return _id


func get_display_name_key() -> StringName:
	return _display_name_key


func get_connection_mask() -> int:
	return _connection_mask


func has_connection(direction: int) -> bool:
	assert(PathDirection.is_valid(direction), "direction is invalid")
	return (_connection_mask & direction) != 0


func get_connections() -> PackedInt32Array:
	var result := PackedInt32Array()
	for direction in PathDirection.get_all_values():
		if has_connection(direction):
			result.append(direction)
	return result


func is_blocker() -> bool:
	return _connection_mask == 0
