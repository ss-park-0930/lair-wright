extends SceneTree

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("run_tests")


func run_tests() -> void:
	_test_foundation_types_are_available()
	_test_character_catalog_and_combat_state()
	_test_difficulty_anchor_values()
	_test_difficulty_curve_is_monotonic()
	_test_seeded_critical_simulation_is_repeatable()
	_test_softened_critical_rate()
	_test_non_critical_damage()

	if _failures.is_empty():
		print("DOMAIN_FOUNDATION_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _test_foundation_types_are_available() -> void:
	var random_source := SeededRandomSource.new(1)
	_expect(random_source is RandomSource, "seeded random source did not implement RandomSource")
	_expect(random_source.next_float() >= 0.0, "seeded random source could not generate a value")


func _test_character_catalog_and_combat_state() -> void:
	var catalog: CharacterCatalog = PrototypeCharacterCatalog.new()
	_expect(catalog.has_definition(&"rock_jaw"), "prototype catalog is missing rock_jaw")
	_expect(catalog.has_definition(&"converted_marksman"), "prototype catalog is missing converted_marksman")
	var tank := catalog.get_definition(&"rock_jaw")
	_expect(tank.get_role() == CharacterRole.Type.TANK, "rock_jaw role changed")
	_expect_close(tank.get_maximum_health(), 230.0, "rock_jaw maximum health")
	_expect_close(tank.get_critical_profile().get_chance(), 0.05, "rock_jaw critical chance")

	var state := CharacterCombatState.new(tank, 2, 0.5)
	_expect(state.room_index == 2, "character initial room changed")
	_expect(not state.receive_damage(30.0), "character was defeated too early")
	_expect_close(state.current_health, 200.0, "character damage state")
	state.heal(500.0)
	_expect_close(state.current_health, 230.0, "character healing cap")
	var gained_levels := state.add_experience(100)
	_expect(not gained_levels.is_empty() and state.level > 1, "character did not gain combat levels")
	state.reset_for_stage(0.25)
	_expect(state.level == 1 and state.experience == 0, "stage reset did not clear combat growth")
	_expect_close(state.current_health, 230.0, "stage reset health")


func _test_difficulty_anchor_values() -> void:
	var scaler := DifficultyScaler.new()
	var easy := scaler.get_multipliers(DifficultyLevel.new(1))
	var baseline := scaler.get_multipliers(DifficultyLevel.new(35))
	var maximum := scaler.get_multipliers(DifficultyLevel.new(100))
	_expect_close(easy.get_enemy_count(), 0.60, "difficulty 1 enemy count")
	_expect_close(easy.get_enemy_health(), 0.63, "difficulty 1 enemy health")
	_expect_close(baseline.get_enemy_attack(), 1.00, "difficulty 35 enemy attack")
	_expect_close(maximum.get_enemy_health(), 1.55, "difficulty 100 enemy health")
	_expect_close(maximum.get_spawn_window(), 0.78, "difficulty 100 spawn window")


func _test_difficulty_curve_is_monotonic() -> void:
	var scaler := DifficultyScaler.new()
	var previous := scaler.get_multipliers(DifficultyLevel.new(1))
	for value in range(2, 101):
		var current := scaler.get_multipliers(DifficultyLevel.new(value))
		_expect(current.get_enemy_count() >= previous.get_enemy_count(), "enemy count reversed at %d" % value)
		_expect(current.get_enemy_health() >= previous.get_enemy_health(), "enemy health reversed at %d" % value)
		_expect(current.get_enemy_attack() >= previous.get_enemy_attack(), "enemy attack reversed at %d" % value)
		_expect(current.get_enemy_speed() >= previous.get_enemy_speed(), "enemy speed reversed at %d" % value)
		_expect(current.get_spawn_window() <= previous.get_spawn_window(), "spawn window reversed at %d" % value)
		previous = current


func _test_seeded_critical_simulation_is_repeatable() -> void:
	var scenario := DamageBenchmarkScenarioBuilder.new() \
		.with_scenario_id(&"repeatable_named_monster") \
		.with_subject(&"named_monster_ember_guard") \
		.at_difficulty(75) \
		.with_seed(81425) \
		.with_attack_count(5000) \
		.with_critical(0.12, 1.8) \
		.build()
	var runner := DamageBenchmarkRunner.new()
	var first := runner.run(scenario)
	var second := runner.run(scenario)
	_expect(first.get_critical_count() == second.get_critical_count(), "same seed changed critical count")
	_expect_close(first.get_total_damage(), second.get_total_damage(), "same seed changed total damage")


func _test_softened_critical_rate() -> void:
	var scenario := DamageBenchmarkScenarioBuilder.new() \
		.with_scenario_id(&"default_monster_critical_rate") \
		.with_subject(&"monster_training_dummy") \
		.with_seed(20260819) \
		.with_attack_count(20000) \
		.with_critical(0.05, 1.5) \
		.as_player_damage() \
		.build()
	var report := DamageBenchmarkRunner.new().run(scenario)
	_expect(
		absf(report.get_critical_rate() - 0.05) <= 0.003,
		"critical rate %.4f was outside the 5%% tolerance" % report.get_critical_rate()
	)
	_expect(report.get_longest_failure_streak() < 300, "softened critical allowed an excessive miss streak")


func _test_non_critical_damage() -> void:
	var easy := DamageBenchmarkScenarioBuilder.new() \
		.with_scenario_id(&"non_critical_easy_enemy") \
		.with_subject(&"enemy_scout") \
		.at_difficulty(1) \
		.with_attack_count(10) \
		.with_base_damage(100.0) \
		.without_critical() \
		.build()
	var maximum := DamageBenchmarkScenarioBuilder.new() \
		.with_scenario_id(&"non_critical_maximum_enemy") \
		.with_subject(&"enemy_scout") \
		.at_difficulty(100) \
		.with_attack_count(10) \
		.with_base_damage(100.0) \
		.without_critical() \
		.build()
	var runner := DamageBenchmarkRunner.new()
	var easy_report := runner.run(easy)
	var maximum_report := runner.run(maximum)
	_expect(easy_report.get_critical_count() == 0, "non-critical damage produced a critical hit")
	_expect_close(easy_report.get_average_damage(), 60.0, "difficulty 1 average attack damage")
	_expect_close(maximum_report.get_average_damage(), 150.0, "difficulty 100 average attack damage")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _expect_close(actual: float, expected: float, label: String) -> void:
	_expect(is_equal_approx(actual, expected), "%s: expected %.4f, got %.4f" % [label, expected, actual])
