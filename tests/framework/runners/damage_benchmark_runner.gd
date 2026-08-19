class_name DamageBenchmarkRunner
extends RefCounted


func run(scenario: DamageBenchmarkScenario) -> DamageBenchmarkReport:
	assert(scenario != null, "scenario is required")
	var random_source := SeededRandomSource.new(scenario.get_random_seed())
	var critical_resolver := CriticalResolver.new(random_source)
	var damage_resolver := DamageResolver.new(critical_resolver)
	var critical_state := CriticalState.new(scenario.get_critical_profile())
	var difficulty_multiplier := 1.0
	if scenario.applies_enemy_difficulty():
		difficulty_multiplier = DifficultyScaler.new().get_multipliers(
			scenario.get_difficulty()
		).get_enemy_attack()
	var request := DamageRequest.new(
		scenario.get_base_damage(),
		difficulty_multiplier,
		scenario.can_critical()
	)

	var critical_count := 0
	var total_damage := 0.0
	var minimum_damage := INF
	var maximum_damage := 0.0
	var longest_failure_streak := 0
	for attack_index in range(scenario.get_attack_count()):
		var result := damage_resolver.resolve(request, critical_state)
		if result.is_critical():
			critical_count += 1
		else:
			longest_failure_streak = maxi(
				longest_failure_streak,
				critical_state.get_consecutive_failures()
			)
		var damage := result.get_final_damage()
		total_damage += damage
		minimum_damage = minf(minimum_damage, damage)
		maximum_damage = maxf(maximum_damage, damage)

	return DamageBenchmarkReport.new(
		scenario.get_scenario_id(),
		scenario.get_subject_id(),
		scenario.get_attack_count(),
		critical_count,
		total_damage,
		minimum_damage,
		maximum_damage,
		longest_failure_streak
	)
