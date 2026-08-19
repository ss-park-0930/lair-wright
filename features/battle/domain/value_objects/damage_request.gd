class_name DamageRequest
extends RefCounted

var _base_damage: float
var _post_resistance_multiplier: float
var _can_critical: bool


func _init(
	base_damage: float,
	post_resistance_multiplier: float = 1.0,
	can_critical: bool = true
) -> void:
	assert(base_damage >= 0.0, "base damage must not be negative")
	assert(post_resistance_multiplier >= 0.0, "resistance multiplier must not be negative")
	_base_damage = base_damage
	_post_resistance_multiplier = post_resistance_multiplier
	_can_critical = can_critical


func get_base_damage() -> float:
	return _base_damage


func get_post_resistance_multiplier() -> float:
	return _post_resistance_multiplier


func can_critical() -> bool:
	return _can_critical
