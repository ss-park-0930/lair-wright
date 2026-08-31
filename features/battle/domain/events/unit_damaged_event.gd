class_name UnitDamagedEvent
extends RefCounted

var _source_unit_id: int
var _target_unit_id: int
var _applied_damage: float


func _init(source_unit_id: int, target_unit_id: int, applied_damage: float) -> void:
	assert(source_unit_id > 0, "damage source unit id must be positive")
	assert(target_unit_id > 0, "damage target unit id must be positive")
	assert(applied_damage > 0.0, "damage event requires applied damage")
	_source_unit_id = source_unit_id
	_target_unit_id = target_unit_id
	_applied_damage = applied_damage


func get_source_unit_id() -> int:
	return _source_unit_id


func get_target_unit_id() -> int:
	return _target_unit_id


func get_applied_damage() -> float:
	return _applied_damage
