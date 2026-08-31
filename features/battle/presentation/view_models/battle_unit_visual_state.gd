class_name BattleUnitVisualState
extends RefCounted

const HIT_EFFECT_DURATION := 0.18

var _unit_id: int
var _hit_remaining := 0.0
var _defeat_elapsed := 0.0
var _movement_cycle := 0.0


func _init(unit_id: int) -> void:
	assert(unit_id > 0, "visual state unit id must be positive")
	_unit_id = unit_id


func get_unit_id() -> int:
	return _unit_id


func register_hit() -> void:
	_hit_remaining = HIT_EFFECT_DURATION


func advance(
	delta: float,
	action_kind: UnitActionKind.Type,
	move_speed: float
) -> void:
	assert(delta >= 0.0, "visual state delta must not be negative")
	_hit_remaining = maxf(0.0, _hit_remaining - delta)
	if action_kind == UnitActionKind.Type.DEFEATED:
		_defeat_elapsed += delta
	else:
		_defeat_elapsed = 0.0
	if action_kind == UnitActionKind.Type.MOVING:
		_movement_cycle = fmod(
			_movement_cycle + delta * move_speed / 72.0,
			1.0
		)


func get_hit_progress() -> float:
	return _hit_remaining / HIT_EFFECT_DURATION


func get_defeat_elapsed() -> float:
	return _defeat_elapsed


func get_movement_cycle() -> float:
	return _movement_cycle
