class_name FacilitySlotDefinition
extends Resource

var _id: StringName
var _display_name_key: StringName
var _grid_position: Vector2i


func _init(id: StringName, display_name_key: StringName, grid_position: Vector2i) -> void:
	assert(not id.is_empty(), "facility slot id is required")
	assert(not display_name_key.is_empty(), "facility slot display name key is required")
	_id = id
	_display_name_key = display_name_key
	_grid_position = grid_position


func get_id() -> StringName:
	return _id


func get_display_name_key() -> StringName:
	return _display_name_key


func get_grid_position() -> Vector2i:
	return _grid_position
