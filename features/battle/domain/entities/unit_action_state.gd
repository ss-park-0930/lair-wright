class_name UnitActionState
extends RefCounted

const INVALID_UNIT_ID := -1

var _kind := UnitActionKind.Type.IDLE
var _elapsed_time := 0.0
var _total_duration := 0.0
var _target_unit_id := INVALID_UNIT_ID
var _impact_resolved := false


func get_kind() -> UnitActionKind.Type:
	return _kind


func get_elapsed_time() -> float:
	return _elapsed_time


func get_total_duration() -> float:
	return _total_duration


func get_target_unit_id() -> int:
	return _target_unit_id


func was_impact_resolved() -> bool:
	return _impact_resolved


func get_progress() -> float:
	if _total_duration <= 0.0:
		return 0.0
	return clampf(_elapsed_time / _total_duration, 0.0, 1.0)


func is_complete() -> bool:
	return _total_duration > 0.0 and _elapsed_time >= _total_duration


func start(
	kind: UnitActionKind.Type,
	total_duration: float,
	target_unit_id: int = INVALID_UNIT_ID
) -> void:
	assert(total_duration >= 0.0, "action duration must not be negative")
	assert(
		target_unit_id == INVALID_UNIT_ID or target_unit_id > 0,
		"target unit id must be positive or invalid"
	)
	_kind = kind
	_elapsed_time = 0.0
	_total_duration = total_duration
	_target_unit_id = target_unit_id
	_impact_resolved = false


func advance(delta: float) -> void:
	assert(delta >= 0.0, "action delta must not be negative")
	if _total_duration <= 0.0:
		return
	_elapsed_time = minf(_total_duration, _elapsed_time + delta)


func mark_impact_resolved() -> void:
	_impact_resolved = true


func return_to_idle() -> void:
	start(UnitActionKind.Type.IDLE, 0.0)
