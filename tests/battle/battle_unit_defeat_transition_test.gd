extends SceneTree

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var unit := BattleUnitState.new(
		1,
		&"unit.goblin_guard",
		UnitFaction.Type.DEFENDER,
		UnitHealthState.new(12.0),
		UnitLocationState.new(
			UnitLocationKind.Type.GUARD_POINT,
			Vector2.ZERO
		)
	)
	var applied_damage := unit.apply_damage(30.0)
	_expect(is_equal_approx(applied_damage, 12.0), "lethal damage was not capped")
	_expect(
		is_zero_approx(unit.get_health().get_current_health()),
		"defeated unit HP did not reach zero"
	)
	_expect(
		unit.get_life_state() == UnitLifeState.Type.DEFEATED,
		"zero HP did not change the life state to defeated"
	)
	_expect(
		unit.get_action().get_kind() == UnitActionKind.Type.DEFEATED,
		"zero HP did not change the action to defeated"
	)
	_expect(not unit.is_active(), "defeated unit remained active")
	if _failures.is_empty():
		print("BATTLE_UNIT_DEFEAT_TRANSITION_OK")
		quit()
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
