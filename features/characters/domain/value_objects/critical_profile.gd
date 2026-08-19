class_name CriticalProfile
extends RefCounted

const DEFAULT_CHANCE := 0.05
const DEFAULT_DAMAGE_MULTIPLIER := 1.5
const MAX_CHANCE := 0.5
const MAX_DAMAGE_MULTIPLIER := 2.5
const _SEARCH_ITERATIONS := 48
const _SURVIVAL_EPSILON := 0.000000000001
const _MAX_EXPECTATION_STEPS := 10000

var _chance: float
var _damage_multiplier: float
var _proc_constant: float


func _init(
	chance: float = DEFAULT_CHANCE,
	damage_multiplier: float = DEFAULT_DAMAGE_MULTIPLIER
) -> void:
	assert(chance >= 0.0 and chance <= MAX_CHANCE, "critical chance must be between 0 and 0.5")
	assert(
		damage_multiplier >= 1.0 and damage_multiplier <= MAX_DAMAGE_MULTIPLIER,
		"critical damage multiplier must be between 1.0 and 2.5"
	)
	_chance = chance
	_damage_multiplier = damage_multiplier
	_proc_constant = _find_proc_constant(chance)


func get_chance() -> float:
	return _chance


func get_damage_multiplier() -> float:
	return _damage_multiplier


func get_proc_constant() -> float:
	return _proc_constant


static func _find_proc_constant(target_rate: float) -> float:
	if target_rate <= 0.0:
		return 0.0
	if target_rate >= 1.0:
		return 1.0

	var lower := 0.0
	var upper := 1.0
	for iteration in range(_SEARCH_ITERATIONS):
		var candidate := (lower + upper) * 0.5
		if _expected_proc_rate(candidate) < target_rate:
			lower = candidate
		else:
			upper = candidate
	return (lower + upper) * 0.5


static func _expected_proc_rate(proc_constant: float) -> float:
	var survival_probability := 1.0
	var expected_attacks := 0.0
	for attack_number in range(1, _MAX_EXPECTATION_STEPS + 1):
		var current_chance := minf(1.0, proc_constant * float(attack_number))
		expected_attacks += float(attack_number) * survival_probability * current_chance
		survival_probability *= 1.0 - current_chance
		if survival_probability <= _SURVIVAL_EPSILON:
			break
	return 1.0 / expected_attacks
