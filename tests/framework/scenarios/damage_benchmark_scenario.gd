class_name DamageBenchmarkScenario
extends RefCounted

var _scenario_id: StringName
var _subject_id: StringName
var _difficulty: DifficultyLevel
var _random_seed: int
var _attack_count: int
var _base_damage: float
var _critical_profile: CriticalProfile
var _can_critical: bool
var _apply_enemy_difficulty: bool


func _init(
	scenario_id: StringName,
	subject_id: StringName,
	difficulty: DifficultyLevel,
	random_seed: int,
	attack_count: int,
	base_damage: float,
	critical_profile: CriticalProfile,
	can_critical: bool,
	apply_enemy_difficulty: bool
) -> void:
	assert(not scenario_id.is_empty(), "scenario id is required")
	assert(not subject_id.is_empty(), "subject id is required")
	assert(difficulty != null, "difficulty is required")
	assert(attack_count > 0, "attack count must be positive")
	assert(base_damage >= 0.0, "base damage must not be negative")
	assert(critical_profile != null, "critical profile is required")
	_scenario_id = scenario_id
	_subject_id = subject_id
	_difficulty = difficulty
	_random_seed = random_seed
	_attack_count = attack_count
	_base_damage = base_damage
	_critical_profile = critical_profile
	_can_critical = can_critical
	_apply_enemy_difficulty = apply_enemy_difficulty


func get_scenario_id() -> StringName:
	return _scenario_id


func get_subject_id() -> StringName:
	return _subject_id


func get_difficulty() -> DifficultyLevel:
	return _difficulty


func get_random_seed() -> int:
	return _random_seed


func get_attack_count() -> int:
	return _attack_count


func get_base_damage() -> float:
	return _base_damage


func get_critical_profile() -> CriticalProfile:
	return _critical_profile


func can_critical() -> bool:
	return _can_critical


func applies_enemy_difficulty() -> bool:
	return _apply_enemy_difficulty
