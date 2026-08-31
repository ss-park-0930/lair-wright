extends SceneTree

const FIXED_DELTA := 1.0 / 60.0

var _spider_damage_count: Array[int] = [0]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var simulation := BattleSimulation.new(DamageResolver.new(
		CriticalResolver.new(SeededRandomSource.new(7319))
	))
	simulation.unit_damaged.connect(
		func(event: UnitDamagedEvent) -> void:
			if event.get_source_unit_id() == 1:
				_spider_damage_count[0] += 1
	)
	simulation.setup(_create_diagonal_setup())
	for _frame in range(300):
		simulation.advance(FIXED_DELTA)
	if _spider_damage_count[0] <= 0:
		push_error(
			"diagonal attacker remained outside range because of float precision"
		)
		quit(1)
		return
	print(
		"BATTLE_ATTACK_RANGE_PRECISION_OK spider_impacts=%d epsilon=%.2f"
		% [
			_spider_damage_count[0],
			BattleSimulation.ATTACK_RANGE_EPSILON,
		]
	)
	quit()


func _create_diagonal_setup() -> BattleSetup:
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
	var spiders: Array[BattleUnitSpawn] = [
		BattleUnitSpawn.new(
			1,
			&"monster.common.thornback_crawler",
			48.0,
			0.0,
			Vector2(0.0, 22.0),
			spider_profile
		),
	]
	var goblins: Array[BattleUnitSpawn] = [
		BattleUnitSpawn.new(
			101,
			&"unit.goblin_guard",
			72.0,
			12.0,
			Vector2(570.0, 0.0),
			goblin_profile
		),
	]
	var squads: Array[BattleSquadSetup] = [
		BattleSquadSetup.new(
			&"spider_squad",
			UnitFaction.Type.INVADER,
			spiders
		),
		BattleSquadSetup.new(
			&"goblin_squad",
			UnitFaction.Type.DEFENDER,
			goblins
		),
	]
	return BattleSetup.new(&"test.range_precision_room", 7319, squads)
