extends SceneTree

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_identity_location_and_action()
	_test_damage_healing_and_defeat()
	_test_status_expiration()
	_finish()


func _test_identity_location_and_action() -> void:
	var location := UnitLocationState.new()
	location.place_on_path(&"route.main", 2.5, Vector2(3.0, 4.0))
	var unit := BattleUnitState.new(
		1,
		&"monster.common.thornback_crawler",
		UnitFaction.Type.INVADER,
		UnitHealthState.new(100.0),
		location
	)
	_expect(unit.get_unit_id() == 1, "battle unit id changed")
	_expect(
		unit.get_definition_id() == &"monster.common.thornback_crawler",
		"battle unit definition id changed"
	)
	_expect(
		unit.get_faction() == UnitFaction.Type.INVADER,
		"battle unit faction changed"
	)
	_expect(
		unit.get_location().get_kind() == UnitLocationKind.Type.PATH,
		"battle unit path location changed"
	)
	_expect_close(
		unit.get_location().get_route_distance(),
		2.5,
		"battle unit route distance"
	)
	unit.get_action().start(UnitActionKind.Type.ATTACKING, 0.8, 2)
	unit.get_action().advance(0.2)
	_expect(
		unit.get_action().get_kind() == UnitActionKind.Type.ATTACKING,
		"battle unit attack action changed"
	)
	_expect_close(unit.get_action().get_progress(), 0.25, "attack action progress")
	_expect(
		unit.get_action().get_target_unit_id() == 2,
		"battle unit target changed"
	)


func _test_damage_healing_and_defeat() -> void:
	var health := UnitHealthState.new(100.0, -1.0, 10.0)
	var unit := BattleUnitState.new(
		2,
		&"hero.ember_queen",
		UnitFaction.Type.DEFENDER,
		health,
		UnitLocationState.new(
			UnitLocationKind.Type.GUARD_POINT,
			Vector2(8.0, 5.0)
		)
	)
	_expect_close(unit.apply_damage(0.0), 0.0, "zero damage application")
	_expect_close(unit.apply_damage(15.0), 15.0, "shielded damage application")
	_expect_close(health.get_shield(), 0.0, "shield after damage")
	_expect_close(health.get_current_health(), 95.0, "health after shielded damage")
	_expect_close(unit.heal(3.0), 3.0, "active unit healing")
	_expect_close(health.get_current_health(), 98.0, "health after healing")
	_expect_close(unit.apply_damage(500.0), 98.0, "lethal damage application")
	_expect(
		unit.get_life_state() == UnitLifeState.Type.DEFEATED,
		"lethal damage did not defeat battle unit"
	)
	_expect(
		unit.get_action().get_kind() == UnitActionKind.Type.DEFEATED,
		"defeated battle unit action did not stop"
	)
	_expect_close(unit.heal(20.0), 0.0, "defeated unit was healed")
	_expect_close(unit.apply_damage(20.0), 0.0, "defeated unit took more damage")


func _test_status_expiration() -> void:
	var statuses := UnitStatusCollectionState.new()
	statuses.add(UnitStatusState.new(&"status.stunned", 0.2))
	statuses.add(UnitStatusState.new(
		&"status.marked",
		UnitStatusState.INDEFINITE_DURATION
	))
	statuses.advance(0.21)
	_expect(not statuses.has(&"status.stunned"), "expired status remained active")
	_expect(statuses.has(&"status.marked"), "indefinite status expired")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _expect_close(actual: float, expected: float, label: String) -> void:
	if not is_equal_approx(actual, expected):
		_failures.append("%s expected %.4f, got %.4f" % [label, expected, actual])


func _finish() -> void:
	if _failures.is_empty():
		print("BATTLE_UNIT_STATE_OK")
		quit()
		return
	for failure in _failures:
		push_error(failure)
	quit(1)
