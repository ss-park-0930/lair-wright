class_name UnitStatusState
extends RefCounted

const INDEFINITE_DURATION := -1.0

var _definition_id: StringName
var _remaining_duration: float
var _stack_count: int


func _init(
	definition_id: StringName,
	duration: float,
	stack_count: int = 1
) -> void:
	assert(not definition_id.is_empty(), "status definition id is required")
	assert(
		duration == INDEFINITE_DURATION or duration > 0.0,
		"status duration must be positive or indefinite"
	)
	assert(stack_count > 0, "status stack count must be positive")
	_definition_id = definition_id
	_remaining_duration = duration
	_stack_count = stack_count


func get_definition_id() -> StringName:
	return _definition_id


func get_remaining_duration() -> float:
	return _remaining_duration


func get_stack_count() -> int:
	return _stack_count


func is_indefinite() -> bool:
	return _remaining_duration == INDEFINITE_DURATION


func is_expired() -> bool:
	return not is_indefinite() and _remaining_duration <= 0.0


func advance(delta: float) -> void:
	assert(delta >= 0.0, "status delta must not be negative")
	if is_indefinite():
		return
	_remaining_duration = maxf(0.0, _remaining_duration - delta)
