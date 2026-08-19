class_name DifficultyLevel
extends RefCounted

const MINIMUM := 1
const BASELINE := 35
const MAXIMUM := 100

var _value: int


func _init(value: int = BASELINE) -> void:
	assert(value >= MINIMUM and value <= MAXIMUM, "difficulty must be between 1 and 100")
	_value = value


func get_value() -> int:
	return _value
