extends SceneTree

const FIXED_DELTA := 1.0 / 60.0
const MAXIMUM_TEST_SECONDS := 45.0

var _failures: Array[String] = []
var _damage_events: Array[UnitDamagedEvent] = []
var _defeated_unit_ids: Array[int] = []
var _finished_winner := &""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var simulation := BattleSimulation.new(DamageResolver.new(
		CriticalResolver.new(SeededRandomSource.new(7319))
	))
	simulation.unit_damaged.connect(_damage_events.append)
	simulation.unit_defeated.connect(_on_unit_defeated)
	simulation.battle_finished.connect(_on_battle_finished)
	simulation.setup(_create_setup())
	var initial_positions: Array[Vector2] = []
	for combatant in simulation.get_combatants():
		initial_positions.append(combatant.get_unit().get_location().get_map_position())
	var maximum_steps := int(MAXIMUM_TEST_SECONDS / FIXED_DELTA)
	for _step in range(maximum_steps):
		simulation.advance(FIXED_DELTA)
		if simulation.is_finished():
			break
	_expect(simulation.is_finished(), "squad battle did not finish")
	_expect(not _finished_winner.is_empty(), "squad battle had no winning squad")
	_expect(_damage_events.size() >= 6, "squad battle emitted too few impacts")
	_expect(_defeated_unit_ids.size() >= 3, "squad battle did not defeat a squad")
	var spider_damage := false
	var goblin_damage := false
	for event in _damage_events:
		var source := simulation.get_combatant(event.get_source_unit_id())
		if source.get_unit().get_definition_id() \
				== &"monster.common.thornback_crawler":
			spider_damage = true
		if source.get_unit().get_definition_id() == &"unit.goblin_guard":
			goblin_damage = true
	_expect(spider_damage, "spider squad never applied damage")
	_expect(goblin_damage, "goblin squad never applied damage")
	var moved_unit_count := 0
	var combatants := simulation.get_combatants()
	for index in range(combatants.size()):
		var combatant := combatants[index]
		if combatant.get_unit().get_location().get_map_position() \
				.distance_to(initial_positions[index]) > 1.0:
			moved_unit_count += 1
		if not combatant.get_unit().is_active():
			_expect(
				combatant.get_unit().get_action().get_kind() \
					== UnitActionKind.Type.DEFEATED,
				"defeated squad member did not keep defeated action"
			)
			_expect(
				is_zero_approx(
					combatant.get_unit().get_health().get_current_health()
				),
				"defeated squad member HP was not zero"
			)
	_expect(moved_unit_count >= 4, "squad members did not approach enemies")
	var event_count_after_finish := _damage_events.size()
	simulation.advance(2.0)
	_expect(
		_damage_events.size() == event_count_after_finish,
		"finished battle continued applying damage"
	)
	if _failures.is_empty():
		print(
			"BATTLE_SIMULATION_SQUAD_OK winner=%s time=%.2f impacts=%d defeated=%d"
			% [
				simulation.get_winning_squad_id(),
				simulation.get_elapsed_time(),
				_damage_events.size(),
				_defeated_unit_ids.size(),
			]
		)
		quit()
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _create_setup() -> BattleSetup:
	var spider_profile := BattleCombatProfile.new(
		170.0,
		148.0,
		0.72,
		0.52,
		12.0,
		0.48
	)
	var goblin_profile := BattleCombatProfile.new(
		125.0,
		160.0,
		0.82,
		0.50,
		10.0,
		0.64
	)
	var spiders: Array[BattleUnitSpawn] = []
	var goblins: Array[BattleUnitSpawn] = []
	for index in range(3):
		var y := float(index - 1) * 92.0
		spiders.append(BattleUnitSpawn.new(
			index + 1,
			&"monster.common.thornback_crawler",
			48.0,
			0.0,
			Vector2(-240.0, y),
			spider_profile
		))
		goblins.append(BattleUnitSpawn.new(
			index + 101,
			&"unit.goblin_guard",
			72.0,
			12.0,
			Vector2(240.0, y),
			goblin_profile
		))
	var squads: Array[BattleSquadSetup] = [
		BattleSquadSetup.new(&"spider_squad", UnitFaction.Type.INVADER, spiders),
		BattleSquadSetup.new(&"goblin_squad", UnitFaction.Type.DEFENDER, goblins),
	]
	return BattleSetup.new(&"test.monster_squad_room", 7319, squads)


func _on_unit_defeated(unit_id: int, _squad_id: StringName) -> void:
	_defeated_unit_ids.append(unit_id)


func _on_battle_finished(winning_squad_id: StringName) -> void:
	_finished_winner = winning_squad_id


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
