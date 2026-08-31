class_name BattleCombatProfile
extends RefCounted

var _move_speed: float
var _attack_range: float
var _attack_duration: float
var _impact_progress: float
var _base_damage: float
var _attack_cooldown: float


func _init(
	move_speed: float,
	attack_range: float,
	attack_duration: float,
	impact_progress: float,
	base_damage: float,
	attack_cooldown: float
) -> void:
	assert(move_speed >= 0.0, "move speed must not be negative")
	assert(attack_range > 0.0, "attack range must be positive")
	assert(attack_duration > 0.0, "attack duration must be positive")
	assert(
		impact_progress > 0.0 and impact_progress <= 1.0,
		"impact progress must be in the range (0, 1]"
	)
	assert(base_damage >= 0.0, "base damage must not be negative")
	assert(attack_cooldown >= 0.0, "attack cooldown must not be negative")
	_move_speed = move_speed
	_attack_range = attack_range
	_attack_duration = attack_duration
	_impact_progress = impact_progress
	_base_damage = base_damage
	_attack_cooldown = attack_cooldown


func get_move_speed() -> float:
	return _move_speed


func get_attack_range() -> float:
	return _attack_range


func get_attack_duration() -> float:
	return _attack_duration


func get_impact_progress() -> float:
	return _impact_progress


func get_base_damage() -> float:
	return _base_damage


func get_attack_cooldown() -> float:
	return _attack_cooldown
