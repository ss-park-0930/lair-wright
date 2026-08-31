extends SceneTree

const FIXED_DELTA := 1.0 / 60.0
const TEST_FRAME_COUNT := 700

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed_scene: PackedScene = load(
		"res://scenes/monster_squad_battle_test.tscn"
	)
	var demo := packed_scene.instantiate() as MonsterSquadBattleTest
	root.add_child(demo)
	demo.set_process(false)
	var damage_count: Array[int] = [0]
	demo.get_simulation().unit_damaged.connect(
		func(_event: UnitDamagedEvent) -> void:
			damage_count[0] += 1
	)
	for _frame in range(TEST_FRAME_COUNT):
		demo._process(FIXED_DELTA)
	_expect(
		demo.get_simulation().get_combatants().size() == 6,
		"monster squad scene did not keep six runtime units"
	)
	_expect(damage_count[0] >= 20, "monster squad scene emitted too few impacts")
	_expect(
		demo.get_completed_battle_count() >= 1,
		"monster squad scene did not complete a battle"
	)
	if _failures.is_empty():
		print(
			"MONSTER_SQUAD_BATTLE_SCENE_OK battles=%d impacts=%d"
			% [demo.get_completed_battle_count(), damage_count[0]]
		)
		quit()
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
