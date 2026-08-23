class_name DungeonPathLayoutValidationResult
extends RefCounted

var _errors: Array[StringName]
var _invalid_positions: Array[Vector2i]


func _init(errors: Array[StringName], invalid_positions: Array[Vector2i]) -> void:
	_errors = errors.duplicate()
	_invalid_positions = invalid_positions.duplicate()


func is_valid() -> bool:
	return _errors.is_empty()


func get_errors() -> Array[StringName]:
	return _errors.duplicate()


func has_error(error_code: StringName) -> bool:
	return error_code in _errors


func get_invalid_positions() -> Array[Vector2i]:
	return _invalid_positions.duplicate()
