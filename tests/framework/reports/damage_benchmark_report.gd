class_name DamageBenchmarkReport
extends RefCounted

var _scenario_id: StringName
var _subject_id: StringName
var _attack_count: int
var _critical_count: int
var _total_damage: float
var _minimum_damage: float
var _maximum_damage: float
var _longest_failure_streak: int


func _init(
	scenario_id: StringName,
	subject_id: StringName,
	attack_count: int,
	critical_count: int,
	total_damage: float,
	minimum_damage: float,
	maximum_damage: float,
	longest_failure_streak: int
) -> void:
	_scenario_id = scenario_id
	_subject_id = subject_id
	_attack_count = attack_count
	_critical_count = critical_count
	_total_damage = total_damage
	_minimum_damage = minimum_damage
	_maximum_damage = maximum_damage
	_longest_failure_streak = longest_failure_streak


func get_scenario_id() -> StringName:
	return _scenario_id


func get_subject_id() -> StringName:
	return _subject_id


func get_attack_count() -> int:
	return _attack_count


func get_critical_count() -> int:
	return _critical_count


func get_total_damage() -> float:
	return _total_damage


func get_average_damage() -> float:
	return _total_damage / float(_attack_count)


func get_critical_rate() -> float:
	return float(_critical_count) / float(_attack_count)


func get_minimum_damage() -> float:
	return _minimum_damage


func get_maximum_damage() -> float:
	return _maximum_damage


func get_longest_failure_streak() -> int:
	return _longest_failure_streak
