class_name DungeonMapValidationResult
extends RefCounted

var _errors: Array[StringName]


func _init(errors: Array[StringName] = []) -> void:
	_errors = errors.duplicate()


func is_valid() -> bool:
	return _errors.is_empty()


func get_errors() -> Array[StringName]:
	return _errors.duplicate()


func has_error(error_code: StringName) -> bool:
	return error_code in _errors
