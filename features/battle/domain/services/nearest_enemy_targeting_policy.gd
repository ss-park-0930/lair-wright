class_name NearestEnemyTargetingPolicy
extends RefCounted


func find_target(
	attacker: BattleCombatantState,
	combatants: Array[BattleCombatantState]
) -> BattleCombatantState:
	assert(attacker != null, "targeting attacker is required")
	var best_target: BattleCombatantState
	var best_distance_squared := INF
	var attacker_position := attacker.get_unit().get_location().get_map_position()
	for candidate in combatants:
		if candidate == null or candidate == attacker:
			continue
		if candidate.get_squad_id() == attacker.get_squad_id():
			continue
		if not candidate.get_unit().is_active():
			continue
		var distance_squared := attacker_position.distance_squared_to(
			candidate.get_unit().get_location().get_map_position()
		)
		if best_target == null \
				or distance_squared < best_distance_squared \
				or is_equal_approx(distance_squared, best_distance_squared) \
				and candidate.get_unit().get_unit_id() \
					< best_target.get_unit().get_unit_id():
			best_target = candidate
			best_distance_squared = distance_squared
	return best_target
