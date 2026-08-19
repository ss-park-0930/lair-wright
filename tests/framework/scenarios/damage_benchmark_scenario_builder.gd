class_name DamageBenchmarkScenarioBuilder
extends RefCounted

var _scenario_id: StringName = &"damage_benchmark"
var _subject_id: StringName = &"default_monster"
var _difficulty := DifficultyLevel.BASELINE
var _random_seed := 20260819
var _attack_count := 1000
var _base_damage := 100.0
var _critical_chance := CriticalProfile.DEFAULT_CHANCE
var _critical_damage_multiplier := CriticalProfile.DEFAULT_DAMAGE_MULTIPLIER
var _can_critical := true
var _apply_enemy_difficulty := true


func with_scenario_id(value: StringName) -> DamageBenchmarkScenarioBuilder:
	_scenario_id = value
	return self


func with_subject(value: StringName) -> DamageBenchmarkScenarioBuilder:
	_subject_id = value
	return self


func at_difficulty(value: int) -> DamageBenchmarkScenarioBuilder:
	_difficulty = value
	return self


func with_seed(value: int) -> DamageBenchmarkScenarioBuilder:
	_random_seed = value
	return self


func with_attack_count(value: int) -> DamageBenchmarkScenarioBuilder:
	_attack_count = value
	return self


func with_base_damage(value: float) -> DamageBenchmarkScenarioBuilder:
	_base_damage = value
	return self


func with_critical(chance: float, damage_multiplier: float) -> DamageBenchmarkScenarioBuilder:
	_critical_chance = chance
	_critical_damage_multiplier = damage_multiplier
	_can_critical = true
	return self


func without_critical() -> DamageBenchmarkScenarioBuilder:
	_can_critical = false
	return self


func as_player_damage() -> DamageBenchmarkScenarioBuilder:
	_apply_enemy_difficulty = false
	return self


func build() -> DamageBenchmarkScenario:
	return DamageBenchmarkScenario.new(
		_scenario_id,
		_subject_id,
		DifficultyLevel.new(_difficulty),
		_random_seed,
		_attack_count,
		_base_damage,
		CriticalProfile.new(_critical_chance, _critical_damage_multiplier),
		_can_critical,
		_apply_enemy_difficulty
	)
