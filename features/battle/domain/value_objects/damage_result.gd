class_name DamageResult
extends RefCounted

var _final_damage: float
var _is_critical: bool


func _init(final_damage: float, is_critical: bool) -> void:
	assert(final_damage >= 0.0, "final damage must not be negative")
	_final_damage = final_damage
	_is_critical = is_critical


func get_final_damage() -> float:
	return _final_damage


func is_critical() -> bool:
	return _is_critical
